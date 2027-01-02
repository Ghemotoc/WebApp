# Code tour

The map for a new developer: where the app starts, how one click travels to the database and back, where each kind of thing lives, and what to read first. Created by S1-E1-01. Add lines here only when a new part changes how things fit together; a story no longer has to (Robert, 25 Dec 2026, S1-E19-01).

Today the app is the whole of Stage 1 (writing, reading, discovery, comments, forums and spaces, messages, reporting and moderation, the admin site and the website CMS); a few pieces wait for decisions or outside accounts and say so where they are described. The sections stand in the order the features were built, so use the list below to find your way, then search for a function or file name. For the commonest changes (a new field end to end, a setting, a wording, a migration, finding the live version of a function), go straight to `docs/recipes.md`.

## Start here (read this first)

Read in this order; each file's header comment says what it is for and where things go next.

1. `CLAUDE.md`: the rules on one page (`docs/older-rules.md` explains the rule numbers that older comments name), then `docs/architecture.md` sections 1.5 to 1.7 and `docs/definition-of-done.md`.
2. `index.html` → `src/main.tsx` → `src/app/AppProviders.tsx` → `src/app/router.tsx`: how the app starts.
3. `src/features/website/components/HelpPageView.tsx` and `hooks/useWebsiteContent.ts`: a small public page, from the URL to the database and back.
4. `src/config/brand.ts` and `src/lib/i18n.ts`: where the name and the words come from.
5. `src/locales/ro/common.json` and `src/locales/en/common.json`: the interface text.
6. `src/styles/tokens.css`, `src/components/ui/README.md` and `/design` in the running app (`npm run dev`, then open /design): how screens look and which components to reuse.
7. `supabase/README.md`, then `supabase/schema.sql` (the schema as it is now; the migrations in `supabase/migrations/` are its history), `supabase/seed.sql` and `supabase/tests/database/010-profiles.test.sql`: the database side and how a policy is tested.
8. `.github/workflows/ci.yml`: what has to pass before anything merges: every pull request and every push to main run the whole suite (Robert, 8 Nov 2026; browser tests in 4 parts, QA-3, summed up in one check, CI-4).
9. `src/features/language/`: the first feature that saves to the database, from drop-down to SQL function (traced in "One round trip: saving the language" below).
10. `e2e/home.spec.ts`, `e2e/language.spec.ts` and `scripts/`: how the checks prove each rule.

## Contents

Every section, in the order it was built (QA-5, finding R4). Search this list for the feature you are changing; the recipes in `docs/recipes.md` cover the commonest changes step by step.

<details>
<summary>All sections</summary>

- [Where the app starts](#where-the-app-starts)
- [How a click travels](#how-a-click-travels)
- [Where things live](#where-things-live)
- [The apps (APPS-0, ADR 0017)](#the-apps-apps-0-adr-0017)
- [The database baseline (S1-E1-02)](#the-database-baseline-s1-e1-02)
- [One round trip: saving the language (S1-E1-04)](#one-round-trip-saving-the-language-s1-e1-04)
- [The Legal centre and "accept before posting again" (S1-E14-01)](#the-legal-centre-and-accept-before-posting-again-s1-e14-01)
- [Signing up (S1-E2-01)](#signing-up-s1-e2-01)
- [The country from the connection (S1-E2-10)](#the-country-from-the-connection-s1-e2-10)
- [The age rules by country (MARKETS-1)](#the-age-rules-by-country-markets-1)
- [Checking one's age with Yoti (S1-E2-08a, added 5 Nov 2026; ADR 0010)](#checking-ones-age-with-yoti-s1-e2-08a-added-5-nov-2026-adr-0010)
- [Parental consent (S1-E2-03, ADR 0011)](#parental-consent-s1-e2-03-adr-0011)
- [Who may message whom (S1-E9-03)](#who-may-message-whom-s1-e9-03)
- [Private messages (S1-E9-01)](#private-messages-s1-e9-01)
- [Block and report inside messages (S1-E9-02)](#block-and-report-inside-messages-s1-e9-02)
- [Message settings and Delete chat (S1-E9-04)](#message-settings-and-delete-chat-s1-e9-04)
- [Privacy settings (S1-E13-01)](#privacy-settings-s1-e13-01)
- [Download my data and the shared Word builder (S1-E13-02)](#download-my-data-and-the-shared-word-builder-s1-e13-02)
- [Download my stories (S1-E13-05)](#download-my-stories-s1-e13-05)
  - [The EPUB of a completed story (S1-E13-05, PRIVACY part f)](#the-epub-of-a-completed-story-s1-e13-05-privacy-part-f)
- [Delete my account (S1-E13-03)](#delete-my-account-s1-e13-03)
- [The retention clean-ups (S1-E13-04)](#the-retention-clean-ups-s1-e13-04)
  - [One journey through the whole epic (S1-E13-QA)](#one-journey-through-the-whole-epic-s1-e13-qa)
- [The Teacher badge (S1-E2-11)](#the-teacher-badge-s1-e2-11)
- [Onboarding (S1-E2-06)](#onboarding-s1-e2-06)
- [Google, Apple, Microsoft and passkeys (S1-E2-09)](#google-apple-microsoft-and-passkeys-s1-e2-09)
- [Logging in (S1-E2-05)](#logging-in-s1-e2-05)
- [Seeing and changing one's own email address (S1-E2-05, added 25 Oct 2026)](#seeing-and-changing-ones-own-email-address-s1-e2-05-added-25-oct-2026)
- [An optional birthday (S1-E2-12, added 26 Oct 2026)](#an-optional-birthday-s1-e2-12-added-26-oct-2026)
- [Adding a public-domain classic (S1-E11-16, part 16a, added 26 Oct 2026)](#adding-a-public-domain-classic-s1-e11-16-part-16a-added-26-oct-2026)
  - [The classics shelf, research lists, 1 January and typo fixes (S1-E5-06, S1-E11-16 part 16b)](#the-classics-shelf-research-lists-1-january-and-typo-fixes-s1-e5-06-s1-e11-16-part-16b)
- [When something goes wrong: errors, offline and maintenance (S1-E1-05)](#when-something-goes-wrong-errors-offline-and-maintenance-s1-e1-05)
- [The admin shell (S1-E11-01)](#the-admin-shell-s1-e11-01)
- [Reporting something (S1-E10-01)](#reporting-something-s1-e10-01)
- [The moderation queue (S1-E10-03a)](#the-moderation-queue-s1-e10-03a)
- [Sanctions, and what a decision does (S1-E10-06)](#sanctions-and-what-a-decision-does-s1-e10-06)
- [Statements of reasons, removal orders and safeguarding (SAFE-3: S1-E10-04, S1-E10-09, S1-E10-10)](#statements-of-reasons-removal-orders-and-safeguarding-safe-3-s1-e10-04-s1-e10-09-s1-e10-10)
- [Safety round two: pictures, appeals, moderator mail and limits (SAFE-4)](#safety-round-two-pictures-appeals-moderator-mail-and-limits-safe-4)
- [Writing to us (S1-E14-04)](#writing-to-us-s1-e14-04)
- [Reporting without an account and removal orders (S1-E10-02)](#reporting-without-an-account-and-removal-orders-s1-e10-02)
- [Copied-work reports (S1-E10-08)](#copied-work-reports-s1-e10-08)
- [The helplines for the reader's country (S1-E10-13a)](#the-helplines-for-the-readers-country-s1-e10-13a)
- [Staff roles (S1-E2-07a)](#staff-roles-s1-e2-07a)
- [Staff accounts on the staff domain (S1-E2-07c)](#staff-accounts-on-the-staff-domain-s1-e2-07c)
- [Usernames and pen names (S1-E2-04)](#usernames-and-pen-names-s1-e2-04)
- [Creating a story (S1-E3-01)](#creating-a-story-s1-e3-01)
- [Story settings, deletion and the story page (S1-E3-05)](#story-settings-deletion-and-the-story-page-s1-e3-05)
- [Ratings and labels (S1-E3-06)](#ratings-and-labels-s1-e3-06)
- [The chapter editor and the autosave (S1-E3-02a)](#the-chapter-editor-and-the-autosave-s1-e3-02a)
- [Reading a chapter (S1-E4-01a)](#reading-a-chapter-s1-e4-01a)
- [A shared link, before and after it opens (S1-E4-04)](#a-shared-link-before-and-after-it-opens-s1-e4-04)
- [A writer's profile, blocks and follows (S1-E5-05, S1-E6-05)](#a-writers-profile-blocks-and-follows-s1-e5-05-s1-e6-05)
- [Likes, comments, reactions and downvotes on a chapter (S1-E6-03, S1-E6-01, S1-E6-02, S1-E6-04)](#likes-comments-reactions-and-downvotes-on-a-chapter-s1-e6-03-s1-e6-01-s1-e6-02-s1-e6-04)
- [Notifications (S1-E7-01)](#notifications-s1-e7-01)
- [Notification emails (S1-E7-02)](#notification-emails-s1-e7-02)
- [Discover and the story lists (S1-E5-01, S1-E5-09, S1-E5-02)](#discover-and-the-story-lists-s1-e5-01-s1-e5-09-s1-e5-02)
  - [Popularity (S1-E5-03)](#popularity-s1-e5-03)
- [The March test numbers (S1-E15-02)](#the-march-test-numbers-s1-e15-02)
- [Live numbers and the compliance log (S1-E11-04)](#live-numbers-and-the-compliance-log-s1-e11-04)
- [Epic S1-E1 at a glance (checked by S1-E1-QA)](#epic-s1-e1-at-a-glance-checked-by-s1-e1-qa)
- [Epic S1-E2 at a glance (checked by S1-E2-QA)](#epic-s1-e2-at-a-glance-checked-by-s1-e2-qa)
- [Epic S1-E3 at a glance (checked by S1-E3-QA)](#epic-s1-e3-at-a-glance-checked-by-s1-e3-qa)
- [Demo content (Lane B, 23 Oct 2026)](#demo-content-lane-b-23-oct-2026)
- [Epic S1-E4 at a glance (checked by S1-E4-QA)](#epic-s1-e4-at-a-glance-checked-by-s1-e4-qa)
- [Epic S1-E6 at a glance (checked by S1-E6-QA)](#epic-s1-e6-at-a-glance-checked-by-s1-e6-qa)
- [Epic S1-E7 at a glance (checked by S1-E7-QA)](#epic-s1-e7-at-a-glance-checked-by-s1-e7-qa)
- [Epic S1-E5 at a glance (checked by S1-E5-QA)](#epic-s1-e5-at-a-glance-checked-by-s1-e5-qa)
- [Epic S1-E15 at a glance (checked by S1-E15-QA)](#epic-s1-e15-at-a-glance-checked-by-s1-e15-qa)
- [Epic S1-E10 at a glance (checked by S1-E10-QA)](#epic-s1-e10-at-a-glance-checked-by-s1-e10-qa)
- [Content settings, markets and languages (S1-E11-03, S1-E11-05; CMS-1a)](#content-settings-markets-and-languages-s1-e11-03-s1-e11-05-cms-1a)
- [The website CMS, notices and help (S1-E11-06, S1-E11-10, S1-E11-12, S1-E5-08; CMS-1b)](#the-website-cms-notices-and-help-s1-e11-06-s1-e11-10-s1-e11-12-s1-e5-08-cms-1b)
- [Interface text and email templates (S1-E11-18, S1-E11-19; CMS-1c)](#interface-text-and-email-templates-s1-e11-18-s1-e11-19-cms-1c)
- [Logo and emblem (BRAND-1a, BRAND-1b)](#logo-and-emblem-brand-1a-brand-1b)
- [Landing pages (S1-E11-14; CONTESTS-13a1)](#landing-pages-s1-e11-14-contests-13a1)
  - [Pictures and featured stories (CONTESTS-13a2a)](#pictures-and-featured-stories-contests-13a2a)
  - [Remind me (CONTESTS-13a2b)](#remind-me-contests-13a2b)
  - [Link previews and links to landing pages (CONTESTS-13a2c)](#link-previews-and-links-to-landing-pages-contests-13a2c)
- [Contests (S1-E11-15; CONTESTS-13b1)](#contests-s1-e11-15-contests-13b1)
  - [Entries and disqualifying (CONTESTS-13b2a)](#entries-and-disqualifying-contests-13b2a)
  - [Judging, results and prizes (CONTESTS-13b2b)](#judging-results-and-prizes-contests-13b2b)
  - [Contest certificates (CONTESTS-13b2c)](#contest-certificates-contests-13b2c)
- [Tags: approval and names in each language (CMS-1e)](#tags-approval-and-names-in-each-language-cms-1e)
  - [Rank badges on the cover (CMS-1g)](#rank-badges-on-the-cover-cms-1g)
- [Search (S1-E5-04)](#search-s1-e5-04)
- [The library and the reader's place (S1-E4-03; READ-4a)](#the-library-and-the-readers-place-s1-e4-03-read-4a)
- [Reading settings (S1-E4-02; READ-4b)](#reading-settings-s1-e4-02-read-4b)
- [Reading place and comfort (IDEAS-1 part a)](#reading-place-and-comfort-ideas-1-part-a)
- [The private reading streak (IDEAS-1 part b)](#the-private-reading-streak-ideas-1-part-b)
- [Readers to writers (IDEAS-1 part c)](#readers-to-writers-ideas-1-part-c)
- [Lines and stops, for writers (IDEAS-1 part d)](#lines-and-stops-for-writers-ideas-1-part-d)
- [Paragraph links and "Most shared this week" (IDEAS-1 part e)](#paragraph-links-and-most-shared-this-week-ideas-1-part-e)
- [Library shelves in Download my data (IDEAS-1 part f)](#library-shelves-in-download-my-data-ideas-1-part-f)
- [Sharing a chapter and the quote card (S1-E4-05, S1-E4-07; READ-4c)](#sharing-a-chapter-and-the-quote-card-s1-e4-05-s1-e4-07-read-4c)
- [Forum categories, forums and subforums (S1-E8-01; FORUMS-1a)](#forum-categories-forums-and-subforums-s1-e8-01-forums-1a)
- [Forum threads and posts (S1-E8-02; FORUMS-1b)](#forum-threads-and-posts-s1-e8-02-forums-1b)
- [Forum quotes and the quick reply (S1-E8-03; FORUMS-1c)](#forum-quotes-and-the-quick-reply-s1-e8-03-forums-1c)
- [Read and unread in the forums (S1-E8-04; FORUMS-1d)](#read-and-unread-in-the-forums-s1-e8-04-forums-1d)
- [Sticky and locked threads, and "Don't bump" (S1-E8-05; FORUMS-1e)](#sticky-and-locked-threads-and-dont-bump-s1-e8-05-forums-1e)
- [Forum search (S1-E8-10; FORUMS-1f)](#forum-search-s1-e8-10-forums-1f)
- [Sharing a passage or a picture (S1-E4-11; WRITE-5e)](#sharing-a-passage-or-a-picture-s1-e4-11-write-5e)
- [Cookieless analytics and the event catalogue (S1-E15-01, S1-E15-03; READ-4f)](#cookieless-analytics-and-the-event-catalogue-s1-e15-01-s1-e15-03-read-4f)
- [Epic S1-E11 at a glance (checked by S1-E11-QA)](#epic-s1-e11-at-a-glance-checked-by-s1-e11-qa)
- [No doodles (NO-DOODLES)](#no-doodles-no-doodles)
- [Comments on a paragraph (S1-E6-06; WRITE-5f)](#comments-on-a-paragraph-s1-e6-06-write-5f)
- [Story Atlas: a story's plan (S1-E17-01 to S1-E17-06; ATLAS-a)](#story-atlas-a-storys-plan-s1-e17-01-to-s1-e17-06-atlas-a)
- [Story Atlas: characters (S1-E17-08 to S1-E17-13; ATLAS-b)](#story-atlas-characters-s1-e17-08-to-s1-e17-13-atlas-b)
- [Story Atlas: connections (S1-E17-14 to S1-E17-16; ATLAS-c)](#story-atlas-connections-s1-e17-14-to-s1-e17-16-atlas-c)
- [Story Atlas: the bible (S1-E17-17 and S1-E17-18; ATLAS-d)](#story-atlas-the-bible-s1-e17-17-and-s1-e17-18-atlas-d)
- [Story Atlas: chapter planning and the writing view (S1-E17-23 to S1-E17-26; ATLAS-e)](#story-atlas-chapter-planning-and-the-writing-view-s1-e17-23-to-s1-e17-26-atlas-e)
- [Story Atlas: the storyline (S1-E17-19 to S1-E17-22; ATLAS-f)](#story-atlas-the-storyline-s1-e17-19-to-s1-e17-22-atlas-f)
- [Story Atlas: questions and ideas, and marketing (S1-E17-27 to S1-E17-29; ATLAS-g)](#story-atlas-questions-and-ideas-and-marketing-s1-e17-27-to-s1-e17-29-atlas-g)
- [Story Atlas: search and [[Name]] cross-links (S1-E17-30, S1-E17-31 and S1-E17-12; ATLAS-h)](#story-atlas-search-and-name-cross-links-s1-e17-30-s1-e17-31-and-s1-e17-12-atlas-h)
- [Story Atlas for readers (S1-E17-32 to S1-E17-35; ATLAS-i)](#story-atlas-for-readers-s1-e17-32-to-s1-e17-35-atlas-i)
- [Spaces people create (S1-E8-06; FORUMS-2a)](#spaces-people-create-s1-e8-06-forums-2a)
- [Space moderators (S1-E8-07; FORUMS-2b)](#space-moderators-s1-e8-07-forums-2b)
- [Space banners, join notifications and search by space (S1-E8-06, S1-E8-10; FORUMS-2c)](#space-banners-join-notifications-and-search-by-space-s1-e8-06-s1-e8-10-forums-2c)
- [Space logos and banner colours (S1-E8-06; G8b)](#space-logos-and-banner-colours-s1-e8-06-g8b)
- [Private class spaces and invite codes (S1-E8-11; CLASSES-a)](#private-class-spaces-and-invite-codes-s1-e8-11-classes-a)
  - [The end of the school year, the waiting list and typing a code (CLASSES-b)](#the-end-of-the-school-year-the-waiting-list-and-typing-a-code-classes-b)
  - [Stories shared only with a class (CLASSES-c)](#stories-shared-only-with-a-class-classes-c)
  - [The staff pilot set-up and archiving a class (CLASSES-d)](#the-staff-pilot-set-up-and-archiving-a-class-classes-d)
  - [Writing certificates (CLASSES-e; S1-E8-12)](#writing-certificates-classes-e-s1-e8-12)
  - [Class points (CLASS-POINTS part 1; S1-E8-13, 14 and 16)](#class-points-class-points-part-1-s1-e8-13-14-and-16)
  - [Class competitions (CLASS-POINTS part 2; S1-E8-15, 17 and 19)](#class-competitions-class-points-part-2-s1-e8-15-17-and-19)
  - [Certificates from a competition's results (CLASS-POINTS part 3; S1-E8-17 and S1-E8-QA2)](#certificates-from-a-competitions-results-class-points-part-3-s1-e8-17-and-s1-e8-qa2)
- [Forum signatures and moderators' change requests (S1-E8-08; FORUMS-2d)](#forum-signatures-and-moderators-change-requests-s1-e8-08-forums-2d)
- [Writer ranks (S1-E8-09; FORUMS-2e)](#writer-ranks-s1-e8-09-forums-2e)
  - [One journey through the whole epic (S1-E8-QA)](#one-journey-through-the-whole-epic-s1-e8-qa)
- [Every story in the admin site (S1-E11-07; ADMIN-2a)](#every-story-in-the-admin-site-s1-e11-07-admin-2a)
- [Staff change a story (S1-E11-08, part 08a; ADMIN-2b1)](#staff-change-a-story-s1-e11-08-part-08a-admin-2b1)
- [A story's version history, Restore and removing a passage (S1-E11-08, part 08b; ADMIN-2b2)](#a-storys-version-history-restore-and-removing-a-passage-s1-e11-08-part-08b-admin-2b2)
- [Staff hide a story's title or cover (S1-E11-08; ADMIN-2b3)](#staff-hide-a-storys-title-or-cover-s1-e11-08-admin-2b3)
- [Data requests: the log, the deadline and the identity check (S1-E11-09, part 09a; ADMIN-2c1)](#data-requests-the-log-the-deadline-and-the-identity-check-s1-e11-09-part-09a-admin-2c1)
- [Data requests: building and sending the copy (S1-E11-09, part 09a; ADMIN-2c2; ADR 0012)](#data-requests-building-and-sending-the-copy-s1-e11-09-part-09a-admin-2c2-adr-0012)
- [Data requests: the parent's or guardian's path for under-16s (S1-E11-09 criterion 5; ADMIN-2c3)](#data-requests-the-parents-or-guardians-path-for-under-16s-s1-e11-09-criterion-5-admin-2c3)
- [Ad slots on public pages (S1-E12-01; SPONSORS-a1)](#ad-slots-on-public-pages-s1-e12-01-sponsors-a1)
- [Sponsor campaigns (S1-E12-02; SPONSORS-b1)](#sponsor-campaigns-s1-e12-02-sponsors-b1)
- [Staff › Sponsors (S1-E12-02; SPONSORS-b2)](#staff--sponsors-s1-e12-02-sponsors-b2)
- [A sponsor's ad on the pages (S1-E12-02; SPONSORS-b3)](#a-sponsors-ad-on-the-pages-s1-e12-02-sponsors-b3)
- [Sponsor reports (S1-E12-03; SPONSORS-c)](#sponsor-reports-s1-e12-03-sponsors-c)
- [The ad network (S1-E12-04; SPONSORS-d; ADR 0014)](#the-ad-network-s1-e12-04-sponsors-d-adr-0014)
- [Booking sponsors into slots and our own house ads (S1-E12-05; SPONSORS-e1)](#booking-sponsors-into-slots-and-our-own-house-ads-s1-e12-05-sponsors-e1)
- [Staff › Sponsors › Placements (S1-E12-05; SPONSORS-e2)](#staff--sponsors--placements-s1-e12-05-sponsors-e2)
- [Why a story is 16+ or 18+, and the network ads it keeps off (S1-E3-06, S1-E12-04; SPONSORS-f)](#why-a-story-is-16-or-18-and-the-network-ads-it-keeps-off-s1-e3-06-s1-e12-04-sponsors-f)
- [Epic check: banners and sponsor slots (S1-E12-QA)](#epic-check-banners-and-sponsor-slots-s1-e12-qa)
- [Who can read a story: Public, Unlisted or Private (NEW-1)](#who-can-read-a-story-public-unlisted-or-private-new-1)
- [Downloads and privacy: the guide, saving stories before deleting, how long we keep things (IDEAS-2a)](#downloads-and-privacy-the-guide-saving-stories-before-deleting-how-long-we-keep-things-ideas-2a)
- [A sample EPUB for beta readers and "About the writer" (IDEAS-2b)](#a-sample-epub-for-beta-readers-and-about-the-writer-ideas-2b)
- [An email when a private message arrives, with quiet hours (IDEAS-2c1)](#an-email-when-a-private-message-arrives-with-quiet-hours-ideas-2c1)
- [A kind "No thanks" and what a teen's parent agreed to (IDEAS-2c2)](#a-kind-no-thanks-and-what-a-teens-parent-agreed-to-ideas-2c2)
- [The furthest place and a Canva cover that arrives by itself (IDEAS-2d)](#the-furthest-place-and-a-canva-cover-that-arrives-by-itself-ideas-2d)
- [Picture links show the picture in chat previews (IDEAS-2f)](#picture-links-show-the-picture-in-chat-previews-ideas-2f)
- [A notice when a writer's rank goes up, and the rank on story cards (IDEAS-3a)](#a-notice-when-a-writers-rank-goes-up-and-the-rank-on-story-cards-ideas-3a)
- [A printable class invite sheet and "Who has replied" (IDEAS-3b)](#a-printable-class-invite-sheet-and-who-has-replied-ideas-3b)
- [The class link as the invitation (IDEAS-3c)](#the-class-link-as-the-invitation-ideas-3c)
- [Joining spaces: a welcome note and a note with a request (IDEAS-3d)](#joining-spaces-a-welcome-note-and-a-note-with-a-request-ideas-3d)
- [Help threads with an answer, and threads from a chapter passage (IDEAS-3f)](#help-threads-with-an-answer-and-threads-from-a-chapter-passage-ideas-3f)
- [Handing a space over to a moderator (IDEAS-3e)](#handing-a-space-over-to-a-moderator-ideas-3e)
- [The waiting list (WAITLIST-1)](#the-waiting-list-waitlist-1)
- [The Writers' hub and Resources (G9a)](#the-writers-hub-and-resources-g9a)
- [The simplified design: foundations (CALM-1)](#the-simplified-design-foundations-calm-1)
- [The trial: Report a bug and computers only (TRIAL-1)](#the-trial-report-a-bug-and-computers-only-trial-1)
- [One premium check and the free limits (PREMIUM-1)](#one-premium-check-and-the-free-limits-premium-1)
- [A writer's series (PREMIUM-2a)](#a-writers-series-premium-2a)
- [Series items shared by the books (PREMIUM-2b)](#series-items-shared-by-the-books-premium-2b)
- [A book joins a series (PREMIUM-2c)](#a-book-joins-a-series-premium-2c)
- [What readers see of a series (PREMIUM-2d)](#what-readers-see-of-a-series-premium-2d)
- [Download the Atlas (PREMIUM-3)](#download-the-atlas-premium-3)
- [Right-to-left stories (RTL-1)](#right-to-left-stories-rtl-1)
- [Names for characters (S1-E3-28)](#names-for-characters-s1-e3-28)

</details>

## Where the app starts

1. **`index.html`** is the only HTML page. The browser loads it first. Its viewport has `viewport-fit=cover`, so on a phone the page draws under the status bar and the home bar, and two `theme-color` metas give the browser's own bars the day or night page colour (CALM-1). Its `<head>` runs `public/theme-init.js`, which picks light or night mode before anything draws and sets both metas to the page colour in force. Then `public/zod-init.js` sets zod to work without eval, before any schema is built (QA-1c). It holds an empty `<div id="root">` and loads `src/main.tsx`. On some addresses the server first writes the page's own words into that root for search engines (`injectIntoRoot()` in `server/link-preview.ts`); `#root > :not(div)` in `src/styles/index.css` keeps them out of sight (search engines and screen readers still read them). Until the app draws its frame, `index.html` shows a start-up placeholder after the root (`#boot-skeleton`: the top bar and grey blocks in the page's shape, with a soft sweep of light), which hides itself once the root holds the app's `<div>`; without JavaScript a `<noscript>` style shows the words instead. Then each page shows `PagePlaceholder` (or `PlaceholderShelf`, `PlaceholderComments`) while its content loads: skeleton screens, Robert, 10 Dec 2026, in place of raw words or an empty page. Its `<title>` is filled in from the brand config at build time by `vite.config.ts`.
2. **`src/main.tsx`** starts the app in four steps: find the root element, start the translations (`src/lib/i18n.ts`) in the language this browser last chose, or the browser's own on a first visit (`src/lib/language-preference.ts`); only that language's text downloads (`src/lib/i18n-loading.ts`, SPEED-3; a later switch downloads the other one inside `changeLanguage()`, before the screen changes), build the router from `src/app/router.tsx`, and draw everything inside `src/app/AppProviders.tsx`.
3. **`src/app/AppProviders.tsx`** wraps every screen with the shared services: TanStack Query (the data cache that hooks use to talk to Supabase) and i18next (translations).
4. **`src/app/router.tsx`** lists every address and the page it shows. Every public page sits inside **`src/app/shell/AppLayout.tsx`**: a "Skip to content" link, the header (the `TopBar` from 1024 px; below that `PhoneHeader` with the floating `TabBar`, or `FocusHeader` where a person types or reads, or the logo alone on the log-in and joining pages, chosen by `src/app/shellScreens.ts`; G4 SHELL), the page in `<main>`, then the `Footer` through `PageFooter` (the page's own summary for search engines, `FooterPageSummary`, loaded lazily with the 53 rows of `footerPages.json` and picked by `footerPageKey.ts`; pages give names through `useFooterPageValues`; on a story's page and in the reader the story statement instead, `StoryFooterAbout`, with its closing line from `statementClosingLine`; FOOTER-SEO-1; the official social profiles under the words, `FooterSocialLinks`, read from `brandSocialProfiles` in `src/config/socialProfiles.ts`, the same list the home page's `sameAs` data uses; SOCIAL-FOOT-1, SEO-SAMEAS-1; five columns of links from `footerColumns` in `src/app/navigation.ts`, which share the Write links with the visitor's menu; `linksFor` gives a member the tool and a visitor the page about it; S1-E11-100, the Night mode button and the language drop-down, placed as the design files draw it at 1440, 768 and 390 px; NIGHT-2). The English / Română drop-down sits only in the footer, Settings has a Language section in its Account group (`LanguageSettingsSection`, /settings#language; NEWLOOK-12a) and the top bar has no language menu (bundle FIX-3); `useAccountLanguage` shows a signed-in person's account language (S1-E1-04), and `useFirstVisitLanguage` shows a first-time visitor the language for their country (MARKETS-2a). Today: `/` shows the website home page (`WebsiteHomePage`, text from the CMS, S1-E5-08); `/design` shows every component (development and staging only); any other address shows "This page isn't here" (`NotFoundPage`, S1-E1-05; on the joining band since NEWLOOK-12b, board J29).
5. **`src/features/<feature>/components/<Page>.tsx`** is the page itself, for example `src/features/website/components/WebsiteHomePage.tsx`. Pages build on the shared components in `src/components/ui/`.

**A quick first screen (SPEED-2; Robert, 22 Dec 2026: "The site is very slow").** Three things happen before the app itself has arrived:

1. **The answers come with the page.** Every page function in `functions/` starts `cloudflareStartData()` (`server/start-data.ts`; locally `server/pages-functions-plugin.ts` does the same). It asks the database what the page's first screen will ask (`startReadsFor()`), as a visitor and with the visitor's own signed country, and writes the answers into `<script type="application/json" id="start-data">` at the end of `<body>`. The page itself leaves first, so the browser shows the placeholder and downloads the app while the answers are read; the last lines wait for them a second and a half at most. In the browser every database request passes `startAnswerFor()` (`src/lib/startData.ts`, called in `src/lib/supabase.ts`): when the page brought the answer to exactly that question, it is used and nothing is sent. The answers count for ten seconds, in the page's language only; a member uses only those that are the same for everyone. Only a browser opening a page gets them: a robot gets only the page's links (below), and after a page whose reads were mostly late or refused that server makes none for a minute (`server/start-data-gate.ts`), so a slow database is not asked twice. When a first screen gains a read, add it to `startReadsFor()`: `e2e/start-data.spec.ts` fails and names it. On Read the page brings the Popular row and the classics, and every row starts at once; none waits for another (S1-E4-14).
2. **The files come early.** `server/start-files.ts` lists each main page's built files, and `/start-files.js` asks for them at once, by address, language and kind of device, instead of after the app has run. `server/entry-preloads.ts` keeps the lists Vite writes for later pages short: it leaves out the files every page already has.
3. **The grey page shows at once.** The style sheet is applied after the start-up placeholder (`styleSheetAfterPlaceholderPlugin` in `vite.config.ts`), so the placeholder draws before the style sheet is in. A page that waits shows `PagePlaceholder`, which is at least a window tall, so the footer never shows first and then jumps.

**The links in the first HTML (S1-E5-35, 26 Dec 2026).** A crawler that runs no JavaScript found no link on the home page, on Read or on a list, so no way to a story. The same last lines now hold `<nav id="start-links">` with the links the screen shows: `pageLinks()` (`server/page-links.ts`) takes the stories and classic writers from the page's own `browse_stories()` answers and adds the rows' "View more" pages, a list's page numbers and the menus of the top bar and footer (`src/app/navigation.ts`), all in the address's language. For a robot `startDataFor()` makes only the reads that hold links (`linkReadsFor()`) and waits up to five seconds; while the database is slow a page has its menus alone. A list a robot's page read is kept in Cloudflare's cache for the next robot (`server/crawler-list-cache.ts`): the classics for a day, any other list for half an hour, by the whole question and the country, so each language has its own copy, the classics included (S1-E5-39). A person's page never uses a kept list. A robot's answer that takes over three seconds counts as late, and late answers for robots stop only the robots' reads for a minute (`server/start-data-gate.ts`). The same cache keeps a book's or story's facts, the writer's other works and the live guides (`keptFunctions`), a classic's for a day and the rest for half an hour, each function at an address of its own. The element is out of sight like the page's other first words (`index.html`, `src/styles/index.css`), and `removeBootPlaceholder()` takes it out when the app draws. A page that gains a row of stories needs nothing more; one that gains another kind of link adds it to `ownLinks()`. Tests: `server/page-links.test.ts`, `server/crawler-list-cache.test.ts`.

Three kinds of page have links of their own (part 2). A story page (`server/story-links.ts`) links its writer, category, tags and the writer's other works; "More like this" and a classic's contents already stand in its first words. A member's profile is linked only when `profile_search_head()` says search engines may list it. A chapter page links its story, its writer and, in a classic, the next published chapter: members' chapters are not for crawlers (Robert, 26 Nov 2026). A story that is hidden in the visitor's country or behind the mature gate has no links of its own. The Guides home (`server/guide-links.ts`) links the picked guides, the areas and "New this month", and an area links each of its guides, so every guide is two links from `/guides`, as on the screen; the order is `src/lib/guideOrder.ts`, shared by screen and server. Only a robot's page makes extra reads for this (`server/link-reads.ts`): a person's page uses the answers it already has. Tests: `server/own-page-links.test.ts`.

**A page opened during a release (S1-E1-15).** A release reaches Cloudflare's servers one after the other, so for up to about 30 seconds a page can ask for a file that isn't there yet. While the placeholder shows, `public/release-guard.js` (a plain script in `index.html`, before the app's files) notices that the first script, a file it imports or the style sheet failed, and loads the page again after 1, 5, 10 and 20 seconds, four times at most in five minutes, and never once somebody has typed on the page. Once the app has drawn, `src/features/errors/lib/staleBuild.ts` does the same job for the files of later pages. The address of `/start-files.js` carries a mark of the build (`startFilesAddress()`), so a browser never uses an older release's list. Tests: `scripts/release-guard.test.ts`, `server/start-files.test.ts`, `e2e/release-guard.spec.ts`.

**A page answer has 10 ms of computing time (S1-E1-20).** Cloudflare stops a page function that uses more, and the visitor sees "error code: 1102" (waiting for the database doesn't count). The first `Intl.NumberFormat`, `Intl.DisplayNames`, `Intl.DateTimeFormat`, `Intl.ListFormat` or `Intl.Collator` on a new machine takes about 10 ms by itself, so nothing that a public page runs in `server/` or `functions/` may use one (`Intl.PluralRules` and `Intl.Locale` are quick). Numbers come from `wholeNumberWords()` (`src/lib/whole-number.ts`) and the language after an unknown author from `authorLanguageName()` (`server/author-language-names.ts`). Tests: `src/lib/whole-number.test.ts`, `server/author-language-names.test.ts`.

The product name, site, email addresses and social handle come from **`src/config/brand.ts`** only (decided 17 Oct 2026, 12:47). Translations say `{{productName}}` and i18next fills it in from that file. A test (`scripts/find-hard-coded-brand-values.test.ts`) fails if any of those values is typed anywhere else in `src/`, `supabase/`, `public/`, `e2e/` or `index.html`.

## How a click travels

This is the pattern every feature follows. The first real round trip is saving the interface language (S1-E1-04, traced below); sign-up (S1-E2-01) adds the next.

```
Screen (component)            src/features/<feature>/components/StoryForm.tsx
  │  the reader clicks "Save"; the component calls a hook
  ▼
Hook                          src/features/<feature>/hooks/useSaveStory.ts
  │  TanStack Query's useMutation / useQuery; caches the answer, shows loading and errors
  ▼
API call                      src/features/<feature>/api/saveStory.ts
  │  supabase.from('stories').insert(...) or supabase.rpc('save_chapter_draft', ...),
  │  typed with the generated src/lib/database.types.ts; the request carries the user's sign-in token
  ▼
Supabase (Postgres)           supabase/migrations/<time>_<story>.sql
  │  first a table grant decides if the role (anon or authenticated) may use the table at all,
  │  then a row-level security policy decides which rows this user may see or change (CLAUDE.md
  │  rule 1); if not, the database refuses, whatever the screen showed
  ▼
Table                         public.stories
  │  the row is saved (or refused)
  ▲
  └─ the answer travels back the same way: table → policy → API call → hook (updates the cache)
     → component (shows the result, or a plain-language error from the locale files)
```

Things that need a secret or talk to another company (email, the picture check, Yoti) go through an **edge function** in `supabase/functions/<name>/` instead of straight to a table. The browser never holds the service role key (CLAUDE.md rule 2).

## Where things live

| Folder or file | What it holds | Built by |
| --- | --- | --- |
| `src/main.tsx`, `src/app/` | Start-up, providers and the route list | S1-E1-01 |
| `src/app/shell/`, `src/app/navigation.ts`, `src/app/shellScreens.ts` | The frame around pages: top bar, the narrow-screen headers and tab bar, footer, staff bar, and the links each one shows (only pages that exist); `NotFoundPage.tsx` for any unknown address; `useFooterColourPastTheEnd.ts` gives the space past the page's end the footer's colour on an iPhone | S1-E1-03, S1-E2-QA, G4, S1-E11-108 |
| `src/components/ui/`, `src/components/icons/` | Shared components (buttons, drop-down, fields, pills, chips, cards, shelves, notices, ad slots) and the few plain icons; see its README | S1-E1-03 |
| `src/components/covers/DrawnCover.tsx` (writer line) | The title and the writer on every drawn cover's label (canvas V92): `penName` draws the writer under the title after a short raspberry line (`.cover-words-by` in index.css); `StoryCard` takes a `writer` and writes nothing naming the story under the cover, only the facts | TITLES-V92 |
| `src/components/ui/SafeMarkdown.tsx`, `safeMarkdownElements.ts` | The one renderer for text a member wrote (comments, forum posts, Story world entries, chapters): no raw HTML, only the preset's elements, safe links only. Its SQL partners are `has_html_tag()` and `has_unsafe_link()`, which every `check_*_text()` calls on save | QA-5 |
| `src/lib/namespace-translations.ts` | `createNamespaceTranslations()`: the register function and hook every feature's own text file uses | QA-5 |
| `scripts/mutation/` | The SQL mutation script, run by hand: it breaks a safety rule on purpose and checks a database test notices | QA-3 |
| `src/features/theme/` | Light and night mode: the footer's Night mode button (`NightModeButton`), the Device / Light / Night choice in Settings and the hook that applies it | S1-E1-03 |
| `src/features/time-zone/` | Keeps the time zone of a signed-in member's device (`TimeZoneKeeper` in `AppLayout`), so quiet hours and reminders follow their own clock | S1-E7-04 |
| `src/features/language/` | The language menus (only the open interface languages, `useOpenInterfaceLanguages`), the hooks that switch and save the language, the first-visit language from the browser (`useFirstVisitLanguage`, LANG-3), the reading languages (`ReadingLanguagesSection`, `useReadingLanguageFilter`), and the Supabase calls for `profiles.locale` and `profiles.reading_languages` | S1-E1-04, MARKETS-2a, MARKETS-2c |
| `src/features/reporting/` | The shared Report button and dialog (`<ReportButton>`), the one report form; see its README and architecture 1.7.11 | S1-E10-01 |
| `src/features/moderation/` | The report queue and the case page of the admin site: tiers, deadlines, grouped reports and the decision; see its README | S1-E10-03a |
| `src/features/contact/` | "Write to us": the Contact us form, through our own Pages Function and Brevo; see its README | S1-E14-04 |
| `src/features/notices/` | "Report illegal content": the public report form and the authorities' removal-order contact point, through our own Pages Function; see its README | S1-E10-02 |
| `src/features/safety/` | "Is someone in danger right now?": the helplines for the reader's country, on the report dialog and the contact page; see its README | S1-E10-13a |
| `src/features/ads/` | The ad slots of the app's pages (`<PageAdSlot pageKey position context>`), filled by `page_ads()` from the page's context only, with "Why this ad?"; visitors see them too since ADS (Robert, 2 Dec 2026); every slot and rail draws nothing while the `ads_paused` flag is on (`useAdsPaused`, `ads_are_barred()`; ADS-PAUSE, Robert, 9 Dec 2026); see its README | S1-E12-01 |
| `src/features/legal/` | The Legal centre (`/legal/:documentSlug`, Romanian under `/ro`) and the "We've updated our Terms" notice; see its README | S1-E14-01 |
| `src/features/auth/` | Who is signed in (`useSession`), sign-up (`/sign-up`, `/join/<code>`), email confirmation (`/auth/confirm`) and the top bar's "Join for free"; sign-in comes with S1-E2-05 | S1-E14-01, S1-E2-01 |
| `src/features/flags/` | The public feature flags for screens that change with them (`useFeatureFlags`) | S1-E2-01 |
| `src/features/errors/` | Our own error log's browser side: the global handlers, the router's error page ("Something went wrong on our side"), the one quiet reload when a tab still runs an older release, and the scrubbing before anything is sent; see its README | S1-E1-05 |
| `src/features/maintenance/` | The maintenance page and the gate in AppLayout that shows it while `maintenance_mode` is on (staff and the log-in pages excepted) | S1-E1-05 |
| `src/features/offline/` | The "You're offline" / "You're back online" banner under the top bar | S1-E1-05 |
| `src/config/appVersion.ts` | The build's version for error reports: the short commit on Cloudflare, `local` elsewhere (set in `vite.config.ts`) | S1-E1-05 |
| `src/schemas/` | zod rules shared by forms and (later) edge functions, starting with `signUp.ts` | S1-E2-01 |
| `src/lib/plainChecks.ts` | Small checks for the answers every page reads first, in place of zod, which then loads only with the forms (notices, avatars, a play's characters, ads, tips, missing parts); a test compares each with its zod schema where one exists | S1-E1-29 |
| `src/lib/forms/useMissingField.ts` | `useMissingField()`: a member form's button stays pressable and, pressed with a required field empty, says what is missing beside it and moves the focus there; the guard in `src/test/designRules.test.ts` keeps member buttons from greying out while a field is empty | design books item 9 |
| `src/lib/query/optimistic.ts` | `showOptimistic()` and `rollBack()`: Like, Follow and Add to a bookshelf change on screen before the database answers and go back, with the button's failure note, if it says no (`useChapterLike`, `useFollow`, `useStoryLibraryState`) | design books item 13 |
| `src/lib/loading/useShowAfter.ts`, `src/components/ui/PlaceholderShelf.tsx` and `PlaceholderComments.tsx` | While a row of covers or a list of comments loads, grey shapes in the real layout show after 300 ms (never a spinner), marked `aria-busy` with a short line for screen readers: Discover and Home rows (`DiscoverShelf`, `DiscoverPage`), the Library shelf, the chapter's comments and a paragraph's thread. `shelfRowStyles.ts` holds the row grid both share | design books item 15 |
| `src/lib/undo/` and `src/components/ui/UndoNote.tsx` | `UndoProvider` (in `AppProviders`) and `useUndo().offerUndo({ message, undo })`: a removal happens at once and a note at the bottom offers Undo for 8 seconds, paused while the pointer or focus is on it. Used by comment delete (`restore_comment()`), unfollow, Remove on a bookshelf and relationship delete (`restore_character_relationship()`); deleting a story, a character or an account still asks first | design books item 14 |
| `src/lib/birthDate.ts` | The full date of birth from the Day, Month and Year boxes, the exact age and what sign-up says about it, the same as the database's `sign_up_birth_date()`, `age_on()` and `sign_up_age_outcome_for_age()` (replaces `src/lib/age.ts`, the year and month rules) | DOB-1 |
| `functions/`, `server/` | Cloudflare Pages Functions (`functions/api/…`, run by Cloudflare next to the site) and their logic (`server/`), served locally by `server/pages-functions-plugin.ts`; the first is the leaked-password check (ADR 0003). `functions/s/[[path]].ts` → `server/link-preview.ts` puts the Open Graph tags into every shared story and chapter page (S1-E4-04); `functions/index.ts` and `functions/help/[[path]].ts` → `server/website-head.ts` do the same for the home page and help pages (S1-E11-37) | S1-E2-01, S1-E4-04, S1-E11-37 |
| `supabase/templates/` | The Supabase Auth emails in Romanian and English, generated by `npm run emails:build` from `src/locales/*/email.json` and the brand config; never edited by hand | S1-E2-01 |
| `content/legal/`, `scripts/build-legal-migration.ts` | The legal drafts (English, and Romanian draft translations in `ro/`) and the script that turns a new version into a migration | S1-E14-01 |
| `src/features/design-system/` | The /design page: every token and component on one page, with live contrast ratios | S1-E1-03 |
| `src/config/brand.ts` | Product name, site, email addresses, social handle and company name (front end only) | S1-E1-01, S1-E1-03 |
| `src/features/writing/` | The writer's side: `/write` (Your writing, with the writer dashboard of S1-E3-07: `writer_dashboard()`, totals only, "fewer than 5" below five), `/write/new` (the new story form), `/write/s/:storySlug/settings` (story settings, delete and undo), `/write/s/:storySlug/c/:chapterCode` (the chapter editor and its autosave), the tag rule, the Markdown converters, `create_story()`, `update_my_story()`, `save_chapter_draft()`; see its README | S1-E3-01, S1-E3-05, S1-E3-02a, S1-E3-07 |
| `src/features/manuscript-import/` | `/write/s/:storySlug/import`: a writer brings a .docx, .pdf, .odt, .rtf, .epub, .html, .txt or .md file, reviews the chapters found in it and saves them as drafts. The file is read in the browser (a worker) and never uploaded; each chapter goes through `import_chapter()`, which takes the same chapter twice without making a double | S1-E3-31, S1-E3-32, S1-E3-39, S1-E3-41 |
| `src/features/story-languages/` | One story in several languages, the writer's side: `/write/s/:storySlug/languages`, `/write/s/:storySlug/translate` and `/write/s/:storySlug/translate/:chapterCode` (the side-by-side translation editor); see its README | TRANSLATE-1c |
| `src/features/reading/` | The reader's side: `/s/:storySlug` (the story page) through `get_story_page()`, the label pills, the chapter reader and, for signed-out visitors, the teaser and the "No preview" notice; see its README | S1-E3-05, S1-E3-06, S1-E4-01a, S1-E4-04 |
| `src/features/people/` | Writer profiles (`/u/:handle`) through `get_writer_profile()`, blocks (`set_block()`, the block dialog, Settings' "Blocked accounts"), the bio, and the shared `<FollowButton>` for writers and stories; see its README | S1-E5-05, S1-E6-05 |
| `src/features/writing-timer/` | The countdown and stopwatch in the chapter editor, with an optional word target; nothing is saved; see its README | S1-E3-30 |
| `src/features/discovery/` | Discover (`/discover`), and one list page for every See all, category, tag and writer list (`/discover/all/:listKind`, `/discover/c/:categorySlug`, `/discover/t/:tag`, `/u/:handle/stories`), all through `browse_stories()`; filters and sort live in the address; see its README | S1-E5-01, S1-E5-09, S1-E5-02 |
| `e2e/support/lookCheck.ts` | The look check of the design books (user stories Section 1): `findLookIssues(page)` walks every visible element and lists each text size, weight, corner, padding, margin or gap outside the allowed values; `expectLookRules(page)` fails a test on any. It leaves out screen-reader-only parts, the reader's story text (`data-story-text`, sized in Aa), drawn covers and anything marked `data-look-exempt`. `e2e/look-rules.spec.ts` runs it on the main member pages | Design books, Section 1 |
| `e2e/size-and-fit.spec.ts`, `e2e/break-test.spec.ts` | The size and fit checks of Robert's size and fit rules (11 Dec 2026): the main pages at 320, 390, 768, 1024, 1440 and 1920 px and at 200% zoom, with the long-word pseudo-locale (`src/lib/pseudo-locale.ts`, every interface text about 40% longer, switched on by the `pseudo-locale` localStorage flag only in builds made with `VITE_PSEUDO_LOCALE=true`, which `playwright.config.ts` sets) and in Romanian, against a throwaway writer with the longest username, pen name and titles the database takes (`e2e/support/longContent.ts`). Each page must not scroll sideways, overlap headings or controls (`e2e/support/noOverlap.ts`) or lose cut text for screen readers (`e2e/support/cutText.ts`). The break test adds very long unbroken words, empty pages, a slow network, double clicks, the keyboard path through the top bar and a dialog, reloads, Back after a form and uncaught page errors | NEWLOOK-QA |
| `src/components/covers/` | `DrawnCover` (every cover we draw: the 22 designs, including G9c's Arches, Rings and Forest waves and the brand page's Blush dots, Sky lines and Gold grid (design books covers part 2), the 9-colour palette, the full title at every size), `coverDesigns.ts` (the designs, colours and pattern artwork from the NewStory board) and `automaticCover.ts` (a skipped cover gets one of the 7 first patterned designs from the story's ID, never a flat colour (LOOK-1) and never one of the designs marked New (G9c's three and the brand page's three), so existing automatic covers keep their look; `designsForRow()` keeps two neighbours in a row apart) | S1-E3-01, S1-E3-13, G9c |
| `src/components/icons/` | The icons, all from Phosphor (S1-E16-63): `NavIcon` (top bar and tab bar), `StoryIcon` (story page and reader), `ActionIcon` (buttons, notes and rows on the other pages), the sets of one area (`StaffMenuIcon`, `GuideAreaIcon`, `MoodIcon`, `AboutIcon`) and single marks (tick, cross, arrows). `PhosphorIcon` draws them all. The lists are in `phosphor/`, with a README on how to add one; the drawings come from the development package `@phosphor-icons/core` (S1-E16-67) |
| `src/features/avatars/components/PersonAvatar.tsx` | The one small round avatar beside a person's name (posts, comments, notifications, chats, followed writers, writers in search, the dashboard's latest comments): initials in Inter 600 on a plain circle of the person's colour, the drawn avatar over them | LOOK-7, CALM-3 |
| `src/components/ui/Shelf.tsx`, `useShelfScroll.ts`, `ShelfArrows.tsx` | Every sideways row of stories (CALM-4): 5 whole covers from 1024 px, 4 from 600 px, 2.3 on phones, no fade and no scrollbar; Previous and Next at the top right beside "View 54" move one screenful and are aria-disabled at the ends; phones swipe and snap. Tests in `Shelf.test.tsx` and `e2e/design-page.spec.ts` | S1-E1-03, CALM-4 |
| `src/features/<feature>/` | One folder per feature: `components/` (screens), `hooks/` (data hooks), `api/` (Supabase calls) and a `README.md` | each feature story; `home/` by S1-E1-01 |
| `src/lib/` | Shared helpers: `i18n.ts` (translations), `i18n-loading.ts` (only the language someone reads in downloads; the reader speed fix and SPEED-3; the text of the reader's feature namespaces, people, ads and library, loads there too, so `createNamespaceTranslations()` gets none for them), `utils.ts` (`cn` for class names), `database.types.ts` (generated, never edited by hand), `supabase.ts` (the one browser client, loaded on demand; null without settings), `language-preference.ts` (the language kept in this browser), `romanian-text.ts` (ş and ţ become ș and ț), `query-retry.ts` (a refused read, 401 or 403, isn't retried, and a read the database stopped for taking too long is asked once more, S1-E5-41; api/ functions keep the response status as the error's cause), `one-time-step.ts` (marks a read that may never be asked twice, such as the link of an email; `useForgetLastPerson` leaves it alone, S1-E2-36), `browserBarColour.ts` (`matchBrowserBarsToPage()`: the `theme-color` metas take `--paper`, the staff frame's page colour on a staff page, called by `applyTheme`, `applyLook`, `applyHighContrast` and the staff area's `StaffBrowserBars`, so a phone's bars match the page instead of showing black; CALM-1), and later `platform/` adapters | S1-E1-01, S1-E1-02, S1-E1-04, S1-E2-QA, CALM-1 |
| `src/locales/ro/`, `src/locales/en/`, and one folder for each later language | All interface text, one JSON file per namespace; same keys in each (staff texts only in ro and en) | S1-E1-01, S1-E1-04, S1-E18-05 |
| `src/styles/` | `tokens.css` (every colour: Lilac mist by day, one block per other look under `data-look` (G2), monochrome greys at night on one flat #0E0E10 page with solid grey boxes and no blur or shadows (NIGHT-1, NIGHT-2), with Valentino main buttons in Lilac mist and each theme's own button colour in the others (`[data-theme='night'][data-look=…]`; the flat themes bundle, 23 Nov 2026) and the staff set under `data-area="staff"` (since NEWLOOK-14 the new look itself, pinned whatever look a member picked: the lilac bar and side menu by day, #0E0E10 with a #141416 bar at night, violet #7B3A91 for the open page, and `--staff-warn` red by day or amber #FFC98A at night only for warnings), plus fonts, type sizes, radii and shadows, from the liquid glass handoff), `fonts.css` (self-hosted fonts: Funnel Display for headings, Inter, Literata for story text and Playwrite Cuba for handwriting; FONTS), `index.css` (global rules: the flat page colour on `<html>` with nothing painted behind it (no mesh or gradient since the flat themes bundle, 23 Nov 2026), the type styles `type-display` to `type-reading` and the `cover-edge` hairline on every cover (CALM-1), glass blur on `bg-surface`, the main website's 3D liquid glass on member cards, floating bars (`glass-float`), nav pills (`nav-track`, `nav-bubble`) and coloured bands (`glass-band-deep`, `glass-band-tint`), with the main button's lighter hover colour `--plum-hover-*` (GLASS-2, guarded by `scripts/glass-like-website.test.ts`), focus ring with its halo, reduce motion and reduce transparency, tmc-* classes), `contrast-pairs.ts` (the pairs CI checks in all four looks, `scripts/token-contrast.test.ts`, which also follows a token that names another, such as `--thread: var(--accent)`) | S1-E1-01, S1-E1-03, G1, CALM-1 |
| `src/schemas/` | zod schemas shared with edge functions | first story with a form or function |
| `src/test/` | Test set-up; later fixtures and MSW mocks | S1-E1-01 |
| `public/` | Files copied as they are into `dist/`: `_redirects` (every address serves `index.html` on Cloudflare Pages), `assets/404.html` (a missing file in `/assets/` answers 404 and nobody keeps it, S1-E1-12), `theme-init.js` (light or night before the first paint, and the browser bars' colour, CALM-1) and `zod-init.js` (zod without eval, QA-1c) and `ads.txt` (the AdSense publisher allowed to sell ads on the site; `index.html` carries the matching `google-adsense-account` meta tag, S1-E12-04) | S1-E1-01, S1-E1-03 |
| `server/security-headers.ts` | The Content Security Policy and the other security headers. `vite.config.ts` writes them into `dist/_headers` for Cloudflare and sends them from `vite preview`, so every e2e test runs under them; the `/s/` and `/c/` functions add them to their own answers. A new outside address the app loads must be added here and in `scripts/check-third-party.ts` (rule 7). The advert servers are named only while `isAdNetworkInUse` is true (false while adverts are paused); the end-to-end tests let them in with `PREVIEW_ALLOWS_AD_NETWORK` | QA-1c, SETTINGS-1 |
| `supabase/config.toml` | Local Supabase settings; also read by Supabase's GitHub integration | S1-E1-01 |
| `supabase/migrations/` | Every schema change, as SQL files. The only way the database changes (CLAUDE.md rule 3). Staging gets them from Supabase's GitHub integration when main changes | S1-E1-02 onwards |
| `supabase/functions/` | Edge functions (Deno), the only code that may hold the service role key; logic in a plain file next to `index.ts` so Vitest can test it | S1-E13-04 (`storage-sweep`), NEWLOOK-13b (`link-cards`) |
| `supabase/tests/` | pgTAP database tests: an allowed and a denied test for every policy, plus the CI guards (`001` RLS on every table, `002` table kinds and `user_id`, `003` table grants match the policies) | S1-E1-02 onwards |
| `supabase/seed.sql` | The 16 synthetic seed personas (accounts, profiles, staff roles); never real data | S1-E1-02 |
| `supabase/README.md` | The database conventions every migration follows, the account gate and the persona list with the shared test password | S1-E1-02 |
| `e2e/` | Playwright tests in a real browser, with axe accessibility checks. `e2e/support/personas.ts` signs a seed persona in against the local Supabase (no sign-in screen needed). Every spec takes `test` and `expect` from `e2e/support/test.ts`, which closes the browser contexts a test leaves open, so the signed-in pages from earlier specs don't slow later ones in the same CI shard (`scripts/e2e-imports.test.ts` fails on a spec that imports Playwright's `test` directly). Tests run one at a time, because they share the personas, the seed story and site-wide flags in one database. A test that checks a signed-in screen in one language saves that language on the persona first (the account's language wins), and `e2e/support/animations.ts` waits for slides to stop before the next key | S1-E1-01, S1-E1-04, S1-E1-QA, TOOL-1 |
| `scripts/` | Repository checks: the i18n check, the brand-value check, the generated-types check, the story issue sync (S1-E1-01); the policy-test coverage check and the bundle secret scan (S1-E1-02); and their tests | S1-E1-01, S1-E1-02 |
| `scripts/ops/` | Operations scripts run by a person, never by CI: `check-uptime.ts` (what "up" means, run after a deploy) and `compare-restore.sh` (checks a restored database row for row in the restore drill). Runbooks: `docs/runbooks/uptime-checks.md`, `docs/runbooks/restore.md` | QA-8 |
| `scripts/release/` | `sign-android-bundle.sh` signs the Android file for Google Play and locks it with a password; `check-database-settings.sh` keeps a secret database key out of it. Only the job `.github/workflows/android-release.yml` runs them, by hand on main and after Robert approves; the tests use invented keys. Runbook: `docs/runbooks/android-release.md` | S1-E16-86 |
| `.github/workflows/`, `.github/dependabot.yml` | CI (`ci.yml`), the disabled production release, the story issue sync. In `ci.yml` every pull request, and main once a night, run every job: `checks` (which starts with `npm audit --audit-level=high`), `database`, the ten browser test parts (`e2e-shards`) and `e2e`, which passes only when all ten did (CI-4; the check main's ruleset asks for). A push to main runs `checks` and `database`. `scripts/ci/browser-parts.ts` shares the test files out, so that each part takes about the same time (S1-E1-28). Dependabot opens one grouped pull request a week for packages and one for Actions. Both Supabase-backed jobs start Supabase through `scripts/ci/start-supabase.sh`, which tries three times when the image registry is busy | S1-E1-01; full tests on every pull request, 8 Nov 2026; audit, Dependabot and the start script, QA-9 |
| `.claude/` | Claude Code settings and the SessionStart hook: on every start and resume it puts Node 24 first on PATH (through `CLAUDE_ENV_FILE`), starts Docker for the local Supabase stack if it is down, and installs packages when the lock file changes | S1-E1-01, Tooling (18 Oct 2026) |
| `docs/` | Architecture, Definition of Done, commands, older rules, decisions, stories, runbooks, this tour; `mocks.md` (mocks and stubs still on); `epic-reports/` (one report per epic check) | starter kit, then every story |
| `design/` | Boards, renders and pictures. Start with `design/README.md`: it links the boards to build from. The simplified design (20 Nov 2026) is in `design/boards/simplified/` (its nine boards) and `design/simplified-system/` (its design system: rules, tokens, `bundle.css` and 21 components), as reference only; `design/boards/README.md` lists the first boards of October | starter kit, CALM-1 |
| `design/assets/*.svg` | The 16 drawn cover backgrounds and the old boards' doodles, kept as a record only (the app draws no doodles, NO-DOODLES) | canvas |

**Where the app runs.** Locally: Vite's dev server plus the Supabase CLI in Docker. Staging: Cloudflare Pages project `ghemotoc` builds `main` (`npm run build`, output `dist`) and gives each pull request a preview link; Supabase's GitHub integration applies migrations to the staging project. Production: a tagged release, approved in GitHub (`.github/workflows/release-production.yml`, switched off until a production project exists).

**Checks.** `npm run checks` (`scripts/run-all-checks.sh`) runs `npm run lint`, `npm run typecheck`, `npm run types:check`, `npm test`, a reset of the local database, `npx supabase test db`, `npm run test:e2e` and `npm run i18n:check`; after a build, also run `npm run scan:bundle`. The reset keeps the database tests independent of what ran before, and e2e puts the seed personas' language back when it ends (`e2e/support/global-teardown.ts`). CI (`.github/workflows/ci.yml`) runs all of them on every push to a pull request, drafts included, and again after every merge to main: lint, types, unit tests, i18n and the build in `checks`, then database (about a minute) and e2e (over 2 hours on one machine, so it runs in 4 shards of about 40 minutes, QA-3). Mark a pull request ready for review once every job is green. Locally, run only what your change touches, or a test that failed, to debug it (Robert, 8 Nov 2026: the repository is public, so Actions minutes are free; replaces the 1 Nov 2026 rule that skipped the long jobs on pull requests).

## The apps (APPS-0, ADR 0017)

The iPhone, iPad and Android apps (and later the desktop app) are Kotlin Multiplatform, in `apps/kotlin/`; the website stays in `src/`. Both are built from the same sources: the database, the locale files, the design tokens and the brand config (architecture 1.14). A tap in an app travels like a click on the website: screen (Compose, in `apps/kotlin/shared/`) → the Supabase Kotlin client → the same SQL function or table → the same RLS policy. The Kotlin types, texts and theme are generated by `scripts/contracts/` and never edited by hand. Staff screens are website only. Who owns which folder is in `CLAUDE.md`, section Apps.

Start reading at `apps/kotlin/README.md` (APPS-1): `settings.gradle.kts` lists the modules, `shared/ui/.../App.kt` is the root of every screen, `shared/core/.../AppLayout.kt` picks the phone or tablet layout from the window width, `androidApp/.../MainActivity.kt` hosts the Android frame, `iosApp/iosApp/Shell/RootTabView.swift` draws Apple's own tab bar and hosts each tab's screen through `shared/ui/src/iosMain/.../navigation/PhoneShellBridge.kt` (APPS-IOS-1), and `.github/workflows/apps.yml` builds both apps on every pull request. The four bottom tabs (Home, Library, Write, Profile) are `shared/ui/.../navigation/TopLevelDestination.kt`; each tab's first screen is `TabRoot()` and Search's is `SearchRoot()` in `TabRoot.kt`, shared by the Android and iPhone frames. On Android, `androidApp/.../frame/PhoneFrame.kt` (APPS-ANDROID-1) draws the Material 3 bottom bar and keeps one history per tab, with predictive back and edge-to-edge drawing; its routing rules are in `TabRoutes.kt` with JVM tests, and `FrameResources.kt` is the one place the tab names and icons come in from the generated texts and icons. A screen opens another with `LocalAppNavigator.current.open(AppRoute.Story(...))` (`shared/ui/.../navigation/AppRoute.kt`, `AppNavigator.kt`, APPS-ANDROID-2); `RouteScreen()` draws it, and each frame pushes it on its own native back stack (Android: `NavHostAppNavigator.kt`; iPhone: `iosApp/iosApp/Shell/NavigationHost.swift` with `RouteStack.swift`, one SwiftUI `NavigationStack` per tab, APPS-IOS-4). `frame/SystemBarBackdrop.kt` (APPS-ANDROID-3) paints Android's status bar and button bar in the lilac bar colour, because the app draws edge to edge and the bars are see-through. The app icon (`androidApp/src/main/res/mipmap-anydpi/ic_launcher.xml`) and the opening screen (`Theme.Ghemotoc` in `res/values*/themes.xml`, APPS-ANDROID-4) only point at the generated emblem drawings and launch colours. The Google Play build (`:androidApp:bundleRelease`, shrunk by R8, signed only when the upload key settings exist outside the repository) is described in `apps/kotlin/README.md` (APPS-ANDROID-5). To add a screen, add an `AppRoute`, its `fromKey()` branch and its `RouteScreen()` branch. Data comes from `shared/data/` (APPS-3): a screen's view model (copy `StoryPageViewModel.kt`) asks a repository (`StoryRepository`, `CoverRepository`, `PictureRepository`, `ReadingLanguagesRepository`, `ReportRepository`, `SafetyContactRepository`, `BlockRepository`, `SessionRepository`, `SignInRepository`, `SignUpRepository`, all reached through `GhemotocBackend`), which calls a database function through `DatabaseCalls` and answers a `DataResult`; `ScreenStateLoader` turns it into the `ScreenState` the screen draws. Signing in (APPS-3c) goes screen -> `SignInRepository` (the website's pause and wrong-try rules) -> `AuthCalls` (Supabase Auth) -> `my_app_access()`, which keeps staff accounts out of the apps (APPS-2f). On iPhone, `iosApp/iosApp/Shell/AppDatabase.swift` builds that one backend at launch from the `DATABASE_HOST` and `DATABASE_PUBLIC_KEY` build settings (APPS-IOS-8, `shared/ui/src/iosMain/.../data/PhoneBackend.kt`). The iPhone check (`.github/workflows/apps.yml`) skips itself when a pull request, or a merge to main, changes nothing in `apps/` or `contracts/`: `scripts/ci/app-code-changed.sh` decides, and without a clear answer the check runs (S1-E1-08, CI-5; main: S1-E1-26). GitHub gives us few Macs and cancels a check that waited 15 minutes. So whoever merged an app change starts a lost or red iPhone check on main again until it is green, and no other app change is merged before that.

Pictures writers upload (APPS-PIC-1) come from private storage, so the apps never hold a fixed address. A cover goes `StoryCover` -> `UploadedCover` (`shared/ui/.../covers/`) -> `CoverRepository` -> `story_cover_picture()`; a picture in a chapter goes `ChapterPicture` (`shared/ui/.../pictures/`) with its entry in `ChapterAnswer.pictures`. Both ask `PictureRepository` for a signed address that lasts 30 minutes; `RecentAnswers` hands it out again for 15, and a picture on screen asks again after 10. `LoadedPicture` then downloads the file with Coil and keeps it under the file's own path, so a new address never downloads it twice. A cover that is missing, removed or unreachable leaves the automatic cover. The photos of a recipe or a how-to guide (S1-E16-15) are ordinary chapter pictures: `recipeRows()` and `guideRows()` (`shared/ui/.../reader/LayoutRows.kt`) put them under the head and under their step, and Cook view shows the step's own with `PlainPicture`.

**Text settings in the apps (APPS-RS-1).** `GhemotocBackend.readingSettings` (`ReadingSettingsKeeper` in `shared/data`) holds one set of settings for the reader and Settings › Reading, so a change in either shows in both at once. `change { it.copy(…) }` draws at once and saves the whole set when the reader pauses for 600 ms: `save_reading_settings()` for a member, the phone's own preferences (`DeviceStore`) for a visitor. An account's settings are always read before anything is saved over them, and signing out forgets them. `ReadingLook.kt` in `shared/core` ports `readingStyle.ts` and `nightByClock.ts`, with the shared cases in `contracts/rule-cases/reading-look.json`; `readingTextStyle()` (`shared/ui/.../reading/`) turns the settings into the text's font, size and spacing, and `chapterPaper()` picks the page colour.

**Home in the apps (APPS-HUB-1).** `TabRoot()` draws `HomeScreen()` (`shared/ui/.../home/HomeScreen.kt`). Its `HomeViewModel` holds a `HomeLoader`, which follows the sign-in state, refreshes quietly when Home comes back into view and asks `HomeRepository` for `my_discover_cards()` and `browse_stories()`; the database leaves out what the reader may not see. The page stands on `ListPage` (`components/ListPage.kt`, S1-E16-18a): the bar, the content and an optional `BottomBar`, shared by the four tabs, with loading, empty and error messages in the middle through `ListPageState`; `pageRows()` leaves out the line under the last row. `HomeList.kt` draws the Continue card (no cover) and New chapters; a member who follows nobody yet gets the shelves, with `HomeTipsCard` for the first 14 days (`my_member_hints()`), and a visitor gets `PassageCard` (`landing_passage()`), the shelves and Join free and Log in at the bottom. `covers/` ports the website's cover maker (`src/components/covers/`): change `coverDesigns.ts`, `coverArtwork.ts` or `automaticCover.ts` there first, then `CoverDesigns.kt`, `CoverArtwork.kt` or `CoverChoice.kt`. The words only the apps need are in `src/locales/*/appHome.json`. The rules are tested in `androidApp/src/test/.../covers`, `home` and `stories`.

**A story's page in the apps (APPS-HUB-2, S1-E16-18c).** `RouteScreen()` draws `StoryScreen()` and `ContentsScreen()` (`shared/ui/.../story/`). Both sit in `StoryFrame()`, which owns loading, the question in front of a work for adults (`StoryGate.kt`, a window that must be answered) and the windows: Details (`StoryDetails.kt`, with the rows of `StoryFacts.kt`), Report (`reporting/`) and Block (`people/`). `StoryChapters.kt` lists the first two and last three chapters and folds the ones between; `ChapterFolding.kt` decides which, as the website's `chapterFolding.ts` does. `StoryLanguages.kt` switches between the languages of one story. `StoryPageLoader` holds the page and saves the shelf, the follow and the answer through `StoryPageRepository`, which calls `get_story_page()`, `story_library_state()`, `story_follow_state()` and their saving functions; the database keeps every rule. `StoryRules.kt` decides what the main button does and is tested in `androidApp/src/test/.../story`. `platform/PhoneServices` is the share menu, blur and language names of each phone. The words only the apps need are in `src/locales/*/appStory.json` and `appReporting.json`.

**The reader in the apps (APPS-HUB-3, S1-E16-18f).** `RouteScreen()` draws `ReaderScreen()` (`shared/ui/.../reader/`) for `AppRoute.Chapter`. `ReaderLoader` asks `ReaderRepository` for the chapter (`get_chapter()`), counts the read, keeps the reader's place and saves a like; the database keeps every rule. `ReaderRules.kt` decides what stands in front of the text (a question for a work for adults, a teaser, a chapter with no translation yet). `ChapterMarkdown.kt` turns the chapter's Markdown into plain parts, with `PlayScript.kt`, `PoemLines.kt` and `LayoutRows.kt` for plays, poems, recipes and how-tos; `ReaderText.kt` draws them. A recipe or a guide (S1-E16-26) has rows of its own: `LayoutRowViews.kt` draws them, `CookState` keeps the servings, ticks, timers and step on the phone (`DeviceNotes`, 12 hours for the step), `CookView()` shows one step at a time over the page and `RecipeAmounts.kt` in `shared/core` does the sums, tested on the website's own cases (`contracts/rule-cases/recipe-amounts.json`). `ReaderPage()` holds the bars, which a tap hides, and `ChapterEnd()` the one main button after the text. After the last chapter of a finished book that button starts the next book of the series (`NextBook.kt`, S1-E16-71, the website's rule of S1-E21-06). `ReadInSheet()` lists the languages of the chapter; picking one, like the next chapter, takes the place of this chapter, so Back returns to where the reader came from. `TextSheet()` has the text settings: it changes `backend.readingSettings`, which saves them on the account, or on the phone for a visitor, and `chapterPaper()` picks the page colour once per chapter. `ChapterPicture()` draws the pictures, each with Report. The reader takes the whole phone: `AppRoute.isFullScreen` tells both frames to hide the tab bar. The parsing, rules and loader are tested in `androidApp/src/test/.../reader`; the words only the apps need are in `src/locales/*/appReader.json`.

**Film scripts, songs and audio dramas in the apps (S1-E16-90).** `ReaderText` asks `scriptParts()` (`reader/ScriptLines.kt`) for a film script: each line is a scene, action, character, bracket, dialogue or transition, and `ScriptText.kt` gives each its place, halved at the largest text. A song is a poem whose stanzas may open with a name in bold brackets (`songPartName()` in `PoemLines.kt`). An audio drama is a play with lines that are heard (`soundLine()` in `PlaySounds.kt`). What counts as a name, a sound or a kind of line is in `tech.ghemotoc.core.rules.ChapterLines`, a port of the website's `filmScript.ts` and `chapter-bracket-names.ts`, and both run the cases in `contracts/rule-cases/chapter-lines.json`. The apps only read these layouts: writing one opens the website.

**Downloading a classic in the apps (S1-E16-32).** `ClassicDownloadRepository` (`shared/data`) asks `classic_download()` and reads the chapters with `get_chapter()`, four at a time. `ClassicBookMaker` (`shared/ui/.../bookfile/`) plans the pages as the website does, writes the EPUB or the PDF (`bookfile/pdf/`) into the app's temporary folder and leaves nothing behind when it stops. `BookWindows` opens or saves the file with the phone's own windows; on Android a `FileProvider` lends that one file. The steps are in `apps/kotlin/README.md`, Downloaded classics. The button and the dialog on the story's page come next.

**The Inbox count in the apps (APPS-HUB-4).** Home's bar draws `InboxButton()` (`shared/ui/.../inbox/`) for a member. `InboxCountLoader` adds `unread_message_count()` and `my_unread_notification_count()`, on every return to Home and once a minute while it is in view; `badgeText()` says 1 to 9, then 9+. A tap opens the website's Inbox until the app has its own.

**Search and the lists in the apps (APPS-HUB-5).** `SearchScreen()` (`shared/ui/.../search/`) is the iPhone's Search tab and, on Android, the screen behind Home's search button (`AppRoute.Search`). Nothing is looked for while someone types: every search in the apps, the forums, spaces and Help center included, starts with the Search button beside the field (`SearchRow`, S1-E5-28) or the keyboard's Search key. `SearchLoader` turns the typed words into a search (a "#" in front means a tag), keeps the last five on the phone (`RecentSearches`, `platform/DeviceNotes`) and asks `browse_stories()`, `search_writers()` and, when nothing is found, `search_suggestion()`. Every list has one Filter window (`stories/StoryFilter.kt`, S1-E16-18b): order, status, mood, rating and length, and in Search the language too, each a `PickRow` that opens a menu; what is on stands above the list as chips with a cross (`RemoveChip`). `FilterChoicesLoader` reads the moods (`MoodsRepository`) and `story_languages_written_in()` once and never waits for them. Browse, Classics and every "View more" list are in `browse/` on the shared `ListPage`: Browse opens with the first of `featured_stories_now()`, then a member's own picks, Popular, Completed and Classics; Classics ends with the last three added. The choice between the parts of a page (Stories and Writers, the Library's three) is `components/TabsRow.kt`. One list is a `StoryListRequest` (`stories/StoryLists.kt`), and `PagedLoader` (`state/`) loads it page by page as the reader scrolls. Browse also shows the Cookbooks and guides shelf once five books are out, with the genres under it (`BrowseRepository.cookbookGenres()` → `cookbook_genre_counts()`); a genre's list is `StoryListKind.Genre`, and on the four cookery and making genres `CookbookChips.kt` asks `browse_stories('cookbooks')` instead. A cookbook's own page keeps its rules in `story/Cookbook.kt` and its rows in `story/CookbookRows.kt` (S1-E16-26).

**Log in and Join free in the apps (APPS-3f).** A visitor's Home and Profile show `JoinOrLogIn()` (`shared/ui/.../signin/JoinOrLogIn.kt`), which opens the routes `join` and `log-in`; `SignInScreen.kt` draws both, and `finish-joining` for a Google or Apple account that still owes a username and a date of birth. `LogInFlow` (password, emailed code, pause, reset link) and `JoinFlow` (the ways to join, then the form and its answers) hold what is on screen and call `SignInRepository` and `SignUpRepository` in `shared/data`; `JoinRulesRepository` reads the current legal versions and the country's age rule. The age checks on the phone only save a trip: the database refuses the same people again. `CheckSavedSession()` on Home asks once per start what the saved account may do. The words only the apps need are in `src/locales/*/appSignIn.json`. The rules are tested in `androidApp/src/test/.../signin`.

**The age check and a parent's yes in the apps (S1-E16-21).** `GhemotocBackend.noticeOnHome()` asks `my_age_check()` and `my_parental_consent()`; when a step is due, Home starts with `HomeNoticeCard` (`shared/ui/.../home/HomeNotice.kt`), and the Write tab says the same through `WritingOffMessage`. The route `age-check` draws `AgeCheckScreen` (`agecheck/`): `AgeCheckFlow` → `AgeCheckRepository.start()` → `POST /api/age-check/start` on the website with `from: "app"` → `AgeCheckPage`, which shows Didit's page: a browser tab on Android, Safari inside the app on iPhone and iPad. The website sends the member back to `tech.ghemotoc.app://age-check`. That address means only "ask the database now": the result always comes from `my_age_check()`, also when the member comes back without it. After a minute without a result the page says that the check is still running. The window in front of a work for adults opens the same route, and Back returns to that work. A document or a check by a person is sent on the website. The route `ask-parent` draws `ParentConsentScreen` (`parentconsent/`) → `ParentConsentRepository.ask()` → `POST /api/parent-consent/request`, which makes the link and emails it. `WebsiteCalls` in `shared/data` is the one place that talks to the website's server.

**Google and Apple in the apps (APPS-SOCIAL-1).** `CompanyButtons` (`shared/ui/.../signin/`) sits on Log in and Join free. A press goes `CompanySignInFlow.open()` → `SignInRepository.companyPage()`, which makes the address of the company's page and keeps a page secret (PKCE, `CompanySignIn.kt` in `shared/data`) → `CompanyPage`, which shows it: a browser tab on Android, Apple's own sign-in sheet (`ASWebAuthenticationSession`) on iPhone and iPad. The company sends the person back to `tech.ghemotoc.app://sign-in`; on Android `CompanyReturnActivity` receives that address and hands it over through `CompanyReturns`. `SignInRepository.withCompanyReturn()` then swaps the code for a session and asks `my_app_access()` like every other sign-in; a new account goes on to `finish-joining`. The buttons follow the same feature flags as the website (`social_login`, `social_login_google`, `social_login_apple`), and an iPhone shows Google only beside Apple (App Store guideline 4.8). The logos are generated from `src/assets/brands/` by `npm run apps:theme`. Once `src/config/appSigning.ts` holds the Apple Team ID or Google Play's fingerprint, that phone uses `/sign-in/app-return` on the website instead (S1-E16-12): the phone opens it only in the app named by the files of `server/app-return/association-files.ts`, and `server/app-return/sign-in-return.ts` is the page for an Android phone that couldn't check it. The age check's `/age-check/app-return` opens the app the same way. Each return address must be on the redirect list in Supabase (Authentication, URL configuration). It is not in `supabase/config.toml`, because that file may not hold the product name.

**Profile and Settings in the apps (APPS-ME-1).** `ProfileRoot()` (`shared/ui/.../profile/`) shows a visitor the ways in and a member their own page: `MyProfileRepository.page()` reads the member's own row by its columns (never the date of birth), their published stories and the number of followers. The gear, which a visitor has too (S1-E16-75), opens `SettingsScreen()` (`shared/ui/.../settings/`), whose pages are the routes `settings/<name>` (`SettingsPage`): Email and sign-in, Change email, Edit profile, Notifications, Privacy, Messages, Blocked accounts, Appearance, Reading, Language, Languages of stories, Download data, Help and support, Legal and Delete account (S1-E16-22). A choice there goes `SettingsPageModel.change()` -> `MemberSettingsRepository` -> `set_…()`: it shows at once, changes are sent in order, and only one that failed goes back. Edit profile (`EditProfileModel`) saves with a button instead, asks first when a headline or bio looks like it holds contact details (`findPersonalDetails()`, a port of the website's check with the shared cases in `contracts/rule-cases/personal-details.json`), and sends the names last because they change once every 30 days. Email, password and data still open on the website. The words only the apps need are in `src/locales/*/appProfile.json`; the rules are tested in `androidApp/src/test/.../settings` and `.../profile`.

**Settings, help and legal in the apps (S1-E16-22).** Every settings page is built from the same parts (template S1-E16-18e): `SettingsGroup`, `SettingRow`, `PickRow`, `ChoiceRows` and `SwitchRow` in `shared/ui/.../components/`. Look and language are kept on the device by `rememberAppChoices()` (`platform/AppChoices`): Android sets them itself, the iPhone's `ContentView.swift` reads the look and Apple's Settings holds the language. `ChangeEmailScreen` → `ChangeEmailModel` → `LoginSettingsRepository`, with a code from each address. What only the website can do (connecting Google or Apple, downloading the data) opens there through `WebsiteWindow`. Help (`shared/ui/.../help/`): `HelpRepository` reads the published help pages and `HelpSearch.kt` finds words in them on the phone; `SupportRepository` reads and answers a member's requests; Ask for help and Report a bug are windows. Legal (`shared/ui/.../legal/`): `LegalRepository` reads the version, date and text in force from the database, and `legalParts()` splits it like the website's `parseLegalDocument.ts`. The Report window (`reporting/ReportFlow.kt`) is one step: a reason, a note, Send; only a copied text asks for its source on a second step.

**Rows of stories in the apps never look empty (S1-E16-29).** `StoryListRepository.shelf()` (`shared/ui/.../stories/StoryLists.kt`) reads a row of Home or Browse: Home's Trending and Completed, and Browse's Popular, Completed and Cookbooks. With fewer than five stories in the reader's languages it asks once more in every language, theirs first (`languages_first`), and "View more" then opens the list in every language (`EVERY_LANGUAGE`). A row that still has one to four doesn't show (`StoryShelfContent.isTooSmall`). Followed writers and "Picked for you" always show. It is the website's rule of S1-E5-24 (`lib/shelfMinimum.ts`).

**The apps in more languages (S1-E18-15).** `scripts/contracts/app-languages.ts` is the one list of the apps' languages, and only languages that are open on the website belong there. `npm run apps:texts` writes a text folder for each (English is the default, `values/`), `AppLanguages.kt` for the shared code and Android's `locales_config.xml`; Apple's two lists (`Info.plist`, `project.pbxproj`) are changed by hand and `app-languages.test.ts` compares them. A phone gets its first language the apps have, else English: `appLanguageFor()` in `shared/core/.../rules/LanguageRules.kt`, the same rule as the website's `firstVisitLanguageOf()`. Android lays that language over the whole window (`appChoicesFor()`), the iPhone does it in `AppLanguage.swift`. The same Kotlin file holds how each language groups digits and writes a decimal. A mood without a name in the language shows its English one.

**Story Atlas and series in the apps (S1-E16-28, phones).** Three doors: "Story Atlas" and "Series" under a story's chapters in Write (`StoryLinks` in `write/StoryChaptersScreen.kt`), and "Story world" under the chapters on a story's page, only while the writer shares something (`StoryWorldRow`). The writer's pages are `shared/ui/.../atlas/`, one route `atlas/<story>/<page>[/<item>]` (`AtlasPage`) and one `AtlasPageModel` for reading and saving; they call `AtlasRepository`, which calls the same functions as the website (`story_cast`, `story_bible`, `story_storyline`, `story_ideas` and so on; `AtlasCalls.kt` reads their "outcome"). "Keep private" is `set_plan_item_privacy()`: the database leaves the item out of `get_public_story_plan()`, the only thing the readers' pages in `storyworld/` read, so nothing private ever reaches a reader's phone. The readers' pages carry a report button on each part (`ATLAS_ITEM`). `series/` makes a series, orders its books and, when a book brings items of its own, asks what to do with each (`SeriesJoin.kt` holds the rules, `apply_series_join()` carries them out, all or none). Relationship sentences come from `AtlasRules.wordingFor()`, a port of the website's. The drawn map, the family tree, the point of view, sharing whole areas and the download stay on the website.

**Closing the account in the apps (APPS-ME-2).** Both stores ask for it inside the app. `DeleteAccountScreen()` (`shared/ui/.../settings/`) says what goes and what stays, then `DeleteAccountModel` takes two steps: log in again (the password, or a code by email) when the last log-in isn't fresh, through `SignInRepository.confirmWithPassword()` and `confirmWithCode()`, which use the account's own email and never sign the member out; then type the username, and `request_account_deletion()` closes the account, which checks the fresh log-in again. `AccountDeletionKeeper` (`shared/data/`, `GhemotocBackend.accountDeletion`) knows for the whole app whether the account is closing, and `AccountClosingGate()` (`shared/ui/.../account/`), called by `TabRoot()`, `SearchRoot()` and `RouteScreen()`, shows `ClosingAccountPage()` in place of every screen except Log in and Join free, until the member keeps the account or logs out. An account that closed because nobody used it for 5 years is kept by opening the app. Tests: `AccountDeletionTest` in `shared/data` and `DeleteAccountModelTest` in `androidApp`.

**The Library in the apps (APPS-LIB-1).** `TabRoot()` draws `LibraryScreen()` (`shared/ui/.../library/LibraryScreen.kt`): bookshelves, the lists that fill by themselves (Reading, Saved, Finished), who and what the member follows, and reading days when the member has them on. The routes `shelf/…`, `edit-shelf/…`, `library-list/…` and `following` open the pages behind it. `LibraryRepository` makes every call and turns the database's hint (`DataResult.Failure.hint`) into a `ShelfRefusal`, so each refusal has its own words. `LibraryPageLoader` follows the sign-in state and refreshes quietly when a page comes back into view; `ShelfModel` takes a story off at once, offers Undo and puts it back when the change didn't save; `NewShelfModel` and `EditShelfModel` hold the two forms. "Who sees it" shows only to members of 18 and over (`age_band()`), and the database refuses anyone else. The words only the apps need are in `src/locales/*/appLibrary.json`. The rules are tested in `androidApp/src/test/.../library`.

**A visitor's age answers in the apps.** `GhemotocBackend.visitor` (`VisitorAnswers` in `shared/data`) keeps what a visitor answered on the adult, mature and historical questions while the app is open, and `SupabaseDatabaseCalls` sends it with each call as the same headers as the website. Nothing is saved or logged, and the database still decides.

**A writer's page in the apps (APPS-HUB-6).** `RouteScreen()` draws `WriterScreen()` (`shared/ui/.../writer/`) for `AppRoute.Writer`, from the writer's name on a story's page and from Search. `WriterLoader` asks `WriterRepository` for `get_writer_profile()`, `writer_follow_state()` and `profile_activity()` together, and saves a follow (`follow_writer()`) or the end of a block (`set_block()`). A profile that is unknown, removed or blocks the reader is the same "not available" page. "See every story" opens the shared list with `StoryListKind.Writer`, drawn as rows; Public bookshelves opens `WriterShelvesScreen()` (`profile_bookshelves()`). Tests: `androidApp/src/test/.../writer/`.

**The apps on tablets and open foldables (APPS-HUB-7; S1-E16-18g; board A01).** `WindowShape.kt` (`shared/ui/.../components/`) decides from the window's size, never the device: `hasSideMenu()` (600 dp wide and 480 dp tall), `canOpenSideMenu()` (from 1000 dp) and `hasHeadBeside()` (a story's words beside its cover). Sizes are the phone's, and every page is one centered column of 720. On Android `PhoneFrame()` draws `SideMenuBar()` in place of `PhoneBottomBar()`: open (240 wide) until the person closes it, then a rail of 80; `SideMenuMemory` keeps that in `DeviceNotes`. `MenuPage` lists what the menu holds: the four tabs, Search, Inbox and Together, each with its own history. `LocalSideMenu` tells a screen what the menu already shows, so Home leaves out those buttons and its Continue card. The reader, a writing guide and the ways in have no menu (`AppRoute.hidesSideMenu`). On the iPad `RootTabView.swift` uses Apple's own menu, which becomes tabs at the top when closed, and tells the shared screens through `tabsMoved()`. A window (`WindowPage()`) stands in the middle of the page, 480 wide; a shelf shows whole covers only (`wholeCoverGap()`). Tests: `WindowShapeTest.kt`, `SideMenuStateTest.kt` and `TabRoutesTest.kt` under `androidApp/src/test/`.

**A list beside its page on tablets (S1-E16-33; boards D01 and D05).** From 1000 dp the Write tab shows the stories beside the editor. `PageWithColumn()` (`shared/ui/.../components/SideColumn.kt`) places a list of a fixed width beside any page, and `SideColumnMemory` keeps on the device whether the person closed it, under a note of its own, so the app's menu is never touched. The open list has the closing button in its head; the closed one leaves its button to the page's `ScreenTopBar` through `LocalBarLead`. In `shared/ui/.../write/`, `WritePanes.kt` puts `StoryColumn.kt` beside the open chapter, and `StoryPages.kt` says which page a story opens. `components/OpenPage.kt` keeps the page that is open beside any list (`BesideList()`): `OpenPageModels` gives each one its own view model, so leaving a chapter saves it as leaving the screen does. Under 1000 dp one page shows at a time. `StoriesWalk.kt` walks through it.

**Chats beside a message on tablets (S1-E16-34; boards E12, E13 and X27).** `RouteScreen` opens `InboxPage()` for a chat or the requests; from 1000 dp it draws `InboxPanes.kt`, with `ChatColumn.kt` (320 dp) beside `ChatScreen()` or `RequestsScreen()`, and the Inbox's own Messages tab does the same. `ColumnShown` in `SideColumn.kt` says when the list can't be closed (nothing is open beside it) and when it isn't there (no chat yet). What is typed and not sent lives in `KeptMessages.kt`, one text for each chat, in the app's memory only: another chat, a turned tablet or Back never loses it, and another account never sees it. `ChatsWalk.kt` walks through it.

**A foldable phone half open like a book (S1-E16-39; boards A01, A11, B22, C01, D01, E12, E22, F03, G04 and X32).** Android's window library tells `BookPosture.kt` (`androidApp/.../frame/`) where the phone folds. `ScreenOrSides()` then draws a list on the left and the page of its open row on the right, through `BookSides()` (`shared/ui/.../components/`). `PagesBeside.kt` (`navigation/`) says which page stands beside which list; every other page opens alone. A row that can be open is wrapped in `RowTo()`, which marks it. Bending takes a page off the back stack and puts it beside its list; opening the phone flat puts it back on top, so Back shows the list. No iPhone folds, so only Android draws it. Tests: `BookPostureTest.kt`, and `BookWalk.kt` bends the whole app.

**The story to continue, in a tablet's menu (APPS-HUB-9; S1-E16-18g).** On a phone Continue is a card on Home and a bar above the tabs of Library, Write and Profile (Robert, 31 Dec 2026; S1-E16-48): `WithContinueBar()` in `TabRoot.kt` draws `ContinueBar()` over the first page of those tabs, `ContinueFacts.kt` writes "Chapter 14 · 2 min left" for it and for the tablet's box, `LocalBarRoom` tells the page's foot and its notice how much room the bar takes, and `ChapterMinutes` asks `get_chapter()` for the reading time. A tablet's open menu has it at its foot: `ContinueBox()` (`shared/ui/.../continuing/`), drawn by `SideMenuBar.kt` on Android and by `ContinueBoxViewController()` in Apple's menu on the iPad. `ContinueReadingKeeper` holds the story: it asks `my_discover_cards()` for a member, nothing for a visitor, and `FollowReading()` makes it ask again after the reader closes. An account that is closing sees none. Tests: `ContinueReadingKeeperTest.kt`, `ContinueBarRulesTest.kt` and the walk `ContinueBarWalk.kt`.

**A line of facts in the apps (S1-E16-49).** `metaLine()` joins facts with dots ("Lia · 6 chapters · Everyone") and `FactsText()` (`shared/ui/.../components/FactsText.kt`) draws them: on one line while they fit, else each on its own line without dots; a screen reader hears the same sentence. Draw every `metaLine()` with it, or with a part that uses it (`ListRow`, `HintLine`, `CenteredHint`, `ActionCard`, `PostRow`). `ScreenPicturesTest` fails when a wrapped line keeps its dots (`pictures/LinesOfFacts.kt`). Test: `FactsTextTest.kt`.

**Pages that end with their reader in the apps (S1-E16-92).** `PagesOwner` (`shared/ui/.../platform/`) follows `SessionRepository.accountHere` and says when the member whose pages are open has left; a lost connection doesn't count, and a visitor who logs in keeps the page. Android's `PhoneFrame` then closes every page (`closeEveryPage()`), and the iPhone and iPad do the same through `PagesOwnerBridge.kt`, `RouteStack.swift` and `RootTabView.swift`. After a block, `BlockRepository.changes` makes every open `PageLoader` and `PagedLoader` ask the database again, so the rules there decide what still shows. `FullWindow()` is the window over the whole screen that makes room for Android's keyboard. Tests: `PagesOwnerTest`, `BlockReloadTest`, `LogOutWalk.kt` and `KeyboardWalk.kt`.

**Pictures of every app screen (APPS-SHOTS-1).** `ScreenPicturesTest` (`androidApp/src/test/.../pictures/`) opens every screen with Robolectric and saves a picture of it in `androidApp/build/screen-pictures/`: phone, small phone, tablet, night, Romanian and very large text. `ScreenCamera.kt` hosts the real `PhoneFrame()`, and `SampleDatabase.kt` answers its questions from `androidApp/src/test/pictures/answers/`, recorded from a local database. A crash or a question without a recorded answer fails the test; how the page looks is for a person to judge. `androidApp/src/test/pictures/README.md` says how to record again. On a pull request the pictures are the `app-screen-pictures` download.

**Waiting for the email in the apps (S1-E16-66).** When joining sends a link, `WaitingLinkKeeper` (`shared/data`) keeps the address and the day of the first link on the phone, in a store that no backup copies (`neverBackedUpStore()`: a marked folder on iPhone and iPad, the app's preferences on Android). Write then shows `write/ConfirmEmailMessage.kt` in place of "Join free", with the address partly hidden. The keeper forgets it at the first log-in with any account, at "Use another email" and 30 days after the first link.

**Writing in the apps (S1-E16-13).** `shared/ui/.../write/`, with the words in `src/locales/*/appWrite.json`:

- Where it starts: the Write tab, `WriteRoot()` → `WriteViewModel` → `WritingRepository.stories()` (the member's own rows of `stories` with their `chapters`; row-level security gives nobody else's) and `WriteAccessRepository.reason()` (why writing is off: it only explains, every save asks `is_active_member()` again). "Continue" opens the draft saved last; a story opens `StoryChaptersScreen`, where the plus calls `create_chapter()` and a long book shows its newest six chapters, with a row to the earlier ones. A new story, covers, pictures and settings open the website (`WriterPages`).
- One key press: `EditorPaper` → `ChapterEditorState.type()` → `afterTyping()` (`TypingRules.kt`: what Enter, Backspace and pasting do to paragraphs) → `EditorText` (a look for each character) → `WrittenMarkdown.kt` writes the same Markdown as the website's `chapterMarkdown.ts`. Both sides run the cases in `contracts/rule-cases/chapter-writing.json`. Lists, pictures and cards are kept word for word and change on the website; recipes and how-to guides open there.
- Saving: `ChapterSaver` (`shared/data`) waits half a second after the typing, keeps the text on the phone (`KeptDrafts`, for this account only) and sends `save_chapter_draft()` with the version it was written on. "conflict" stops the saving until the writer picks a text in `CompareVersions`, a `FullWindowPage` with one text at a time (S1-E16-18d); `keep_unpicked_chapter_version()` puts the other one in History before the pick goes on, and if that fails both texts stay (S1-E3-16). Without a connection the text stays on the phone; `WritingDesk` sends it later, also after the editor is closed.
- Publishing (S1-E16-14): the button in the editor's bar says Publish, Schedule or Update → `PublishWindow` (one window with different contents for a draft, a scheduled and a published chapter) → `ChapterEditorViewModel.publish()`. What the writer picks stays in `PublishChoices` while the phone turns; the day and the time come from each phone's own pickers (`DayPicker` and `ClockPicker`: Material's dialogs on Android, Apple's `UIDatePicker` under the row on iPhone). Under it, `WritingDesk.publisher()` makes a `ChapterPublisher` (`shared/data`). `load()` reads where the chapter stands, who hears and the last-chapter mark. `run(step)` first waits until the newest words are in the account (`ChapterSaver.saveAndWait()`), then `PublishingRepository` calls the website's own functions (`publish_chapter()`, `schedule_chapter()` and the others), which hold the rules. When an answer is lost, it reads the chapter again before it says that the step failed. `ScheduleTime.kt` reads a picked day and time on the phone's clock, like `src/lib/local-time.ts`. Recipes and how-to guides go out from the website, which checks their fields.
- The menu of a chapter (S1-E16-14): `ChapterMenu` at the end of a row in `StoryChaptersScreen` → `WriteViewModel.change()` → `ChapterListRepository` (`shared/data`) → `move_chapter()`, `unpublish_chapter()` or `delete_chapter()`. Deleting asks first, and so does moving a published chapter. Restoring a deleted chapter happens on the website.
- Tests: `WritingRepositoryTest`, `ChapterSaverTest`, `ChapterPublisherTest`, `ChapterListRepositoryTest` and `ScheduleTimeTest` (`shared/data`), `ChapterParagraphsTest`, `ChapterEditorStateTest` and `WordCountTest` (`androidApp`), and `EditorWalk.kt`, which types, compares two versions and loses the connection in the real screen; `PublishingWalk.kt` publishes, schedules and takes a chapter back.

The apps' texts come from `scripts/contracts/app-texts.ts` (APPS-2b): it turns the member locale files into Compose resources (`shared/ui/src/commonMain/composeResources/`, Romanian as the default) and the iPhone tab bar's string catalog, leaves staff and website-only files out, and `npm run apps:texts:check` fails CI when they drift. `scripts/contracts/app-theme.ts` and `app-icons.ts` (APPS-2c) do the same for the colours, radii, brand values and line icons (`GhemotocColors`, `GhemotocRadii`, `GhemotocIcons`, `GhemotocBrand`, the iPhone tab icons), `app-forum-looks.ts` (S1-E16-74) writes `ForumLooks.kt`, the 62 icons of forums and spaces and a space's banner colours, which `ui/forums/ForumTiles.kt` draws in front of each row, and `app-launcher.ts` turns the emblem into the Android launcher icon layers and launch colours; `scripts/contracts/app-database.ts` (APPS-2a) turns `src/lib/database.types.ts` into Kotlin rows, enums and one `<Function>Rpc` object per database function, for the names in `contracts/app-database-allowlist.json` only (no admin or staff name; staff columns left out); `scripts/contracts/app-api.ts` (APPS-2d) turns the zod schemas `contracts/app-api-allowlist.json` names into JSON Schema (`contracts/api-schemas/`) and Kotlin classes (`tech.ghemotoc.core.api`), so an app sends the same `/api` bodies the website does; the same generator reads `src/schemas/readingAnswers.ts` (APPS-3b), the one written shape of what `get_story_page()` and `get_chapter()` answer, which the website's `api/storyPage.ts` and `api/chapter.ts` import as types only and `e2e/story-languages.spec.ts` checks against the real database; the rules both sides apply (age rules, dates of birth, chapter blocks, cover titles) are ported to Kotlin in `tech.ghemotoc.core.rules` and checked against the shared cases in `contracts/rule-cases/` by `scripts/contracts/rule-cases.test.ts` (`src/features/reading/lib/readingLookCases.test.ts` for how a chapter's text looks) and `RuleCasesTest.kt` (`scripts/contracts/app-rule-cases.ts` copies the cases into the app tests); `app-type.ts` (APPS-2g) turns the website's `type-*` styles into `GhemotocTypeScale` and writes the app name under the icon from `brand.ts`; `GhemotocTheme.kt` maps the colours and `GhemotocTypography.kt` the type to Material 3 roles, in the fonts `GhemotocFonts.kt` bundles (APPS-2h), and `npm run apps:theme:check` guards them; `app-sizes.ts` (S1-E16-16) turns `contracts/app-sizes.json`, the one list of the apps' text sizes, gaps, heights and corners, into `GhemotocSizes.kt`, where a screen reads them by name (`GhemotocText.titleRow`, `GhemotocSpace.section`, `GhemotocSize.button`), `SizeChoice.kt` picks the value for the window's width or the system where they differ, and `app-size-guard.ts` (`npm run apps:size-guard`) fails when a screen types a size of its own. Last, `scripts/contracts/app-staff-guard.ts` (APPS-2e, `npm run apps:staff-guard`) reads every code and text file under `apps/` and fails on any staff or admin name, so nothing staff reaches an app. The lists in the apps are built from a few shared parts (S1-E16-17a): `SectionTitle`, `ListRow` with `StoryRow`, `PersonRow` and `SettingRow` on top, `CoverCells` and `ShelfSection`; the buttons, fields and chips are `MainButton`, `QuietButton`, `ButtonGroup`, `LinkButton`, `IconButton`, `TextField`, `PickField` and `ChipRow` (S1-E16-17b); the window from the bottom, the box, the empty page and the notice are `WindowPage`, `ContentCard`, `StartMessage` with `StartPage`, and `Notice` (S1-E16-17c); a window with steps or a long text is `FullWindowPage`, with `TabsRow` for two or three views (S1-E16-18d), and the size guard refuses Material's own in a screen; `apps/kotlin/README.md` says when to use which.

## The database baseline (S1-E1-02)

Five tables exist, each with row-level security and only read policies; every write will go through a function a later story adds:

| Table | Holds | Who can read it |
| --- | --- | --- |
| `profiles` | one row per account: the user ID, the date of birth (`birth_date`, DOB-1) with the year and month kept in step, the age check result, and the interface language (`locale`, S1-E1-04; changed only through `set_my_locale()`) | the account's owner only |
| `staff_roles` | which staff role each team member holds | the person themselves; owner and admin see all |
| `feature_flags`, `settings` | switches and values (`adults_only` on; `invite_only` and `waitlist` off since OPEN-SIGNUP, Robert, 2 Dec 2026, so anyone may sign up without a code) | anyone, for rows marked public; owner and admin see all |
| `audit_log` | every staff action, written only by the database's own functions through `log_staff_action()`; nobody can change or delete a row | owner and admin |
| `country_age_rules` | the ages that apply in each country, and in each region with its own law (MARKETS-1): age to join, age below which a parent must agree, age below which sign-up is blocked, source, date checked, confidence, status, notes; changed only by `admin_save_age_rule()` | everyone reads; owner and admin change |
| `call_log` | every call the app made to the back end (LOGS-1): kind, name, outcome, status, error code, duration, route pattern, app version and the user ID (empty for visitors); written only by `log_calls()`, kept 30 days | owner and admin |
| `account_staff_notes` | notes staff leave on an account for each other (LOGS-1a); added only by `admin_add_account_note()`, never changed or deleted, kept 3 years like the audit log | staff with the Users area (owner, admin, moderator, support) |
| `legal_documents`, `legal_document_versions` (S1-E14-01) | the Legal centre's documents and every live version, per language; written only by migrations | anyone, for live versions; owner and admin also see versions not live yet |
| `consents` (S1-E14-01) | which version of the terms and privacy notice each person accepted, and when | the person themselves; written only by the sign-up trigger (S1-E2-01) and `accept_current_legal_versions()` |

**Table grants come before policies (S1-E1-02 fix, 17 Oct 2026).** Postgres checks two things: whether the role may use the table at all (a `grant`), then which rows the policy lets through. The hosted Supabase projects grant nothing to the Data API roles (`anon`, `authenticated`) on a new table, and `supabase/config.toml` sets `auto_expose_new_tables = false` so local works the same way. So every migration that adds a table grants exactly what its policies need: one `grant <command> on public.<table> to <role>` per role and command a policy names, and never `truncate`, `references`, `trigger` or `maintain`. `supabase/migrations/…_fix_table_grants.sql` holds the grants for the tables above, and `supabase/tests/database/003-table-grants-match-policies.test.sql` fails when a policy has no matching grant, when a grant has no policy, or when a new table starts with any privileges. Without the grant, the API answers 401 "permission denied for table", which is what broke the Legal centre on staging.

**Named columns (S1-E10-31).** A table grant opens every column of the rows a policy lets through. When a member may read their own row but some of its columns are for staff, the migration grants the columns by name: `grant select (id, status, …) on public.<table> to authenticated`. `appeals`, `story_restrictions` and `picture_checks` work this way, and so do the tables listed in test 660 (S1-E10-32). A column added later is closed until a migration opens it, `select('*')` is refused, and pages that need more read through a function that checks the caller. Test 659 fails when a staff column of the first three is open. Test 660 fails when any table opens a column named `…_by_user_id` to members or visitors: grant the other columns by name, or add the column to its list of exceptions with the reason.

The **account gate** is a handful of SQL functions in `supabase/migrations/…_account_gate.sql`. Every write policy in later stories calls `is_active_member()`, and every under-18 protection reads `age_band()`. Staff checks use `is_staff(role)` and `is_staff_session()`. `supabase/README.md` explains them and what each later story fills in.

**Following one check end to end (example for a later story):** a writer presses Publish → the hook calls `supabase.rpc('publish_chapter', …)` → Postgres runs the function as that user → the chapters policy asks `is_active_member()` → that calls `account_state(auth.uid())`, which reads `profiles`, `auth.users` and `feature_flags` → false for, say, kid_14_waiting, so the database refuses and the screen shows the plain-language message.

## One round trip: saving the language (S1-E1-04)

The first feature that reaches the database, and the shape every later one copies:

```
LanguageSelect (footer)                 src/features/language/components/LanguageSelect.tsx
  or LanguageSettingsSection (Settings) src/features/language/components/LanguageSettingsSection.tsx
  │  the person picks English
  ▼
useInterfaceLanguage                    src/features/language/hooks/useInterfaceLanguage.ts
  │  switches i18next (the whole screen changes), keeps 'en' in this browser
  │  (src/lib/language-preference.ts), then, if someone is signed in:
  ▼
saveAccountLanguage                     src/features/language/api/profileLocale.ts
  │  supabase.rpc('set_my_locale', { new_locale: 'en' }) with the person's sign-in token
  ▼
set_my_locale()                         supabase/migrations/20261017160001_s1_e1_04_profile_locale.sql
  │  refuses signed-out callers and any code but ro or en; updates only auth.uid()'s row
  ▼
profiles.locale = 'en'
  ▲
  └─ on another device: AppLayout → useAccountLanguage reads profiles.locale (policy
     profiles_select_own: own row only) after Supabase reports the session, and switches the screen
```

Which language shows: the one the address names (`/sv`; `src/lib/visit-language.ts`, for that visit only, S1-E18-25), else the account's (when signed in), else this browser's last choice, else the browser's own language, else English (LANG-3; `startingLanguageOf` in `src/lib/language-preference.ts`). A first visit starts in that language, with no English before it (S1-E18-27): the server reads the first answers in the browser's language (`likelyLanguageOf()` in `server/start-data.ts`), `/start-files.js` asks for its texts, and `src/main.tsx` moves the address ("/" to "/de", `src/lib/starting-address.ts`) before the router reads it. The three share one rule, `src/lib/browser-language.ts`; the page the server sends to a search engine stays English at the plain address. Tests: `e2e/first-visit-language.spec.ts`, `supabase/tests/database/014-profile-locale.test.sql`, `src/features/language/components/LanguageSelect.test.tsx` and `e2e/language.spec.ts` (two browsers, one persona).

## The Legal centre and "accept before posting again" (S1-E14-01)

How a legal text gets from a file to the screen:

```
content/legal/01-terms-of-use.md (English) and content/legal/ro/01-terms-of-use.md (Romanian draft)
  │  scripts/build-legal-migration.ts: leaves out the lawyer's notes and the "hidden" lines about
  │  switched-off features, marks the lines in content/legal/after-the-invited-test.json, swaps
  │  brand values (product, operator, address, site, emails) for {{tokens}}
  ▼
supabase/migrations/…_s1_e14_01_legal_versions_v0_1.sql   one row per document and language
  ▼
public.legal_document_versions   policy legal_document_versions_select_published: anyone reads live versions
  ▼
useLegalVersions → api/legalDocuments.ts             src/features/legal/
  ▼
LegalCentrePage → chooseLegalVersion (reader's language, else English) → LegalDocumentView
  → fillBrandTokens (src/config/brand.ts) → parseLegalDocument → LegalSectionCard → LegalMarkdown
```

When an important (material) version goes live, `account_state()` answers `legal_acceptance_required` for everyone who hasn't accepted it, so `is_active_member()` is false and every write policy refuses. `LegalUpdateNotice` (at the top of every page, from AppLayout) asks `my_legal_documents_to_accept()`, links to the new text and calls `accept_current_legal_versions()`. Tests: `supabase/tests/database/015` to `017` and `448`, `e2e/legal.spec.ts`. The seed personas accept the newest live version of each document, so a new important version doesn't sign them out of writing (LEGAL-1).

Text and data mining (LEGAL-1, Terms section on AI training): every answer carries `tdm-reservation: 1` (`server/security-headers.ts`), `robots.txt` opens with the same reservation in words (`server/sitemap.ts`), and `public/.well-known/tdmrep.json` says it in the TDMRep format (EU directive 2019/790, art. 4(3)).

Since NEWLOOK-12b (board J08) the Legal centre is a settings page (`SettingsColumns`): the side column holds "Legal", its meta line and `LegalDocumentNav`, the documents as a settings menu; `LegalDocumentView` fills the main column with the document's name as the page's one main heading (and in the browser tab, the same words `server/legal-head.ts` writes; S1-E14-19), the one-line lead, the status note, the summary as a box, each `LegalSectionCard` as a box ("N. Title", the short version first on the white inner box, then a small quiet "Full text" button, a `<details>` that opens on its own when the address names the section, `#section-N`), and last `LegalQuestions` ("Questions or a report?": Contact us, the report form and the removal-order route) as one more box. No draft label, lawyer note or version history shows (Robert, 9 Dec 2026, LEGAL-3a). When a Romanian browser is sent from `/legal/privacy` to `/ro/legal/privacy`, `src/app/shell/useServerPageAddress.ts` moves the canonical link to the Romanian address; it does so for every page the server lists in several languages (S1-E14-19).

The same bundle draws the short pages (boards J18, J19, J28, J29: account closing, delete account, unsubscribe and "We can't find that page") as one centred box, `src/components/ui/NoticeCard.tsx`; a full-page message with a round icon, a big title, a lead line and centred buttons (board B11, "not available here") is `src/components/ui/MessagePage.tsx` (NEWLOOK-5b); the contact form (J10) picks its topic with the shared `Select` (`isLabelAbove`), and the report form (J11, `src/features/notices/`) picks the kind of content with a `Select` too (`isInvalid` marks it after a send without one). Since NEWLOOK-12b "Not found" (J29) and Unsubscribe (J28, "Fewer emails.", a wide Stop these emails, then `JoinState` "Done") use the joining band too (`JoinBand`: "Lost the thread.", then a card with a search field, Go to Read and Go to Home), and the report form sits on the joining band (`JoinBand`) with the emergency number and the children's helpline as two notes under its title (`src/features/safety/components/SafetyContactNotes.tsx`, falling back to `SafetyContactsBlock isCompact`) and no side column.

The contact and company details page (S1-E14-02) is a fourth legal document, `contact`, made the same way from `content/legal/04-contact-and-company-details.md` and its Romanian draft. Its addresses come from `src/config/brand.ts` (`{{authoritiesEmail}}`, `{{privacyEmail}}`) and show as email links; Settings links to it, and the footer's "Legal" opens the Legal centre, one tap away.

## Signing up (S1-E2-01)

```
/join/<code> (an invite link) or /sign-up        src/features/auth/components/SignUpPage.tsx
  │  useInviteCheck → check_invite(code) for a code in the address (no account touched); the gate
  │  shows only while invite_only is on (off since OPEN-SIGNUP)
  │  useLegalVersions: the current terms and privacy notice, so the form knows which it shows
  ▼
SignUpForm → useSignUpForm                        src/features/auth/hooks/useSignUpForm.ts
  │  0. src/lib/birthDate.ts: the exact age from Day, Month and Year (DOB-1); under 13 (or under
  │     18 in March) refused on the spot, answers cleared, nothing sent (the database repeats it)
  │  1. src/schemas/signUp.ts (zod): email, username, 10+ characters, both passwords the same,
  │     date of birth (a real day before today, DOB-1), terms box. HandleField checks the username as it is typed (check_handle(), open to
  │     visitors since 25 Oct 2026, S1-E2-04) and again just before sending
  │  2. lib/passwordLeak.ts → POST /api/password-check (5 characters of a hash, ADR 0003)
  │  3. api/signUp.ts → supabase.auth.signUp (or signInWithOtp for "Email me a log-in link")
  ▼
auth.users insert → trigger handle_new_auth_user()   …_s1_e2_01_sign_up_trigger.sql (ADR 0002)
  │  sign_up_handle() checks the username again (taken, look-alike, reserved: whole sign-up refused)
  │  profiles row (id = user ID, handle) → use_platform_invite() → consents for terms and privacy
  │  any refusal: the whole insert is undone, nothing kept
  ▼
Supabase emails supabase/templates/confirmation.html (Mailpit locally)
  ▼
/auth/confirm?token_hash=…  → ConfirmEmailPage → verifyOtp → signed in; account_state() is active
  ▼  "Continue"
/ (home). /setup stays for an account made before 25 Oct 2026 without a username (next section)
```

Since NEWLOOK-11 (board H01) the page is a `JoinBand`: the left column holds the "Say hi. Stay up. Read on." title, a lead line and two short `JoinNotes`, and the card on the right holds the "Join free" heading and the form. The old benefits list, steps and "what you might see next" rows are gone (NEWLOOK-11).

## The country from the connection (S1-E2-10)

```
SignUpPage → useSignUpMarket                         src/features/auth/
  │  GET /api/signup-context  (functions/api/signup-context.ts on Cloudflare;
  │                            server/pages-functions-plugin.ts locally, country from
  │                            LOCAL_FAKE_COUNTRY or a test's X-Fake-Country header)
  │     server/signup-context.ts: request.cf.country → { country, token } and, for Canada and
  │     the US only, request.cf.regionCode → { region, regionToken } (REGION-1) (HMAC-SHA256,
  │     SIGNUP_CONTEXT_SECRET, 10 minutes); the IP address is never read or kept
  │  every country may sign up (MARKETS-3, 30 Nov 2026); only its age rule can refuse
  ▼
signUp() sends signup_context = token and signup_region = regionToken, and no typed country
  │  (AUD-2; Robert, 12 Dec 2026)
  ▼
handle_new_auth_user() → verified_signup_country(token) with Vault's signup_context_secret
  → sign_up_market_outcome() (always ok in the invited test, Q6) → profiles.country_code
  → sign_up_region(country, regionToken) → profiles.legal_region_code (REGION-1)
```

Nobody is asked for the country and no member page shows it (AUD-2; Robert, 12 Dec 2026, 05:21 UTC; Terms of use 1.1): it comes from the connection at sign-up, and staff correct it on request (`admin_set_member_detail()`, ADMIN-EDIT). Hiding where you are with a VPN is the member's own risk under the Terms.

The province or state (REGION-1, 22 Dec 2026) is read only for Canada and the US and never logged.
The apps ask the same address (`ConnectionSource.kt`) and send the same signed answers. `legal_region_code` keeps one of three things: a region with a rule of its own ("QC"), "ZZ" when the region couldn't be read (that country's strictest ages apply, from its "ZZ" row in `country_age_rules`), or '' when it was read and has no rule of its own. A region token that is missing, forged, older than 10 minutes or for another country counts as "couldn't read it". The token leaves the login's sign-up data at once. Staff correct it with the country in Member details (`MemberCountryField`; the value is "CA-QC", "CA-ZZ" or "CA"). Locally, set a region with a test's `X-Fake-Region` header. Tests: pgTAP `565`, `server/signup-context.test.ts`, `MemberCountryField.test.tsx`.

## The age rules by country (MARKETS-1)

The ages that apply follow the law where a member lives (Robert, 6 Nov 2026; replaces Q20, "never asked"):

```
country_age_rules (public read; 60 seeded rows; country "ZZ" = any other
  │                 country, region "ZZ" = province or state not known, REGION-1)
  │  age_rule_for(country, region)   a region with its own law (Quebec) wins over its country
  │  age_rule_outcome(year, month, country, region) → ok | consent_needed | under_minimum | blocked
  ▼
sign-up        no country field (AUD-2): the connection's country and region, from signed tokens
               → create_profile_from_sign_up(): profiles.country_code, legal_region_code; too young there → no
                 account (S1-E2-22). The form mirrors the rule with the same country to refuse early
the gate       account_state() step 6 → needs_country_consent(): below the place's consent age,
               a parent's yes (S1-E2-03), after any consent_grace_until
not asked      members are never asked where they live and can't change it themselves:
               set_my_country() is closed to them (AUD-2); staff correct it on request
staff          Staff › Settings › Age rules by country (AgeRulesSection, AgeRuleEditor)
               → admin_save_age_rule(rule, reason): audited with before and after values;
               start_consent_grace_for_rule() gives members newly asked for consent 14 days
legal pages    CountryLegalSections under the privacy notice and the terms: "Your country"
               (the CMS help page "legal-your-country" for that market and language, else the
               rule in words) and "Ages by country" (AgesByCountryTable)
```

The browser mirrors the rules in `src/lib/age-rules.ts` so the form refuses and asks for the month straight away; the database is the authority. The country list for the pickers is `src/lib/country-codes.ts`. Migrations `…_markets1_01_country_age_rules.sql`, `…_markets1_02_country_age_rules_seed.sql` (from `05_product-and-build/builder/2026-11-06_markets-1-age-rules_seed.csv`) and `…_markets1_03_country_at_sign_up_and_gate.sql`. Tests: `supabase/tests/database/308-country-age-rules.test.sql`, `src/lib/age-rules.test.ts`, `src/features/auth/components/SignUpPage.test.tsx`, `e2e/country-ages.spec.ts`.

## Checking one's age with Yoti (S1-E2-08a, added 5 Nov 2026; ADR 0010)

Our server talks to Yoti; the browser only follows links, and the database keeps only the result:

```
/age-check (AgeCheckPage, useMyAgeCheck → my_age_check(): the line to check, 13 or 18)
  → "Continue with Didit" (StartAgeCheckButton) → POST /api/age-check/start
      (server/age-check.ts; functions/api/age-check/[[path]].ts) with the person's sign-in
  → a Yoti session (server/age-check/yoti.ts) → begin_age_check(), signed → age_check_sessions
  → Yoti's hosted page: a selfie or an ID document
Yoti → POST /api/age-check/webhook → Yoti's signature checked → the result fetched from Yoti
  → record_age_check_result(), signed → profiles.age_check_result, age_checked_at, age_check_method
Yoti → /age-check/app-return for a check started in an app ({"from":"app"} in the start's body, S1-E16-21):
  a phone that checks our addresses opens the app at once (S1-E16-12); otherwise
  server/age-check/app-return.ts opens tech.ghemotoc.app://age-check, and the app asks my_age_check() itself
Yoti → /age-check/return (AgeCheckReturnPage) → my_age_check() every 2 s → the message (lib/returnOutcome.ts)
```

`AgeCheckNotice` in `AppLayout` links an account that waits for a check to `/age-check` (hidden while `adults_only` is on). While `YOTI` is "stub" (local development and tests), `server/age-check/stub.ts` plays Yoti with its own page; with no service named, starting a check answers "unavailable" (SETTINGS-1). Tests: `199` in `supabase/tests/database/`, `server/age-check.test.ts`, `src/features/age-check/lib/returnOutcome.test.ts`, `e2e/age-check.spec.ts`.

With `AGE_CHECK_SERVICE=didit` (DIDIT-1), Didit takes Yoti's place: `server/age-check/didit.ts` starts the 13+ or 16+ face-only workflow (my_age_check()'s `face_minimum_age`), checks Didit's HMAC signature and fetches the decision; the estimate goes once, signed, to `record_face_age_check()`, which judges it against the date of birth (`face_age_check_result()`) and stores only the result; the server then deletes the session at Didit (`forgetSession`, Privacy notice 1.3). A mismatch keeps the account read-only and opens a manual check plus a support ticket (`open_age_proof_ticket()`). Tests: `501` in `supabase/tests/database/`, `server/age-check/didit.test.ts`.

When a check fails (S1-E2-08b), `ManualCheckPanel` offers "Ask for a manual check":

```
ManualCheckPanel → requestManualAgeCheck() → request_manual_age_check() → manual_age_checks
Staff › Users › Manual age checks (src/features/staff/components/age-checks/ManualAgeChecksPage)
  → useManualAgeChecks → admin_manual_age_checks() (year of birth and attempts, each read logged)
  → "Decide" (ManualDecisionForm) → admin_decide_manual_age_check() → profiles + audit_log + notify()
```

Three nightly jobs belong here too: `invite_new_adults_to_age_check()` (someone now 18 who holds only "13 or over"), `erase_unchecked_accounts()` (the 14-day clean-up, counted by `age_check_deadline()` from sign-up, a new country or the day we asked for proof; never once proof was sent, S1-E2-29, test `610`) and `purge_old_age_check_attempts()`. Two emails come before that deletion (S1-E2-31): `age_check_email_due()` says who gets one (`new_country` when a country change brings the check, `seven_days_left` for someone with a story, a comment or a forum post), `run_age_check_email_worker()` wakes `/api/age-check-emails` every hour (`server/age-check-emails.ts`, texts in `email.json` "ageCheckEmail"), and `age_check_last_day()` is the date they name; `age_check_erasure_due_at()` keeps an account with writing until 7 whole days after its warning left, and outside the `age_check_countries` nothing is deleted; test `629`. Tests: `200` in `supabase/tests/database/`, `e2e/manual-age-check.spec.ts`.

Proof of age (DIDIT-1b, ADR 0010) follows a Didit mismatch:

```
ProofNeededPanel "Send proof" → /age-check/proof (AgeProofPage, "Whose ID")
  own:      OwnProofForm → api/ageProof.ts sendOwnAgeProof() → Storage age-proofs (random name)
            → submit_age_proof() → age_proof_files + manual_age_checks.proof_* → /age-check/proof/sent
  guardian: GuardianLinkForm → POST /api/age-proof/guardian-link (server/age-proof.ts)
            → begin_guardian_age_proof(), signed → age_proof_guardian_links → email (send-email)
            → /age-check/guardian#<token> (GuardianProofPage) → guardian_age_proof_request()
            → age-proofs Edge Function → issue_guardian_age_proof_names() → two signed uploads
            → submit_guardian_age_proof() (or decline_guardian_age_proof(), "Not for me")
Staff › Manual age checks → ManualCheckProofPanel → admin_manual_age_check() → admin_open_age_proof()
  → a 60-second signed address; "Save the decision" → api/ageProofs.ts deleteManualCheckProof()
  → admin_decide_manual_age_check() (refuses while a file remains) → answer_age_check_ticket()
```

The nightly `purge_old_age_proofs()` and the Storage sweep make sure no file stays past 30 days. Tests: `502` in `supabase/tests/database/`, `server/age-proof.test.ts`, `supabase/functions/age-proofs/uploads.test.ts`.

## Parental consent (S1-E2-03, ADR 0011)

An under-16 whose age check passed asks a parent or guardian:

```
/parent-consent (ParentConsentPage, useMyParentConsent → my_parental_consent())
  → AskParentForm → POST /api/parent-consent/request (server/parent-consent.ts) with the writer's sign-in
  → a random token; begin_parental_consent(hash), signed → parental_consents → the email (Mailpit locally)
the parent's email → /parent-consent/answer#<token> (ParentAnswerPage, signed out)
  → useConsentRequest → parental_consent_request(token) → ParentAnswerDetails + ParentAnswerForm
  → POST /api/parent-consent/answer, signed → answer_parental_consent() → active, erased or read-only
```

`ParentConsentNotice` in `AppLayout` links an account that waits for a parent to `/parent-consent`. Staff withdraw from the account page ("Withdraw parental consent", `admin_withdraw_parental_consent()`). Tests: `201` in `supabase/tests/database/`, `server/parent-consent.test.ts`, `e2e/parent-consent.spec.ts`.

## Who may message whom (S1-E9-03)

```
/u/:handle (WriterProfilePage → useWriterProfile → get_writer_profile())   src/features/people/
  → can_message(visitor, writer): blocks, age rules, the writer's messages_from
  → ProfileBandActions: "<name> isn't taking messages right now" when it says no, whatever the reason
```

`can_message()` is the one rule the private messages functions (S1-E9-01 onwards) ask first. Tests: `205` in `supabase/tests/database/`, `e2e/messaging-rules.spec.ts`.

## Private messages (S1-E9-01)

Sending a message, from the profile to the other person's top bar:

```
/u/:handle → ProfileBandActions "Message" (only when can_message is true) → /inbox?show=messages&chat=:handle
InboxPage → the list (useInbox → my_conversations() and my_notifications())    src/features/inbox/
          → InboxChatPanel (useConversation → conversation_with())
            → ChatParts: MessagesRegion + ChatBottom                         src/features/messages/
  MessageComposer → send_message(handle, words)
    → conversation_can_send(): can_message() for a new chat, may_keep_writing() for one going on
    → take_rate_limit('message'); a new chat: start_conversation() → accepted, or a request
    → messages, conversations.last_message_at
the other person: InboxHeaderLink (useUnreadMessageCount → unread_message_count(), every minute)
  → /inbox?show=requests: the row's Accept or Decline → answer_message_request(accept or delete)
  → opening the chat → mark_conversation_read()
```

Since NEWLOOK-9a the old `/messages` and `/messages/:handle` addresses forward into the Inbox (`ForwardToInbox`), and `/notifications` too. The open chat asks again every 5 seconds and the list every 15, instead of Realtime (the bell's choice, READ-3). Each message from the other person has `<ReportButton itemType="message">`, behind its "…" button (board E13). Tests: `206` in `supabase/tests/database/`, `e2e/messages.spec.ts`.

Boards E12 and E13 (BOOKS-4) added three reads, all in `…_books_e12_e13_chat_partner_and_new_chat.sql` (tests `412`), none of them changing who may write to whom:

```
InboxNewChatDialog (board E14) → InboxNewChatPeople → useNewChatPeople → new_chat_people()
  → the people the caller follows, live and not staff, kept only when conversation_can_send() says yes
  → useStartChat → send_message() → /inbox?show=messages&chat=:handle
InboxChatPanel's header → usePartnerLine(chat.latestStory)
  → conversation_with().latest_story ← chat_partner_story(): their newest story the reader may open
ChatBottom → chat.adultsSwitchStops
  → conversation_with().adults_switch_stops ← my_adults_switch_stops_chat(): a 16 or 17-year-old's own switch
```

## Block and report inside messages (S1-E9-02)

From a chat to the moderator's case page, and blocking:

```
InboxChatPanel's header                                                    src/features/inbox/
  Block → ChatBlockDialog → useBlock → set_block() (ends the follows both ways) → back to the Inbox
    send_message() and conversation_with() then refuse the pair both ways (S1-E9-01)
  Report → <ReportButton itemType="profile">; each message from the other person → itemType="message"
    ReportDialog says the message and up to 20 before it go with it → report_item('message', id)
/staff/moderation/cases/:caseId → CasePage → CaseMessagePanel                src/features/moderation/
  useCaseMessage → admin_case_message() → message_with_context() (the message + up to 20 before it)
    → audit_log 'sensitive_read.case_message'
```

The context is read from the chat when staff open the case; the safeguarding evidence pack gets the same messages through `case_item_content()`. Tests: `207` in `supabase/tests/database/`, `e2e/messages-block-and-report.spec.ts`.

## Settings groups (PROFILE-1)

```
/settings#<group> → SettingsPage → useSettingsGroup (the hash) → settingsGroupOfHash()   src/features/account/
  SettingsNav (links to #profile, #account, #privacy …, then Reports sent and Certificates)
  SettingsGroupPanel → only the open group's panels (each a feature's own section)
/settings#teacher-badge (an older panel address) → the group that holds it, then scrolls to it
```

Settings shows one group at a time (Profile, Email and sign-in, Privacy, Notifications, Messages, Download my data, Help and support, Delete account). Which panel sits in which group is in `SettingsGroupPanel.tsx`; the older panel addresses each group holds are in `lib/settingsGroups.ts`, so a link in an email keeps working. To add a panel, put it in a group there, and if other screens link to it, add its anchor to that group. In the liquid glass look (G11b) an on and off setting is a `SettingSwitchRow` (`src/features/settings/components/`: name, explanation and the shared `SwitchButton`), and each choice of a settings radio group is a glass row with `choiceRowClassName` (`src/components/ui/choiceRowStyles.ts`), the chosen one bordered. Tests: `src/features/account/lib/settingsGroups.test.ts`, `e2e/settings-groups.spec.ts`.

## Message settings and Delete chat (S1-E9-04)

```
A "Change" link → /settings#messages → MessageSettingsSection     src/features/messages/
/inbox?panel=settings (board E15) → InboxSettingsPanel → the same MessageAudienceChoices and
  MessageAdultsSwitch, then InboxEmailChoices (useSaveMessageEmails, useEmailSettings)
  useSaveMessageSettings → set_message_audience() and set_adults_may_message() (16 and 17 only)
Inbox chat's More (board E16) → InboxChatMoreMenu → DeleteChatDialog → useDeleteChat → delete_conversation(handle)
  → conversation_members.deleted_at for the caller; my_conversations(), conversation_with() and the
    messages_select_member policy leave out what came before it (chat_cleared_at(), which answers a signed-in caller about their own chats only; FINAL-2)
pg_cron 'purge-deleted-chats' nightly → purge_deleted_chats() → keeps held_message_ids() (reported + context)
```

Tests: `208` in `supabase/tests/database/`, `e2e/message-settings.spec.ts`. The epic check walks all four stories together in `e2e/epic-s1-e9.spec.ts`.

## Privacy settings (S1-E13-01)

```
/settings#privacy → PrivacySettingsSection (usePrivacySettings → my_privacy_settings())   src/features/privacy/
  profile radios → set_profile_audience()   library radios → set_library_audience()
  "Show when I'm online" → set_shows_online_status()   who can message you → Change → /settings#messages
/u/:handle → get_writer_profile() → is_limited (no bio, no join month), library_open
  → ProfileLibrary → browse_stories('reader_library', handle) → "View more" → /u/:readerHandle/library
AppLayout → PresenceHeartbeat → note_i_am_online() every minute while switched on
ProfileBand → useOnlineHandles → who_is_online(handles) → "Online" in words (NEWLOOK-6)
```

Under-18s start on the most private value of each choice; the database fills the defaults in. Tests: `209` in `supabase/tests/database/`, `e2e/privacy-settings.spec.ts`.

## Download my data and the shared Word builder (S1-E13-02)

```
/settings#download-my-data → DownloadMyDataSection → "Request my data"           src/features/data-export/
  → useStartDataExport → runDataExport (in this tab, ADR 0012):
      request_data_export() → my_data_export() (data_export_tables(), export_row_for_owner())
      → wordInputFrom() → storyToWord() per story (src/lib/word/, chapterTextToWord())
      → buildExportZip() (data.json + stories/<slug>.docx)
      → delete older files → upload to the private exports bucket → finish_data_export() → notify()
  ready line → "Download ZIP" → exportDownloadAddress() (one minute, owner only, seven days)
the "ready" notification → /settings#download-my-data
```

The Word builder in `src/lib/word/` knows nothing about the database: a caller turns rows into a `WordStory`, translates the labels and loads the pictures. S1-E11-09a and S1-E13-05 reuse it. Its twin, the PDF builder in `src/lib/pdf/` (ADMIN-2d: `storyToPdf()`, `planToPdf()`, `chapterTextToPdf()`), takes the very same `WordStory`, `WordPlan` and labels, so a story reads the same in both files; `loadPdfMake.ts` loads pdfmake and its fonts only when the first PDF is built, and blocks every web address while it builds; emoji print in Noto Emoji (`emojiFont.ts`, its own chunk, and `emojiRuns.ts`, which gives each emoji that font), because Roboto has none. `buildWordFiles()` and `buildPlanFiles()` take the kinds to make (`['word']`, `['pdf']` or both): Download my data and staff copies make both (`stories/<slug>.docx` and `stories/<slug>.pdf`). A new user table must be added to `data_export_tables()` (test `210` fails until it is). Tests: `210`, `src/lib/word/storyToWord.test.ts`, `src/features/data-export/lib/*.test.ts`, `e2e/download-my-data.spec.ts`.

## Download my stories (S1-E13-05)

```
/settings#download-my-stories → DownloadMyStoriesBlock → Story drop-down, What to include
  (the chapters, the plan from Story Atlas, a JSON copy), All or chosen chapters → "Get my files"
  → useDownloadChoices (choiceProblem(), requestChoices()) → useStartStoriesExport
  → makeStoriesExport (in this tab, ADR 0012):
      request_stories_export(story, chapters, three choices) → 'reused' (same choices, and
        stories_fingerprint() unchanged in the last 24 hours) or 'new' with a .docx, .json or .zip
      → my_data_export() → documentForChoice() (only STORY_TABLES and CHAPTER_TABLES, chosen rows)
      → buildWordFiles() (storyToWord / storyToPdf) + buildPlanFiles() (plansFrom() → planToWord() / planToPdf()) + JSON
      → one file as it is, or buildWordZip() → delete older files → upload → finish_data_export()
  ready line (StoriesExportReady) → "Download Word file", "Download PDF", "Download JSON file" or "Download ZIP"
the "ready" notification (stories_export_ready) → /settings#download-my-stories (useScrollToHash)
```

It reuses Download my data's table, bucket, storage policies and finishing function: `exports.kind` is `my_stories`, `exports.story_id` names the one story (null for all) and `chapter_ids`, `include_chapters`, `include_plan`, `include_data` and `document_format` (`word`, `pdf` or `both`, ADMIN-2d; "Format" in `DocumentFormatChoice`) hold the choices. One copy of each kind is kept. Download my data's ZIP now holds each story's plan too (`stories/<slug>-plan.docx`). **A new table that holds a story's content goes into `STORY_TABLES` (`lib/storiesForData.ts`), `stories_fingerprint()` and, if it is part of the plan, `planForWord.ts`.** Tests: `213`, `src/features/data-export/lib/{runStoriesExport,planForWord}.test.ts`, `e2e/download-my-stories.spec.ts`.

### The EPUB of a completed story (S1-E13-05, PRIVACY part f)

```
Download my stories, one Completed story chosen → EpubSection → "Make an EPUB" → EpubDialog
  (name: the pen name filled in, any name allowed, never stored; title; the cover: the story's
  own or a JPEG or PNG from this device, previewed by EpubCoverField) → "Make EPUB"
  → useMakeEpub: the book's language (the story's, when ro or en) + applyLocaleOverrides()
  → makeEpub() (lib/runEpub.ts, loaded only now): my_data_export() → documentForChoice()
      → the published chapters in order → their pictures → the cover (epubCover.ts draws it on a
        canvas, or redraws the uploaded or picked picture) → the dataExport epub.book words
      → buildEpub() (src/lib/epub/): mimetype, container.xml, content.opf, nav.xhtml, toc.ncx,
        cover, title page, copyright page, one page per chapter (chapterTextToXhtml())
  → saved straight to the device as <slug>.epub: no export row, no upload, no notification
```

Only the writer, only a Completed story, only published chapters, never the Atlas. The copyright page's words are interface text (`dataExport:epub.book.*`), so admins edit them in Interface text; `{{year}}`, `{{author}}`, `{{productName}}`, `{{siteUrl}}` and `{{date}}` are locked there. Tests: `src/lib/epub/buildEpub.test.ts`, `src/features/data-export/lib/runEpub.test.ts`, `e2e/epub.spec.ts`.


### Download on the Chapters page (NEWLOOK-7a, board D19)

```
/write/s/:slug/chapters → Download → StoryDownloadDialog (What: whole story, published only, one
  chapter; Format: Word, PDF, Markdown) → useStoryDownloadDocument (my_data_export()) →
  storyDownloadCounts() ("4 chapters · 1 footnote") → Download → import('lib/storyDownload') →
  buildWordFiles() or storyToMarkdown() → saveStoryDownload() (the browser's downloads)
```

Nothing is uploaded or kept: the file is made in the tab and saved straight away. `storyDownloadChoice.ts` holds the choices and counts and stays light; `storyDownload.ts` loads the Word and PDF builders only when Download is pressed. Markdown notes come from `footnotesAsMarkdown()` in `src/lib/chapter-footnotes.ts`. Tests: `src/features/data-export/lib/storyDownload.test.ts`, `e2e/manage-chapters.spec.ts`.
## Delete my account (S1-E13-03)

```
/settings#delete-account → DeleteAccountSection → "Delete account"            src/features/account-deletion/
  → DeleteAccountDialog (type the username to confirm, NEWLOOK-12b) → ConfirmLogIn while the log-in is old (password, passkey or a provider with mode=confirm, back with ?delete=confirm)
  → useRequestAccountDeletion → request_account_deletion() (account_signed_in_recently())
      hide_closing_account(): profile, stories and comments marked deleted at once; forum posts stay, under "Deleted account"
      → account_deletions row (delete_after, reason 'requested')
  → AccountClosingGate (in AppLayout) → ClosingAccountPage (JoinBand, J18): "Keep the account" → cancel_account_deletion()
nightly purge-closed-accounts → purge_closed_accounts() → delete_account_data()
  → delete_account_stories() + delete_account_conversation() (content_is_held_for_moderation() keeps what a case holds)
  → every 'delete' table of account_deletion_rules() → erase_closed_account() (the tombstone)
/delete-account (DeleteAccountPage, JoinBand + JoinStepList, J19) → the steps, or /settings#delete-account when signed in
```

**Delete now (S1-E13-16), behind the flag `delete_now`.** One way of deleting, called earlier:

```
DeleteAccountDialog (Settings, or the closing page) → DeleteConfirmStep → DeleteUsernameForm → "Delete now"
  → useDeleteAccountNow → POST /api/delete-account-now with the person's own sign-in   server/delete-account-now.ts
      → delete_my_account_now(): fresh log-in, not staff → start_immediate_deletion() → finish_account_deletion()
      → one email from email.json "accountDeletedNow", to the address read just before; tried twice, never stored
  → /account-deleted (AccountDeletedPage, J18c); the username lives only in the tab's memory (lib/justDeleted.ts)
nightly purge_closed_accounts() → the same finish_account_deletion(), after the 14 days
```

An account the law or the Terms don't let us delete yet (`account_deletion_must_wait()`), or one too big for one request, is closed and locked at once and deleted by the nightly job; the answer is the same. `my_account_deletion_effects()` counts the classes, spaces and contest entries other people lose. Tests: `647`, `server/delete-account-now.test.ts`, `DeleteAccountDialog.test.tsx`, `e2e/delete-my-account.spec.ts`.

### Accounts nobody uses (INACTIVE-1, INACTIVE-2)

```
the app, once a minute while open → note_active_minute() → account_last_used.used_on = today (once a day)
nightly close-unused-accounts (02:35 UTC) → close_unused_accounts()
  → for each live account that isn't staff, the classics account, banned, under an abuse image
    evidence hold or already closing, and unused for a year or more:
      account_last_used_on(): latest of made, last log-in, app open, "Keep the account"
      unused_account_nudges_due(): 1, 2, 3 years, then every 3 months from 4 years
      unused_account_step(): none | 'nudge' | 'notice' (at 5 years) | 'close' (30 days after the notice)
  → send_unused_account_notice() → notifications (account_unused_nudge / account_unused_month, always emailed)
      → email_outbox → server/notification-emails.ts ("Log in to keep it")
  → close_unused_account() → hide_closing_account() + account_deletions (reason 'unused')
      + notifications (account_unused_closed) → email_worker_claim() lets this one email reach a
        closed account → "Log in to download the data: /sign-in?next=/account-closing"
      → 14 days later purge-closed-accounts deletes it

the person logs in through that link → /account-closing (src/lib/account-closing-path.ts)
  → AccountClosingGate: my_account_deletion() says reason 'unused'
      on /account-closing → ClosingAccountPage with Download data (DownloadMyDataSection)
          → request_data_export() / my_data_export() / finish_data_export(), which accept a
            closing account (require_export_caller()); the copy shows the stories as they were
            before the closing hid them (export_stories_as_before_closing())
          downloading keeps nothing
      on any other page → KeepByUsing → cancel_account_deletion(): using the site keeps the account
  (reason 'requested', "Delete my account": the closing page on every page until "Keep account")
```

The settings are `unused_account_years` (5), `unused_account_quarterly_from_years` (4) and `unused_account_close_days` (30); the email copy says "5 years", "30 days" and "14 days", so a change to a setting needs a copy change in `email.json`, `notifications.json` and `accountDeletion.json` too. The account never closes sooner than 30 days after its notice was really sent. The `account_unused_week` notification kind (INACTIVE-1) is no longer sent. Tests: `369`, `370`, `e2e/unused-account-closing.spec.ts`.

The user ID is never reused: the profile and the login row stay as an empty tombstone. A new user table must be added to `account_deletion_rules()` (`delete`, `own_step` or `kept` with a reason; test `211` fails until it is). Tests: `211`, `e2e/delete-my-account.spec.ts`.


### The story archive (ARCHIVE-1)

When `purge_closed_accounts()` deletes an account that closed for not being used, it first calls `archive_account_stories()`: each story becomes one row of `story_archives`, holding the story, its chapters and its Story Atlas as one JSON document (`archived_story_document()`; the tables are listed once, in `story_archive_tables()`), plus the scrambled email, year of birth, pen name and username. Nobody reads the table, staff included, and an account its owner chose to delete is never archived.

Bringing stories back: Settings › Download data shows `ArchivedStoriesSection` (`src/features/story-archive`) only when `my_story_archive()` says stories wait for the account's confirmed email. The form sends the year of birth and one name to `claim_story_archive()`, which finds the closed account (`matching_story_archive_owner()`), then writes each story back as a private draft (`restore_archived_story()`, one savepoint per story, so one that can't return doesn't stop the rest). Three wrong tries lock the form for a day (rows in `rate_limit_events`). `purge-story-archives` deletes an archive after `story_archive_years` (5). Tests: `371`, `372`, `e2e/story-archive.spec.ts`.

## The retention clean-ups (S1-E13-04)

```
nightly run-retention-jobs → run_retention_jobs()                     supabase/migrations/…_s1_e13_04_retention_jobs.sql
  → purge_unconfirmed_accounts() → delete_account_data()   (email not confirmed after 30 days; one reminder on day 7, CONFIRM-1)
  → purge_expired_exports(), purge_deleted_pictures(), purge_old_staff_records()
  → purge_old_audit_log() (the one delete refuse_audit_log_change() lets through: rows older than 3 years)
  → fold_old_daily_totals() (chapter_reads and chapter_shares older than 3 years → one row per chapter)
  → purge_abuse_image_evidence(), then purge_old_moderation_records()   (S1-E13-07)
      → purge_old_cases(): case_record_ends_at(), case_is_still_needed() → delete_removed_pictures(), delete_moderation_case()
      → purge_records_without_case(): warnings, reports, cut-out words, pictures and held reading lists without a case
  → purge_old_data_requests() (3 years after closing, S1-E13-07)
  → record_retention_run() → retention_runs (one row per clean-up, owner and admin read it)
nightly run-storage-sweep → run_storage_sweep() → pg_net → supabase/functions/storage-sweep/index.ts
  → sweep.ts: storage_files_to_sweep() (service role) → Storage API delete, 100 names a call
```

The schedule itself is `docs/retention.md`; every keep time is a setting (`*_keep_*`, `unconfirmed_account_days`). Deleting a row never deletes its file, so a table that points at Storage files must also be read by `storage_files_to_sweep()`. This is the first Supabase Edge Function: the logic is in `sweep.ts` (plain TypeScript, tested by Vitest), and `index.ts` only hands it Deno's settings. Tests: `212`, `613`, `supabase/functions/storage-sweep/sweep.test.ts`.

**Link preview cards (NEWLOOK-13b; boards P02 to P05, P07).** A shared story, chapter, adult writer's profile, public space, thread, website page (home, help, guide), landing page, the sign-up page or an invite link shows a drawn 1200 × 630 card in chat apps and on social sites. The cards are drawn ahead of time, on each change, and kept as files, so a shared link never waits for a drawing:

```
stories / chapters / profiles / spaces / forum_threads / moderated_items change → link_card_mark_*() triggers → link_cards.stale
every 2 minutes run-link-card-worker → run_link_card_worker() → pg_net → supabase/functions/link-cards/index.ts
  → worker.ts: link_card_worker_claim() (what each card may show, by the P07 rules; withdrawn files deleted at once)
  → Storage delete of the files in link_card_files_to_delete → link_card_worker_files_deleted()
  → drawings.ts, more-drawings.ts, card-parts.ts + cards.ts (plain trees) → satori + resvg from vendor/drawing.js (index.ts, fonts in fonts/) → PNG
  → Storage upload to link-cards/<random>.png → link_card_worker_save()
a shared link → server/link-preview.ts → get_link_preview() → card { path, alt } → og:image 1200 × 630
a profile     → server/profile-head.ts → profile_search_head() → card (adults with open profiles only)
a space/thread → server/space-head.ts → space_search_head() → the space's or thread's card, or the
               card that names nothing for a private space or class (one per language, link_card_fixed_subject());
               a public space's own page also gets its description as og:description, a public thread's page
               "<title> Join the talk in <space> on <site>." (canvas Version 97)
cms_versions / landing_page_versions / landing_pages change → link_card_mark_website_change(), link_card_mark_landing_change()
hourly mark-website-link-cards → link_card_mark_website_due() (versions go live on a date, not on a change)
once, in small groups: mark-poem-link-cards → mark_poem_link_cards() (cards that quote verse, S1-E5-21) → link_cards.stale
once, in small groups: mark-link-cards-in-every-language → mark_link_cards_in_every_language() (S1-E18-36)
once, in small groups: mark-link-cards-with-rare-signs → mark_link_cards_with_rare_signs() (an empty box for a
  sign the fonts lack, S1-E5-56) → link_cards.stale; the drawing itself: drawable-signs.ts
once, in small groups: redraw-link-cards-in-cover-colors → redraw_link_cards_in_cover_colors() (stories, chapters
  and threads in the colors of their cover, S1-E18-60) → link_cards.stale; the colors: card-look.ts
an uploaded cover → link_card_own_cover() (only what a visitor may see) → own-cover.ts → cover-picture.ts; the cover
  changed, hidden or taken down → link_card_on_picture_change, link_card_on_moderation_change → link_card_worker_claim()
  hands both files over to be deleted (S1-E18-61)
a website page → server/website-head.ts → website_link_card() → the help page's or guide's card, else the site card
a landing page → server/landing-preview.ts → landing_link_card() → the page's card in the address's language
/sign-up, /join/<code>, /sign-in, /staff/sign-in → functions/sign-up.ts, join/[[path]].ts, sign-in.ts, staff/sign-in.ts
              → server/join-head.ts → title and description from src/locales/<language>/pageHeads.json,
              website_link_card('join' | 'invite' | 'home_page'); an invite link reads invite_link_language()
              (the inviter's language, else English) and, like the staff page, says noindex
/search, /series/<slug>, /s/<story>/atlas/<area> → functions/search.ts, series/[[path]].ts, s/[[path]].ts
              → server/search-page-head.ts, series-head.ts (public_series()), sample-atlas-head.ts
              (get_public_story_plan()) → words from src/lib/pageHeadWords.ts (searchPages.json, plainPages)
              → server/plain-page-head.ts writes them (FOOTER-SEO-1 part 2)
```

What a card may show is decided in the database (`link_card_story_details()`, `link_card_writer_details()`, `link_card_chapter_details()`, `link_card_space_details()`, `link_card_thread_details()`), never in the function: an Adult story with sexual content, nudity or an Erotica genre draws the plain cover (every other story its cover's colour), an Adult story adds "For mature readers", a writer card has no likes, reads or followers, and an under-18's profile has no card, a chapter card never shows the chapter's text, a classic's chapters share the classic's card, a space or thread card never names who posted, and a website card never copies an offer or an age (`link_card_one_a_language_details()`, `link_card_help_details()`, `link_card_guide_details()`, `link_card_landing_details()`). The card words come from `src/locales/<language>/linkCards.json`, in every language of the site (`card-words.ts`, S1-E18-36). A website page, a joining page, the invitation and the no-name card have one card for each language, and the page asks for the one its link names, else English. A story, chapter, writer, space or thread has one card, in the story's, writer's or owner's language (`link_card_language()`). A card whose words use letters the fonts lack (Arabic, Chinese, emoji) is saved as undrawable and the page keeps the colour square. Tests: `498`, `499`, `500`, `521`, `524`, `697`, `supabase/functions/link-cards/*.test.ts`, `server/link-preview.test.ts`, `server/profile-head.test.ts`, `server/space-head.test.ts`, `server/website-head.test.ts`, `server/landing-preview.test.ts`, `server/join-head.test.ts`.

### One journey through the whole epic (S1-E13-QA)

A 14-year-old shows their library to people they follow, then downloads their data:

```
Settings › Privacy radio → usePrivacySettings → set_library_audience() → profiles.library_visible_to
Settings › Download my data → runDataExport → request_data_export() → my_data_export()
  → export_account_of() (the profile, with library_visible_to) + export_tables_of() (data_export_tables())
  → data.json in the ZIP → private exports bucket → finish_data_export() → seven days later
nightly run_retention_jobs() → purge_expired_exports() → the file goes with the Storage sweep
Delete my account → request_account_deletion() → 14 days → purge_closed_accounts() → account_deletion_rules()
```

`data_export_tables()` and `account_deletion_rules()` must name the same tables (test `214`; `exports`, the copy itself, is the one table only deletion names). The epic check walks the five stories together in `e2e/epic-s1-e13.spec.ts` and `214`; its report is `docs/epic-reports/S1-E13.md`.

## The Teacher badge (S1-E2-11)

The school signs an agreement before a teacher gets the badge (S1-E2-34; Robert, 28 Dec 2026), so Settings › Teacher badge shows `SchoolSignsFirst` with a link to Contact us and no form. The two ways below stay in the code behind one switch, `openTeacherCheckWays.ts`, empty today; a request that is already waiting still goes through the staff page (setup never asks, BUGS, 12 Dec 2026):

```
TeacherBadgeSection (useMyTeacherCheck → my_teacher_check())   src/features/teacher-badge/
  school email: SchoolEmailWay → POST /api/teacher-check/link (server/teacher-check.ts) with the person's sign-in
    → a random token; begin_teacher_email_check(domain, hash), signed → teacher_checks → the email (Mailpit locally)
    the email → /teacher-check/confirm#<token> (TeacherConfirmPage) → confirm_teacher_email(token)
    → .edu.ro: the badge at once; anything else: waiting for staff
  proof: ProofWay → preparePicture → Storage teacher-proofs → submit_teacher_proof() → waiting for staff
/staff/schools/teachers (TeacherChecksPage, useTeacherChecks)                 src/features/staff/components/schools/
  → admin_open_teacher_proof() (a logged sensitive read) → the file for a minute
  → the file deleted → admin_decide_teacher_check() → the badge or "Not yet", a notification and the audit log
```

The badge shows on the profile (`get_writer_profile()`'s `is_teacher`, `TeacherBadgePill`). Tests: `204` in `supabase/tests/database/`, `server/teacher-check.test.ts`, `e2e/teacher-badge.spec.ts`.

## Onboarding (S1-E2-06)

A new account past the age check sets up its profile once, at `/setup`:

```
SetupProfileNotice ("Finish setting up your profile", AppLayout) → /setup
/setup (OnboardingPage, useMyOnboarding → my_onboarding())          src/features/onboarding/
  → OnboardingSteps: NameStep → save_my_region()
                     LikesStep → save_my_preferences() → reading_preferences
                     SafetyStep (under-18s) → set_adults_may_message()
  → finish_onboarding() → profiles.onboarded_at → /discover, where "Picked for you"
    is browse_stories('picked') over reading_preferences
Settings › What you like (LikesSettingsSection) → the same writes
```

The county list follows the country on the profile: `regionsOfCountry()` in `api/onboarding.ts` offers only that country's counties (none, and no field, for a country without), and `save_my_region()` refuses a county of another country (COUNTRY-2, trial bug, 26 Nov 2026).

Tests: `202` in `supabase/tests/database/`, `e2e/onboarding.spec.ts`, `api/regionsOfCountry.test.ts`.

## Google, Apple, Microsoft and passkeys (S1-E2-09)

All behind the `social_login` and `passkey_login` flags (off in March). Since SOCIAL-1 each
provider also has its own switch (`social_login_google`, `social_login_microsoft`,
`social_login_apple`, and `social_login_discord` since SOCIAL-2): `useSocialProviders`
(src/features/auth/hooks/) lists the ones on, and every screen that draws a provider button reads
it, so Apple stays hidden until its developer account exists and Discord until Privacy 1.2.

Log-in codes (SOCIAL-2, flag `email_code_login`): "Email me a link" and "Email me a code" on Log in
send the same email (server/send-email.ts adds the code under the button), so the cards
`LogInLinkSent` and `LogInCodeStep` switch without a new send. `useLogInCode` → `verifyLogInCode()`
(src/features/auth/api/signIn.ts) → `auth.verifyOtp({ type: 'email' })`; Supabase answers the same
for a wrong and an old code, so `isCodePastLifetime()` (src/features/auth/lib/logInCode.ts) tells
them apart, and wrong codes count in the same 5-tries pause as wrong passwords. A provider only replaces the
password: the rest of the sign-up form, and the same database rules, still apply.

```
Sign-up: SignUpForm → SocialSignUp → useSignUpForm.continueWith()       src/features/auth/
  → checks everything but email and password → keeps the answers in sessionStorage
  → signInWithOAuth() → the provider → /auth/social-return (SocialReturnPage)
  → settleSocialReturn() → finish_social_sign_up(kept answers)
       → create_profile_from_sign_up(): the same rules as the sign-up trigger
       → refused: cancel_social_sign_up() removes the account
Log in: OtherWaysToLogIn → signInWithOAuth() or signInWithPasskey()
Settings › Ways to log in: LoginMethodsSection → useLoginMethods       src/features/account/
  → my_login_methods(); Connect: expect_identity_link() → linkIdentity()
  → guard_identity_link() (auth.identities) lets a provider join only when asked for,
    or on its own with the same verified email: provider_email_verified_for_link() (SOCIAL-3)
  → notify_login_method_change() → login_method_added / _removed, always emailed
```

Tests: `203` in `supabase/tests/database/`, `src/features/auth/api/socialReturn.test.ts`,
`e2e/ways-to-log-in.spec.ts` (passkeys with Chrome's virtual authenticator).

## Logging in (S1-E2-05)

```
a members-only page opened signed out (Write, New story, the editor, Manage chapters,
Story settings, chapter comments, Settings, account setup; join page fixes, 12 Dec 2026)
  │  components/SignInRedirect → /sign-in?next=<that page> (lib/nextPath.ts signInPathFor)
  ▼
/sign-in (SignInPage → SignInForm)                     src/features/auth/
  │  after logging in, pathAfterSignIn(next) opens that page again (paths on this site only)
  │  useSignInForm → api/signIn.ts signInWithPassword()
  │     1. lib/emailHash.ts: SHA-256 of the email, in the browser
  │     2. sign_in_pause_until(hash)  → paused? stop here (the same for any email)
  │     3. supabase.auth.signInWithPassword
  │        wrong details → record_sign_in_failure(hash) (5 in 15 minutes pause it)
  │        logged in    → clear_my_sign_in_failures()
  ▼
the top bar's AccountMenu (your name and @username, which open your public profile, then Edit profile, Settings and Log out; NAV-1) → /settings → SignedInDevicesSection
  │  useMySessions → list_my_sessions() / end_my_session() read auth.sessions, never the IP
  │  "Log out of all other devices" → supabase.auth.signOut({ scope: 'others' })
/forgot-password → resetPasswordForEmail (redirectTo: this site's /reset-password) → supabase/templates/recovery.html
  ▼
/reset-password?token_hash=… → verifyOtp(recovery) → NewPasswordForm → updateUser
  (Supabase's own template: Auth's verify address signs in → /reset-password → hasResetSession;
   a PASSWORD_RECOVERY that lands elsewhere is sent to /reset-password by src/lib/supabase.ts)
  → signOut({ scope: 'others' }) → Supabase sends supabase/templates/password_changed.html
```

## Seeing and changing one's own email address (S1-E2-05, added 25 Oct 2026)

```
/settings → EmailSettingsSection → useMyEmail           src/features/account/
  │  api/emailAddress.ts fetchMyEmail(): supabase.auth.getUser(), the owner's own record only
  │     (the address lives only in Supabase Auth; profiles and public views never hold it)
  │  NewEmailForm "Change email" → requestEmailChange() → supabase.auth.updateUser({ email })
  ▼
Supabase emails supabase/templates/email_change.html, with its own 6-digit code ({{ .Token }}),
  to the old AND the new address (double_confirm_changes in supabase/config.toml)
  ▼
EmailCodesForm (two EmailCodeField boxes) → useEmailChangeCodes → checkEmailChangeCode()
  → supabase.auth.verifyOtp({ email, token, type: 'email_change' }), once per address
  a right code is locked; once both are right the address has changed (Robert, 25 Oct 2026, 09:15)
```

Tests: `e2e/email-change.spec.ts`, `src/features/account/api/emailAddress.test.ts`.

## An optional birthday month (S1-E2-12, added 26 Oct 2026; the month only since QA-7, 6 Nov 2026)

```
/settings → BirthdaySettingsSection → BirthdayForm → BirthdayPicker   src/features/account/
  │  useMyBirthday → api/birthday.ts fetchMyBirthday(): profiles.birthday_month
  │     (profiles_select_own: only the owner reads it; no public view carries it)
  │  Save → saveMyBirthday() → set_my_birthday(month): the month only, never a day or a year,
  │     so it can't make a full date of birth with birth_year (CLAUDE.md rule 5; QA-7)
  ▼
staff: /staff/users/<id> → AccountActions "Correct birthday" → admin_set_birthday()
  owner, admin and moderator only, with a reason; before and after go to the audit log
the year of birth from sign-up never changes (trigger profiles_birth_year_never_changes)
```

The full date of birth (DOB-1: part a the database, part b the screens). Dormant until the
`date_of_birth_rules` flag is switched on with the new look:

```
sign-up → create_profile_from_sign_up() → sign_up_age(data)
  │  'birth_date' → sign_up_birth_date() (a real past day from 1900) → age_on()
  │  else, while the flag is off, the year (and month) as before
  │  → sign_up_age_outcome_for_age() → is_age_check_country_closed(country)
  │     (age_check_countries GB, AU, BR, closed until didit_live; refusal named age_check_country)
  │  → sign_up_market_outcome_for_age() → profiles.birth_date
  ▼  trigger profiles_birth_date_sets_year → keep_birth_year_with_birth_date():
     copies year and month, refuses a future day, and another year than the one given at sign-up unless a
     staff correction is running (S1-E2-28)
account_state(): step 4c birth_date_missing (flag on, no date) → reads only
  /finish-account (board H17) → my_finish_account() → set_my_birth_date(date): once
staff: admin_set_birth_date(user, date, reason), see "Staff correct a wrong date of birth" below; the
  audit log keeps the dates, profile_staff_changes and the member's notice keep none
ages: person_age() / person_age_band() read birth_date when there is one, else the year and month;
  age_band(), age_band_of(), needs_country_consent() and account_state() use them. Tests: 486.
```

The screens (DOB-1b):

```
/sign-up, /join/<code> → SignUpForm → SignUpBirthDate                 src/features/auth/components/
  │  DateOfBirthField (Day, Month, Year, the "i", the false-date line) and its lines:
  │  the parent line (ageRuleOutcome at the exact age), the age-check line (useAgeCheckCountries:
  │  age_check_countries while date_of_birth_rules is on, didit_live)
  │  Create account → birthDateProblem() (src/schemas/signUp.ts) → refusalBeforeSending():
  │     a closed age-check country first (ClosedCountryNotice, board H16b), then the age rules
  ▼  signUpData() sends birth_date 'YYYY-MM-DD' (the same for Google, Apple and Microsoft)
every page → AccountNotices → FinishAccountNotice                  src/features/finish-account/
  │  useMyFinishAccount → my_finish_account() (only while the flag is on)
  │  owed and not yet shown in this tab → /finish-account?next=<page>, else "Finish the account to post"
  ▼
/finish-account (FinishAccountPage → FinishAccountCard, board H17)
  1 Confirm the email: Send again → auth.resend (once a minute)
  2 Date of birth: useFinishBirthDateForm → set_my_birth_date() → back to ?next=
staff: /staff/users/<id> → Member details "Date of birth" (never shown) → admin_set_birth_date()
```

Staff correct a wrong date of birth, the year included (S1-E2-28; Laura, LEGAL, 23 Dec 2026):

```
/staff/users/<id> → MemberDetailForm → admin_set_birth_date(user, date, reason)
  │  birth_date_needs_proof(): younger, or already 18 or over → saved now
  │  older while under 18 → refused (proof_needed) → AskBirthDateProof → admin_ask_birth_date_proof()
  ▼     → manual_age_checks (is_for_birth_date) + a support ticket to the member
member: AgeCheckNotice "Send one document" (the account stays open) → /age-check/proof
  ▼
/staff/users/age-checks → ManualDecisionForm "Date of birth on the document"
  1 admin_check_birth_date_of_proof(): saves nothing; refuses a date that doesn't fit the decision
  2 deleteManualCheckProof(): the file goes
  3 admin_decide_manual_age_check(…, corrected_birth_date) → write_corrected_birth_date()
     (the only place that sets app.birth_date_correction, which the trigger looks for)
/staff/appeals: upheld → reopen_adult_story_of() opens an Adult story closed for age (S1-E10-17);
  refused with still_under_18 until the date is corrected
```

Tests: pgTAP 607, `src/features/staff/api/manualAgeChecks.test.ts`, `src/features/staff/lib/ageFromDate.test.ts`, `e2e/correct-birth-date.spec.ts`.

Tests: `src/lib/birthDate.test.ts`, `src/schemas/signUp.test.ts`, `SignUpPage.test.tsx`, `src/features/finish-account/**/*.test.ts*`, `src/features/staff/api/memberDetails.test.ts`, `e2e/birth-date.spec.ts` (helper `e2e/support/birthDate.ts`).

The greeting (S1-E2-13, S1-E5-12; on Home's heading since NEWLOOK-4, because board A04 draws none on Read):

```
/ → MemberHomePage → HomeGreeting                       src/features/hub/components/
  │  useGreetingSentence: useMyGreeting → api/greeting.ts → my_greeting()
  │  my_greeting() → greeting_for(month, joined, Romanian date): 'birthday_month' all that
  │     month, 'anniversary' in the joining month from year one, else null
  ▼
the special words (hub.json "home.greeting.birthdayMonth", "anniversary"), else good morning,
  afternoon or evening by the reader's own clock (src/features/hub/lib/greeting.ts)
```

Download my data also carries "held_about_you" (QA-7): what staff tables hold about the person (sanctions, moderated items, staff story changes, restrictions, copied-work notes, data requests, the scrambled sign-up IP, staff roles), from `export_held_about_of()`; `data_export_held_tables()` lists every staff table with a `user_id` and why any is left out (test 298). A restriction from a decided case has no reason there, because the statement of reasons in the same file gives it, and pictures come from `export_pictures_of()`, which names the same fields for every picture (S1-E10-31, test 659).

Tests: `supabase/tests/database/159-birthday-and-anniversary.test.sql`, `src/features/account/api/birthday.test.ts`, `src/features/account/api/greeting.test.ts`, `src/features/hub/lib/greeting.test.ts`, `e2e/birthday.spec.ts`.

## Adding a public-domain classic (S1-E11-16, part 16a, added 26 Oct 2026)

```
/staff/classics → ClassicsPage → useClassics → api/classics.ts    src/features/staff/
  │  "Add a classic work" → ClassicWorkForm (ClassicAuthorFields, ClassicStoryFields,
  │     ClassicSourceFields; FreeMarketsList with lib/publicDomain.ts as staff type)
  │     → admin_add_classic_author() for a new author, then admin_save_classic_work()
  │        → a draft story owned by the classics account (setting classics_account_handle),
  │          its real author as the byline (classic_authors), details in classic_works
  │  ClassicCard → ClassicTextForm: paste or open a file → lib/splitClassicText.ts (a chapter
  │     at every # heading) → preview, fix titles → admin_set_classic_chapters()
  │  Publish → admin_publish_classic(): only when classic_free_markets() says free in Romania
  │  Unpublish (with a reason) → admin_unpublish_classic()
  ▼
every admin_* function checks staff_may('classics') (owner, admin) and writes the audit log
readers: get_story_page() → story_classic_author() → the source and license in the box of facts (ClassicCredit)
```

Tests: `supabase/tests/database/160-classic-works.test.sql`, `src/features/staff/lib/splitClassicText.test.ts`, `src/features/staff/lib/publicDomain.test.ts`, `e2e/classics.spec.ts`.

Many classics at once (Robert, 26 Nov 2026): the texts sit in `content/classics/bulk-2026-11/` as compressed JSON lines. Actions › "Load classics" (`.github/workflows/load-classics.yml`) runs `scripts/classics/build-load-sql.py`, which writes SQL parts that each define `pg_temp.load_classic` (`scripts/classics/load-classic.sql`) and run it once per work: the same steps as the three `admin_*` functions above, as the database owner, with the owner account in the audit log. The test is in `scripts/repository-setup.test.ts`. Actions › "Word check classics" (`.github/workflows/word-check.yml`, S1-E5-25) runs `scripts/classics/word-check.py`: it only reads, and compares every chapter of the live classics with the text it was loaded from. A person starts it from the branch that holds the books and their load order, never beside a load or a release; its results hold addresses and counts, never text.

Genres and tags for every classic (CLASSICS-TAGS; Robert, 12 Dec 2026): `content/classics/tags/classic-tags.jsonl` lists each live classic's genres and tags (`vocabulary.txt` holds each tag's English and Romanian name; rules in that folder's README). Actions › "Load classics" in mode `tags` runs `scripts/classics/build-tags-sql.py`, whose parts call `pg_temp.name_classic_tags` and `pg_temp.tag_classic` (`scripts/classics/tag-classic.sql`): approved rows in `tags` with their names in `tag_names` (existing tags reused), genres into `stories.genre_slugs`, the work's `story_tags`, one audit row; no chapter is read or written. Test: `scripts/classics/classic-tags.test.ts`.

Each alphabet keeps its own letters (CLASSICS-ALPHABET; Robert, 12 Dec 2026): `normalise_letters_for(text, language)` turns ş/ţ into ș/ț only for Romanian (`uses_romanian_letters()`), so Turkish and Azerbaijani classics keep their ş. The classics loader uses it for titles and chapter titles and `check_chapter_text_for_language()` for chapter text; `classic_upsert_story()` uses it for a classic's title. A writer's own saves still call the one-argument `check_chapter_text()`. Test: `supabase/tests/database/507-classics-alphabet.test.sql`.

Collections we only partly have (boards B21 and B22; Robert, 1 Dec 2026, approved 3 Dec 2026): a work line may carry `contents: [{title, missing}]`; `missing_parts()` in `build-load-sql.py` places each missing part after the chapter it follows, and the loader writes them to `story_missing_parts` (step 4b). Readers get them through `story_missing_parts(story_slug)`, which answers only for a story the caller may open (`reader_visible_story_anywhere()`); staff with Stories view may read the table. On screen: `useMissingParts` (classics only) → `lib/missingParts.ts` (each part in its place, runs of three or more folded, 60 parts a load) → `ClassicContentsList` on the story page in place of the chapter list, and `ReaderMissingContents` in the reader's Contents; `MissingPartRows` draws the greyed rows and the "Show missing parts" switch, and `MissingPartsBox` puts "Why some are missing" in the story page's side column (NEWLOOK-5a). Next and Previous skip missing parts on their own, as they aren't chapters. Tests: `470-classics-missing-parts`, `src/features/reading/lib/missingParts.test.ts`, `e2e/classics-missing-parts.spec.ts`.

Classic author pages (AUTHOR-1a; Robert, 18 Dec 2026; board A20): every `classic_authors` row has an address (`slug`, kept by the `classic_authors_keep_slug` trigger; an old address after a rename sits in `classic_author_old_slugs`) and the page's own fields (years, pronoun, `is_collection`, staff lines per language, source links, Wikidata ID, "Start here" pick, portrait with its licence). Readers: `classic_author_page(slug)` (its answer since S1-E5-17 is in the next paragraph); an old address answers `{moved_to}`. The works list is `browse_stories('classic_author', '<id>')`, or `'<id>:<kind>'` for one kind (`classic_work_kind_group()`: anthems are their own kind). Staff: `admin_classic_author_details()` and `admin_update_classic_author()` (a reason, the audit log; the fields they set go into `staff_edited_fields`). Loader: `fill_classic_author_details(name, details)` fills only the fields staff haven't set, and `classic_author_merged(from, into)` moves the old addresses before a duplicate author is removed. Test: `supabase/tests/database/553-author1-classic-author-pages.test.sql`.

The page itself, `/authors/<slug>` and `/ro/authors/<slug>` (S1-E5-17; Robert, 26 Dec 2026: a page "only if the writer has more than two works"; board A20): `AuthorPage` (`src/features/authors`) → `useAuthorPage` → `classic_author_page(slug)` → the name, years, every text by language, the number of works, the kinds, the languages and the work to start with. `useAuthorWorks` reads the grid through `browse_stories('classic_author', …)`.
- **Who has a page:** `classic_author_has_page()`, asked for each reader. It counts the works this reader may open with `classic_works_count()`: different titles in each language, then the language with the most, so an edition or a translation counts once. The minimum, three, is `classic_author_page_minimum()`. A collection never has a page, and null means "not found". A name such as "Traditional (Danish)" is marked as a collection when the row is added (`classic_author_name_is_collection()`, the `classic_authors_mark_collection` trigger); staff can change the mark.
- **Works counted by hand (S1-E5-33):** `classic_authors.works_by_hand` holds the number a person counted for a writer whose works are spread over languages, which the count by titles misses. The loader sets it with `fill_classic_author_details(name, '{"works_by_hand": 4}')`, staff with `admin_update_classic_author()`. The higher number shows, and only to a reader who may open every book of the writer (`classic_author_shows_every_book()`).
- **Portraits (S1-E5-33):** the private `author-portraits` bucket. A file is named after the writer's address (`ion-creanga.webp`, a second one `ion-creanga-2.webp`), 1 MB at most. Staff with the Classics area add it (`author_portrait_upload_allowed()`), then the loader or staff set `portrait_path`, the licence, the source and the credit. Anyone opens it once a page uses it (`author_portrait_is_shown()`). Only for a writer who died, never for a collection. It is no member's upload, so there is no picture check.
- **Links to it:** `story_classic_author()` gives `slug` only when the reader finds a page there, so the story page (`StoryHero`, `ClassicAuthorCard`), the reader's byline and the search rows never lead to a missing page. Lists must not count works for each row, so `refresh_classic_author_totals()` keeps the count in `classic_author_totals`, every 10 minutes by pg_cron.
- **Search engines:** `functions/authors/[slug].ts` → `server/author-head.ts` writes the title, the description, the links between languages, the schema.org data and the first words; a name without a page answers 404. `sitemap_entries()` lists the writers a visitor finds. The words are `plainPages.classicAuthor` in `searchPages.json`.
- Tests: `702-writer-pages.test.sql`, `704-author-portraits.test.sql`, `server/author-head.test.ts`, `src/features/authors`, `e2e/writer-pages.spec.ts`.

Downloads of a classic, the database part (S1-E5-31; the switch `classic_downloads` is off): the screen asks one function, `classic_download(story_slug)`. It answers null for "no", without a reason, or the facts of the publisher's page.
- **What it asks, in this order:** the switch; `reader_open_story()`, so the country, the age and hidden books are the reader's own rules; `classic_download_is_checked()`; `classic_download_rights_problem()`; and `classic_book_is_whole_here()`, so there is never half a book.
- **The rights (Laura, 26 Dec 2026):** `classic_download_sources` lists the sources by site and folder, with the words each needs on the publisher's page; `classic_download_source_id()` finds the line for an address. `classic_writer_download_problem()` and `classic_translator_download_problem()` work the years out from today's date. What the details can't say (a Bible version marked as public domain, an ancient work without a year) is confirmed for one book in `classic_download_checks.confirmed_rights`. A new source is a new migration.
- **The check:** `scripts/classics/word-check.py --checked` lists each book whose every chapter is equal, with its fingerprint. Charlie puts the list on the branch as `scripts/classics/status/checked-books.tsv`, and Actions › "Mark checked classics" (`.github/workflows/mark-checked.yml`, type MARK) runs `scripts/classics/mark-checked.py`, which calls `set_classic_download_check()` once a book. A text that changed in between is refused. With COUNT it only counts what each source allows (`count_classic_downloads()`).
- **A change afterwards:** the check also keeps `classic_text_stamp()`, a hash over the chapters' ids, places and `updated_at`. Every change of a chapter moves it, so the download stops until the book is checked again. No trigger on a book table and no reading of the text.
- Tests: `706-classic-downloads.test.sql`, `scripts/classics/classic-downloads.test.ts`.

Downloads of a classic, the screen and the file (S1-E5-31; boards B29, B29b and B29c): everything is made in the reader's browser. Nothing is uploaded, stored or counted, and `record_chapter_read()` is never called.
- **One press, from start to end:** `StoryHeroActions` → `ClassicDownloadButton` (`src/features/classic-download`, loaded on a classic's page only) → `useClassicDownload` → `classic_download()` → the button → `ClassicDownloadDialog` → `useClassicDownloadRun` → `downloadClassic.ts` → `readChapters.ts` (the reader's own `get_chapter()`, four at a time) → `classic_download()` once more, because the text may have changed → `bookCover.ts` → `planBookFile()` → `makeBookFile()` → a background worker → `saveFile()`.
- **The file:** `src/lib/book-file` knows nothing about classics. `planBookFile.ts` lists the pages (cover, title, publisher's page, contents, chapters, last page), `bookFileToEpub.ts` and `pdf/` turn the same plan into an EPUB or a PDF inside `bookFileWorker.ts`. Its README says how the PDF picks fonts and what it refuses.
- **No file at all:** a chapter that didn't arrive whole, a changed text, Stop, or a book that would name a source it may not name. A PDF is refused when a letter has no font or the book is too long; the dialog then offers the EPUB.
- **The words in the file** are the `file` part of `src/locales/<code>/classicDownload.json`. They are LEGAL's: change one only with a new yes from LEGAL, in every language. The source line also names the site ("Les Orages, Wikisource"), from `lib/sourceSite.ts`, because a link says nothing on paper. The date inside a file is the day the text last changed on the site, never the day of the download.
- Tests: `src/features/classic-download`, `src/lib/book-file`, `e2e/classic-download.spec.ts`.

### The classics shelf, research lists, 1 January and typo fixes (S1-E5-06, S1-E11-16 part 16b)

- **Readers:** Discover's "Public-domain classics" shelf is the story list kind `classics` (`list_holds_story()`: stories with a `classic_author_id`). It goes through `listed_stories()` like every list, so ratings, blocks and moderation apply, and "View more" opens `/discover/all/classics`. The shelf is the word `classics` in the `discover_shelves` setting (Staff › Settings › Discover mix); `is_story_list_kind()` is the one list of kinds `browse_stories()` accepts.
- **Reader's languages first (CLASSICS-ORDER; Robert, 27 Nov 2026):** the shelf and its See all show every language, with the reader's own first: `languagesFirstFor()` (`src/lib/storyListQuestion.ts`) sends Settings › Reading languages, or the interface language when none are picked, as `browse_stories(languages_first => 'sv,en')`, which orders those stories ahead of the rest. A language picked in the filter or a sort the reader picked leaves the order alone, "Popular" included; a list nobody sorted sends no sort at all, and the database uses its own (S1-E5-39). A list page and the server's first HTML build their question with the same `storyListQuestion()`, so a page number holds the same stories in both; only a member's own reading languages, which the server doesn't know, change the order on the screen. Tests: `424-languages-first`, and one table, `src/test/listQuestions.ts`, for `StoryListPage.test.tsx` and `server/start-data.test.ts`.
- **Classic covers (Robert, 26 Nov 2026; NEWLOOK-1b, 4 Dec 2026):** every classic is a plain solid Label cover in one of the twelve new-look colours, picked from its ID by `classic_cover_colour()`; the painted backdrops of Luceafărul, The Raven and Goblin Market are gone (Robert, 4 Dec 2026, 21:13 UTC). The trigger `stories_b_classic_cover` gives a new classic its cover on insert. Writers pick from the same twelve (`writerColourKeys` in `coverDesigns.ts`); the colours from before the new look stay drawable only until migration `…_newlook_1b_cover_map.sql` moves every stored cover by the approved map (`newlook_cover_colour()`, the same map as `legacyColourMap`), which `archived_story_as_draft()` also applies to a restored archived story. Tests `417-classic-covers`, `472-newlook-cover-colours`.
- **Import a research list:** `ClassicsImport` reads a CSV from `content/classics` (`lib/parseClassicsCsv.ts`) → `useClassicsImport()` → `admin_import_classics()`. Each row goes through `classic_import_row()` in its own sub-transaction: it finds or adds the author, skips a work already listed (same title and author) and makes a draft with its kind (`classic_kind_from_list()`), category, language and source (`classic_source_title()`), saved as `all_ages`. `classic_works.details_checked` is false until staff save the details, and `admin_publish_classic()` refuses (`details_unchecked`) until then.
- **1 January:** `ClassicSuggestionsPanel` → `admin_classic_suggestions()`: the listed authors who died 71 years before this year (free since 1 January) and 70 years before (free next 1 January), with their works (`classic_authors_dying_in()`).
- **Typo fixes:** a published card's "Fix a typo" → `ClassicTypoFix` → `useClassicTypoFix()` → `admin_classic_chapter()` and `admin_fix_classic_typo()`. The fix goes live, a `chapter_revisions` row (reason `edited`) keeps it as a version and the audit log keeps the reason; `classic_fix_is_small()` refuses more than 3 words or 2% of the length.
- **Tests:** `supabase/tests/database/178-classics-shelf-and-import.test.sql`, `e2e/classics-shelf.spec.ts`, `src/features/staff/lib/parseClassicsCsv.test.ts`.

## When something goes wrong: errors, offline and maintenance (S1-E1-05)

```
an error nobody caught (window "error", "unhandledrejection")   src/main.tsx → installGlobalErrorHandlers
a page that fails to draw → the router's errorElement            src/app/router.tsx → ErrorPage
  │  errorReporter.reportError(): at most 5 per page load, no repeats
  │  buildErrorReport(): name, scrubbed message (scrubErrorText), route pattern (useTrackRoutePattern
  │  in AppLayout keeps "/join/:code", never the address), app version, browser family
  ▼  api/clientErrors.ts → rpc report_client_error()
…_s1_e1_05_client_errors.sql: scrubs again, shared limit of 60 a minute, insert into client_errors
  (no user_id); pg_cron deletes rows after 30 days; admin_list_client_errors() for owner and admin

Every call to the back end (LOGS-1, the call log):
src/main.tsx → installCallRecorder() wraps window.fetch before the Supabase client is made
  │  lib/describeCall.ts: rpc, table, auth, function, storage or /api, and a name with IDs as ":id";
  │  anything else (fonts, pictures) and log_calls itself are left alone
  │  lib/callRecorder.ts: status, error code (failed answers only, never the message), duration,
  │  route pattern, app version; batches of 25 or every 15 seconds, and when the tab is hidden
  ▼  api/callLog.ts → rpc log_calls(entries)
…_logs1_02_call_log.sql: checks each entry, user_id = auth.uid() (never from the batch), limits
  per account and for visitors, insert into call_log; pg_cron deletes rows after 30 days
Staff › Logs (/staff/logs, owner and admin): Calls (admin_list_calls(), one person's calls are
  audited), Failures (admin_call_failures(), grouped) and Crashes (admin_list_client_errors())

AppLayout: TopBar (or PhoneHeader / FocusHeader below 1024 px) → OfflineBanner (navigator.onLine) → <main> MaintenanceGate → notices + page
  MaintenanceGate: maintenance_mode on (read every minute) and not is_staff_session() and not a
  log-in or legal page → MaintenancePage ("Check again", "Staff sign-in")
```

The error page shows the first six characters of the stored row's ID as the code to quote ("E-4F7A2C"), so support can find the row without the log keeping anything about the person.

## The admin shell (S1-E11-01)

```
/staff/* (src/app/router.tsx: staffRoutes, loaded only when opened)     src/features/staff/
  │  StaffLayout: skip link, StaffBar, StaffSideMenu (DASH-1: the areas the person may open in
  │     six groups, Safety, People, Content, Community, Website, System (Community since NEWLOOK-14); behind "Menu" under 1024 px.
  │     S1-E11-41: each group folds (StaffMenuGroupList → StaffMenuGroup, only the page's group
  │     open), carries its waiting number (useStaffMenuCounts → api/staffMenuCounts.ts, the same
  │     staff_dashboard() read; Safety opens in the warning colour while a removal order is open),
  │     and "Fold menu" turns it into a 64 px rail of icons (StaffMenuRail, StaffMenuIcon); the
  │     fold and the groups are kept per account on this device (useStaffMenuState →
  │     lib/staffMenuMemory.ts)), the page, StaffFooter
  │     S1-E11-42: StaffPinButton ("Pin to menu" above a menu page) and StaffPinnedList (Pinned,
  │     at the top of the menu) → useStaffPins → api/staffPreferences.ts → own staff_preferences
  │     row (RLS); useRememberStaffRecord (in StaffSideMenu) → remember_staff_record() keeps the
  │     kind and ID of each record page opened, 8 at most, forgotten after 30 days
  │     (purge_old_staff_recent_records() in run_retention_jobs()); S1-E11-43 shows them
  │     S1-E11-43: StaffSearchButton in the bar ("Find anything", Ctrl K or Cmd K) →
  │     StaffSearchDialog (StaffSearchField, StaffSearchResults) → useStaffSearch →
  │     api/staffSearch.ts → admin_staff_search() (accounts, cases, stories, tickets, data
  │     requests, appeals, 5 a group, each behind its area; an email search masked and logged)
  │     and admin_staff_recent_records() (Recent); lib/staffSearchGroups.ts adds the menu's Pages
  │     S1-E11-45, the list pattern: a list page keeps its open row in the address (?open=<id>,
  │     hooks/useOpenRecord.ts), shows it in StaffRowPanel (480 px at the right, Escape or Close
  │     puts the focus back on the row, "Open full page"), stands grey PlaceholderRows in after
  │     300 ms and keeps its filters behind one FilterPanel button (components/list/). Stories
  │     first (StaffStoryPanel), then Users (S1-E11-47: AccountLink opens AccountRowPanel
  │     with the summary and Warn, Suspend, Ban, Sign out everywhere); every list moves onto it
  │     in S1-E11-55
  │     S1-E11-46, queue keys: hooks/useQueueKeys.ts on the Report queue (J and K move, Enter
  │     opens, C claims with "Claimed. Undo" through moderation's useQueueClaim, N jumps to the
  │     next unclaimed case, ? opens components/list/QueueKeysDialog); never while typing, and
  │     off for good with the dialog's switch (staff_preferences.queue_keys_on, WCAG 2.1.4)
  │     S1-E11-48, record pages: components/record/RecordPage (title and state in a MetaLine,
  │     FoldingSection parts on the left with Open all and Close all, a sticky "What you can do"
  │     box on the right) → hooks/useRecordSections.ts → staff_preferences.record_sections, so
  │     each person's open sections are kept per kind of record. The case page (Reported content,
  │     Reporter's note, Decide open; Account history and Statement preview closed) and the
  │     account page use it first; the other record pages move onto it in S1-E11-55
  │     S1-E11-54, saved views: components/list/SavedViewTabs (two shared views, then the
  │     person's own; Save view, Rename, Delete with "Deleted. Undo") → hooks/useSavedViews.ts
  │     → staff_preferences.saved_views. The Report queue is first (Open, Claimed by me;
  │     moderation lib/queueViews.ts); every other list gets its tabs in S1-E11-55
  │     useMyStaffAccess → api/staffAccess.ts → my_staff_areas() + own staff_roles + own handle
  │       + my_staff_session_ended() (DASH-1)
  │     a member or a visitor gets StaffAccessRefused instead (the server refused already);
  │     staff whose 12-hour session ran out get StaffSessionEnded ("Sign in again" → sign out →
  │     /staff/sign-in with Today kept to come back to, NEWLOOK-14) (DASH-1)
  │  staffAreas.ts: area → page and its menu group (each staff story adds its own)
  ├─ /staff            StaffHomePage, "Today" (S1-E11-44): StaffTodayList → useStaffToday →
  │                      api/staffToday.ts → staff_today() (at most 50 waiting items from the areas
  │                      the person can act on; an open removal order shows above the list as
  │                      RemovalOrderNotice; TodayRow's Claim → admin_claim_case(); an empty list
  │                      asks staff_today_last_closed()), then TodayNumbersBox (closed, remembered
  │                      by lib/todayNumbersMemory.ts) around StaffDashboardTiles (DASH-1 →
  │                      staff_dashboard(), counts only), then PictureOpeningsPanel for owners
  ├─ /staff/roles      StaffRolesPage (S1-E2-07a, below)
  ├─ /staff/users      UsersPage (S1-E11-02): search → useUserLookup → admin_user_lookup()
  │                      and, for owners and admins, AccountList → useAccountList → admin_list_accounts() (accounts by status, country, age group, joined and last-seen ranges, sorted newest, oldest or last seen first (S1-E11-47, one Filter and sort panel); deleted only under Deleted, 5 a page or 10/25/50, each page and its filters logged)
  ├─ /staff/users/:id  AccountPage: useAccount → admin_user_account(), admin_account_open_cases(),
  │                      admin_account_sanctions(), admin_reveal_email();
  │                      AccountActions → useAccountActions → admin_apply_sanction(),
  │                      admin_reset_pen_name(), admin_sign_out_everywhere(), admin_approve_username();
  │                      MemberDetails (ADMIN-EDIT) → useMemberDetails → api/memberDetails.ts →
  │                      admin_member_details() / admin_set_member_detail() (username, pen name, bio,
  │                      avatar, country, language, with a reason) → profiles + profile_staff_changes
  │                      + audit_log + a required profile_changed_by_staff notice (never the year of birth);
  │                      AccountNotes (LOGS-1a, every staff member who may open the account) →
  │                      useAccountNotes → api/accountNotes.ts → admin_account_notes() /
  │                      admin_add_account_note() → account_staff_notes (append-only) + audit_log;
  │                      AccountStaffHistory (LOGS-1b, owner and admin) → useAccountStaffHistory
  │                      → admin_search_audit_log() for the account, 20 a page; its link opens
  │                      /staff/audit-log?target=<user ID>
  ├─ /staff/users/invites  InvitesPage (S1-E11-17), the Users area's second tab (/staff/invites
  │                      redirects): MakeInviteForm → useInviteLinks → api/inviteLinks.ts
  │                      admin_create_invite() (1 to 150; hash + link_code in invites) / admin_list_invites()
  │                      / admin_revoke_invite(); the link is brand.siteUrl + /join/<code> (S1-E2-01)
  └─ /staff/audit-log  AuditLogPage: AuditLogFilters → useAuditLog → api/auditLog.ts
                         admin_search_audit_log() (one page) / admin_export_audit_log() (CSV rows,
                         the export itself logged as audit_log.exported) → lib/auditLogCsv.ts
  ▼
…_s1_e11_01_admin_shell.sql
  │  is_staff_session(): a staff role AND a session that is still open and younger than
  │  staff_session_hours (12; staff_session_is_current(), S1-E2-25) AND,
  │  once the Vault secret staff_email_domain is set, a Google sign-in on a Workspace account of
  │  that domain (workspace_sign_in_holds(), …_s1_e2_07b_workspace_sign_in.sql, S1-E2-07b), with
  │  no other outside login on the account while staff_company_login_only is on (S1-E2-25)
  │  my_staff_sign_in(): tells StaffLayout to show StaffWorkspaceSignIn ("Continue with Google")
  │  staff_signed_in_recently(): a sign-in within staff_fresh_sign_in_minutes (15), from the
  │  token's amr claim; require_role_change_allowed() asks it before any role change
  │  my_staff_areas(): the areas the caller's roles allow (what the menu shows)
  │  log_sensitive_read(kind, …): email_revealed, draft_opened, export_file_opened,
  │  evidence_pack_opened, teacher_proof_opened → log_staff_action(); only the database's own
  │  functions may call these two (S1-E2-25)
  ▼
audit_log (append-only: no role, the owner included, can change or delete a row)
```

Invite links (S1-E11-17): an admin makes a link for 1 to 150 people at /staff/users/invites, and can copy an active link again from the list (`CopyInviteLink`; `admin_list_invites()` returns `invites.link_code` while active, empty for links made before 30 Nov 2026); sign-up at /join/<code> calls `use_platform_invite()` inside the sign-up transaction, once the new profile exists (one conditional UPDATE, so the last place goes once). The audit log gets `invite.created` and `invite.revoked` from the admin, `invite.redeemed` from the new account (its user ID only) and `invite.used_up` from the system (`audit_log.actor = 'system'`, no user ID), never on behalf of the admin (CTO, 24 Oct 2026).

Every staff screen reads and writes only through policies and `admin_*` functions, each of which asks `staff_may()` → `is_staff_session()` (architecture 1.8.1). The menu is built from the same answer, but it is a convenience: the server refuses on its own.

Private documents (S1-E2-25, …_s1_e2_25_staff_access_rules.sql): a proof of age or a Teacher badge proof opens from Storage only for the staff member who logged the opening (`admin_open_age_proof()`, `admin_open_teacher_proof()`), for five minutes (`age_proof_open_allowed()`, `teacher_proof_open_allowed()`). Deleting needs the same, so `api/ageProofs.ts` and `api/teacherChecks.ts` log once more right before they delete. Every action on an account goes through `require_account_action_allowed()`: on a staff account (`is_any_staff_account()`) only the owner may act.

## Reporting something (S1-E10-01)

```
any screen with user content: <ReportButton itemType itemReference itemLabel />   src/features/reporting/
  │  ReportDialog (the browser's <dialog>): ReportReasonList (the enum, src/schemas/report.ts),
  │  details, Send → useReportItem → api/reports.ts → rpc report_item()
  ▼
…_s1_e10_01_reports.sql
  │  report_item(): signed in (any state, architecture 1.7.8) → reportable_item_owner() finds the
  │  item and its owner (one branch per reportable_type; test 042) → not one's own → the same
  │  report within 24 h gives the same reference → the hourly limit → insert into reports
  ▼
reports (user_id = the reporter; read by moderation staff only) → ReportSent shows "R-000123"
```

S1-E10-03a opens a moderation case from the new row; S1-E10-06 adds the reporting pause; S1-E10-02 reuses the dialog on the public form.

## The moderation queue (S1-E10-03a)

```
/staff/moderation (router: staffRoutes)                                src/features/moderation/
  │  ModerationQueuePage: TierSummary (open counts per tier) → QueueFilters → CaseList → CaseRow
  │     useModerationQueue → api/moderationQueue.ts → rpc admin_moderation_queue(filters)
  │     (read again every minute, so "5 h 50 min left" keeps moving: lib/deadline.ts, useNow)
  ├─ /staff/moderation/cases/:caseId
  │     CasePage: CaseReports (admin_case_reports) · CaseDecisions (admin_case_actions)
  │     · DecisionForm → useCase.decide() → rpc admin_decide_case(case, action, note)
  ▼
…_s1_e10_03a_moderation_queue.sql
  │  report_item() (S1-E10-01) now ends with attach_report_to_case(): one open case per item;
  │  the tier from report_reason_tiers (Q5), the deadline from the FIRST report, the more urgent
  │  reason wins, an under-18 reporter and a safeguarding reason are flagged on the case
  │  may_see_case(): moderation staff; a safeguarding case needs the safeguarding permission (Q6)
  │  admin_decide_case(): a note is required → case_actions row → the case and its reports close
  │  → log_staff_action('case.decided', …) in the same transaction
  │  hooks for later stories sit at its end: S1-E10-06 carries the action out, S1-E10-04 sends
  │  the statement of reasons
  ▼
cases (user_id = the reported account), case_actions (user_id = the staff member), reports.case_id
```

An authority order (S1-E10-09) and a flagged picture (S1-E10-05) insert their own cases with `source` set; the seed also holds one of each so the queue shows every tier. S1-E10-03b added claiming (`admin_claim_case()`, `admin_release_case()`: advisory, never a lock), the reason and claimed filters and the search to `admin_moderation_queue()`.

## Sanctions, and what a decision does (S1-E10-06)

```
CasePage → DecisionForm (warn, suspend 1/7/30 days, ban, hide, remove; restrict on a case about a story, QA-9: the story leaves every list and an overturned appeal lifts it, test 312)
  │  useCase.decide() → rpc admin_decide_case(case, action, note, suspension_days)
  ▼
…_s1_e10_06_sanctions.sql
  │  admin_decide_case(): closes the case (S1-E10-03a) then carries the action out:
  │    warn/suspend/ban → admin_apply_sanction(): a sanctions row; a ban also sets Supabase's own
  │      auth.users.banned_until, ends every session (sign_out_everywhere) and keeps the email's
  │      keyed hash (banned_email_hashes, HMAC with the Vault secret banned_email_secret, Q8)
  │    hide/remove → moderate_item(): a moderated_items row (hidden: writer and staff still see
  │      it; removed: staff only, "[Removed by the moderation team]" for the rest, Q3)
  │  account_state(): banned, then suspended, right after the email check → is_active_member()
  │  false, so every write policy refuses; reading and downloading data still work
  │  handle_new_auth_user(): refuses a sign-up whose email is on the banned list
  │  report_item(): refuses a reporter with a live reporting_pause (SQLSTATE 55000)
  ▼
CasePage: AccountSanctions (admin_account_sanctions(), Lift → admin_lift_sanction()),
  CaseReports › Pause reporting (admin_pause_reporting(handle)), ModeratedItemNotice › Restore
  (admin_restore_item()); every action asks for a reason and goes to the audit log
AppLayout → SanctionNotice (my_sanctions(): kind and dates only) "Your account is suspended until …"
Sign-in: Supabase answers user_banned → "This account is banned"; the report dialog: "Your
  reporting is paused"
```

Lane A's public read policies add `and not public.is_moderated_away('<type>', id)` (architecture 1.7.11); `moderated_state_of()` tells a screen whether to draw the removed marker.

## Statements of reasons, removal orders and safeguarding (SAFE-3: S1-E10-04, S1-E10-09, S1-E10-10)

```
CasePage → DecisionForm: the action, the note (staff only) and "What we tell the person"
  │  useCase.decide() → rpc admin_decide_case(case, action, note, days, message_to_person)
  │  then sendDueEmails() → POST /api/decision-emails (server/decision-emails.ts, as the moderator)
  ▼
…_s1_e10_04_statements_of_reasons.sql
  │  decide_case() (internal): case_actions → carry the action out (S1-E10-06) →
  │    issue_statement_of_reasons() (not for no_action) → the case closes → audit log
  │  statement_ground_for_case(): the law for illegal reasons and orders, our terms otherwise
  │  notify_case_decided(): the person gets moderation_decision linked to the statement;
  │    each reporter gets report_outcome (removed, acted or no_action, never the sanction)
  │  admin_apply_sanction() from the account page sends its own statement; a queued
  │    statement_of_reasons_needed job (S1-E3-06) becomes one at once (statement_from_job)
  │  admin_due_decision_emails(): notices from the public form waiting for their email
  ▼
statements_of_reasons (user_id = the person; read by them and moderation staff; nobody writes it
directly) · notifications.statement_id
/my-reports (src/features/statements/): my_statements() and my_reports(): the person's own only;
  a "Show" SegmentedControl picks the decisions or the reports, one list at a time (G11c)

Queue → PublicNoticesPanel: each order's alert, who was on call, Acknowledge
  │  …_s1_e10_09_removal_orders.sql: send_on_call_alert() names on_call_now(); the pg_cron job
  │  escalate-on-call-alerts widens it after 15 minutes; admin_acknowledge_on_call_alert()
CasePage → RemovalOrderPanel: admin_order_timeline() · Emergency disable → admin_emergency_disable()
  │  → decide_case(remove) → mark_order_item_disabled(): disabled_at and preserve_until (6 months);
  │  content_is_held_for_moderation() keeps it from every purge until then
/staff/on-call → OnCallRotaPage: admin_on_call_rota(), admin_set_on_call_shift() (owner, admin;
  only people with the on_call permission; shifts never overlap), admin_remove_on_call_shift()

CasePage → SafeguardingPanel (safeguarding cases) or MoveToSafeguarding (any other open case)
  │  …_s1_e10_10_safeguarding.sql: admin_mark_safeguarding(), admin_case_support_contacts()
  │  (the person's country, or the international directories, never another country's numbers,
  │  S1-E10-25), admin_build_evidence_pack() (logged as a sensitive read; never stored),
  │  admin_log_referral() → safeguarding_referrals
```

Runbooks: `docs/runbooks/removal-orders.md` and `docs/runbooks/safeguarding.md`. Tests:
`supabase/tests/database/161` to `163`, `server/decision-emails.test.ts`, `e2e/statements.spec.ts`,
`e2e/removal-orders.spec.ts`, `e2e/safeguarding.spec.ts`.

## Safety round two: pictures, appeals, moderator mail and limits (SAFE-4)

**Uploading a picture (S1-E10-05, PICTURES-LIVE).** While the `picture_check` flag is off (the live site since 18 Dec 2026), the trigger `pass_picture_without_check()` passes a picture as `register_picture()` inserts its row, `show_avatar_passed_on_insert()` shows a profile picture at once, and step 3 only answers the status; sponsor creatives still wait for staff. A report about a picture is in the same-day tier (`attach_report_to_case()`). With the flag on (locally, through the seed), nobody else sees a picture until it passes the check (CLAUDE.md rule 19):

```
Story settings › Cover / Settings › Profile picture (only while the picture_uploads flag is on)
  PictureUploadField → hooks/usePictureUpload → api/pictureUploads.ts
    1. storage.upload() into the private covers or avatars bucket (owner-only rules)
    2. rpc register_picture() → picture_checks row, status pending (rate-limited, S1-E10-12)
    3. POST /api/picture-check with the person's own token
         functions/api/picture-check.ts → server/picture-check.ts
           reads the file with that token, asks server/picture-check/ (stub, or Arachnid Shield
           when PICTURE_CHECK=real; Sightengine too only if PICTURE_CHECK_SIGHTENGINE=on), then rpc record_picture_check() signed with
           PICTURE_CHECK_SECRET
    The field says "Any picture, as long as it doesn't show a real person." with one "i" tooltip
    listing the accepted kinds (PictureRulesNote, reading the picture_allowed_kinds setting;
    PICTURES-1, 7 Nov 2026). Ratings: useRatingsIMayGive (from useMyAgeBand) offers three ratings (S1-E3-15):
    under-16s only Everyone, and nobody under 18 the Adult rating; writer_may_give_rating() refuses more in the database:
    a story's rating, a chapter's rating and publishing 18+ work (ADMIN-2e1a, ADULT-18a). A private
    18+ story from before the rule stays with its writer; close_adult_work_of() makes the ones that were
    out private, with a statement of reasons, now and when an age under 18 is known later (the trigger
    profiles_close_adult_work, ADULT-18b). AdultClosedNote says so on Story settings.
    4. passed → the cover or avatar shows (StoryCoverArt, AvatarImage, signed short-lived URLs)
       held → a moderation case with the picture blurred (CasePicturePanel); a known abuse
              match is never shown, opens a safeguarding case and is kept 6 months
       pending (a service down) → usePendingPictureRetry tries again, at most 5 times
```

**Pictures that wait for a moderator (ADMIN-2e1b).** Once the check passes, a picture in an Everyone story (`all_ages` or `13_plus`), or any picture from someone under 16, is held instead (`picture_needs_person()` inside `record_picture_check()`) with a `picture_review` case. So is every sponsor creative. Pictures staff upload for the website (landing page pictures and brand assets) skip this step once the check passes (bundle G12a). Lowering a story to Everyone holds its live pictures again (trigger `stories_send_pictures_to_review`). A moderator decides on Moderation › Pictures to check:

```
/staff/pictures → PicturesToCheckPage → hooks/usePicturesToCheck → api/picturesToCheck.ts
  rpc admin_pictures_to_check()      the waiting pictures (signed addresses, no download)
  rpc admin_approve_picture()        green; yellow first raises the story (admin_raise_story_rating)
  rpc admin_reject_picture()         red: a reason, the statement of reasons, then decide_case()
    → the case is decided → apply_picture_decision() shows or removes the picture
```

**Which files Storage opens (STORAGE-1).** The public read policies on `storage.objects` answer for one named file at a time (`storage_reads_one_file()`, from the call Storage says it is making) and follow the page the file is on: a cover needs a story the caller can read (`story_cover_may_show()`), a chapter picture a published chapter that shows it (`chapter_picture_may_show()`), a space's picture a space the caller sees or a certificate they hold (`space_picture_may_show()`). The uploader's and staff's own policies are separate. A new bucket's public policy starts with `storage_reads_one_file()`; test 595 fails without it. Migration `…_storage1_tighten_storage_read_rules.sql`; tests `supabase/tests/database/595-storage-read-rules.test.sql` and `e2e/file-access.spec.ts`.

**Who reviews pictures, and the opening alert (ADMIN-2e2a).** Only staff with the `picture_review` permission (18 or over, never an intern: `is_picture_reviewer()`) use Pictures to check, decide a picture case anywhere (`apply_picture_decision()` refuses others) or read a waiting picture's file (`picture_reader_may_see()`, which every picture bucket's storage policy asks). Owners and admins tick it, and the Intern box, on Staff › Roles (`admin_set_permission()`, `admin_set_intern()`). Every time a staff screen is handed a picture's file:

**Suspected child sexual abuse images (ADMIN-2e2b).** `server/picture-check.ts` adds the file's SHA-256 hash and the uploader's IP address, scrambled with a monthly key (`server/scrambled-ip.ts`, `IP_SCRAMBLE_SECRET`), to the signed verdict; `record_picture_check()` keeps them on `picture_checks` (the scrambled IP only when the uploader sent the request, blanked after 30 days by `blank_old_scrambled_ips()`). An Arachnid Shield match goes to `record_abuse_image_evidence()`, which writes `abuse_image_evidence` and starts the storage sweep, and the server deletes the file at once with the uploader's token (storage policies `abuse_image_files_select_to_delete` and `abuse_image_files_delete`, through `abuse_image_file_may_go()`). A reviewer's red with "Sexual image of a minor" (`RejectPictureForm` with `MinorImageFields`) goes to `POST /api/abuse-image` (`functions/api/abuse-image.ts` → `server/abuse-image.ts`, S1-E10-18), and so does the same step on a reported picture's case (`OpenPictureDecision` → `AbuseImageStep`). The server, with the moderator's own sign-in, calls `admin_hide_abuse_image()` (hidden in its own saved step), reads the file and signs its SHA-256 hash when none is kept, calls `admin_reject_abuse_image()` (the evidence, the case moved to safeguarding, the account closed by `close_account_for_abuse_image()`) and only then deletes the file; without a record it answers `hidden_not_recorded` and keeps the file. `server/abuse-image-file.ts` tries the delete three times (S1-E10-27); when the file is still there the answer names it (`undeletedFile`), and `AbuseImageFileKept` offers "Try again", which sends `DELETE /api/abuse-image` for the file alone. After a reload `UndeletedAbuseFiles` (Today and the case page, S1-E10-28) still lists the file from `admin_undeleted_abuse_images()`; its "Try again" sends the record's ID, and the server calls `admin_start_abuse_file_delete()` (logs who, and lets any picture reviewer delete that one file for 10 minutes), deletes it and calls `admin_log_abuse_file_deleted()`. Database test 628. The uploader's words wait in `abuse_image_notices` until `admin_log_referral()` logs a referral ticked as the police report (`is_reported_to_police()`), 24 hours pass (the job `release-abuse-image-notices`) or the end of a police request recorded with `admin_hold_abuse_image_notice()`; `PoliceReportStep` and `PoliceHoldForm` show it, and `staff_today()` lists a missing report as `police_report`. On the safeguarding case page `AbuseImageEvidencePanel` and `EvidenceActions` read `admin_abuse_image_evidence()` and call `admin_describe_abuse_image()`, `admin_set_evidence_hold()` and `admin_close_account_for_abuse_image()`. The evidence pack carries it (`picture_item_content()`), and `purge_abuse_image_evidence()` deletes it after 5 years unless a legal hold keeps it. While the switch `abuse_image_addresses` is on (S1-E10-23), `keep_abuse_image_addresses()` copies the scrambled sign-up address and the last session's address into `abuse_image_addresses` before the ban; no client reads that table or `abuse_image_evidence`, only the two functions above, which log the look; `purge_abuse_image_addresses()` deletes them after 12 months unless the legal hold carries a police request (`EvidenceHoldForm`), and `evidenceAddressRows` shows them. Database test 616. Runbook: `docs/runbooks/safeguarding.md`.

**A report about one picture (S1-E10-18, S1-E10-20).** `ReportDialog` asks `reportable_pictures()` which uploaded pictures a story, profile, space or forum post shows (`useReportTarget`), and `ReportTargetList` offers them beside the whole item; a picked picture is sent as type `picture`, so staff see it blurred on its own case. `staff_dashboard()` counts those cases, unmatched public notices and, for staff without the permission, how many safeguarding cases wait (`SafeguardingWaitingLine`); `staff_permission_gaps()` feeds the warning on Staff › Roles. Browser test: `e2e/report-route.spec.ts`; database test 593.

**Reversing such a decision (S1-E10-29).** `AbuseImageReversal` on the case page calls `admin_reverse_abuse_image_decision()`. When the caller made the first decision and another active person has the safeguarding permission, a row in `abuse_image_reversals` waits, Today lists it (`OpenReversals`, `admin_open_abuse_image_reversals()`) and the other person calls `admin_confirm_abuse_image_reversal()`. `refuse_reversal_before_police()` refuses "someone else used the account" until the police report is logged and no police request to wait runs, when it is asked and again when it is carried out. `carry_out_abuse_image_reversal()` then does everything in one transaction: it marks the record, returns the picture if its file exists, opens the account (`open_account_after_reversal()`), deletes the record when it was no such image (`clear_abuse_image_record()`), answers the member and writes the staff log. Four triggers (`…_keep_abuse_image_…` on `moderated_items`, `picture_checks`, `sanctions` and `appeals`) refuse every other way back while a record stands; the hint `abuse_image_reversal_needed` carries the case for the link in `RefusalNotice`. Test 635 and `e2e/reverse-image-decision.spec.ts`. When someone else used the account, `close_known_ways_in()` first ends what that person may know or hold (S1-E10-34): the password, sessions, links and codes already sent, a waiting change of address, passkeys and provider logins that `provider_email_verified_for_link()` doesn't confirm for the account's own address. The member sets a new password with "Forgot the password?" on the log-in page, and `queue_reversal_email()` sends the same message by email (delivery `decision_reversed`, `server/notification-emails/decision-reversed.ts`), because nobody can log in to read it. Database test 664.

**Closed for good, and keeping banned people out (ADMIN-2f1).** A ban (`admin_apply_sanction()` with `ban`, or `close_account_for_abuse_image()`) fires the `sanctions_close_for_good` trigger: `hide_banned_account()` hides the profile, stories, comments, forum posts and the threads only that account posted in, as `moderated_items` rows linked by `sanction_id`, so every public read that asks `is_moderated_away()` leaves them out. Nothing is deleted until the person asks for it (S1-E13-11, below), and `purge_closed_accounts()` skips an account under a live ban. Lifting the ban (`admin_lift_sanction()`) restores exactly those rows. `banned_email_hash()` hashes `normalised_email()` (lower case, no +tag, no Gmail dots), so a variant of a banned address is refused at sign-up. Throwaway domains: `content/disposable-email-domains/` is loaded into `disposable_email_domains`; the sign-up form asks `email_domain_allowed()` before sending (`src/features/auth/api/signUp.ts`), and `handle_new_auth_user()` refuses them too; the setting `disposable_email_allow` lets a domain through.

**The email about a ban gives the reasons (S1-E13-14; DSA art. 17).** A banned person can't sign in, so the email holds the statement of reasons itself: `email_worker_claim()` adds it through `with_ban_notice()` and `ban_reasons_json()`, and `server/notification-emails/ban-reasons.ts` writes it with the words of `statements.json`, the last day to appeal and the other ways to complain. It never quotes a private message or note, and never what is illegal to share. Staff can't ban without words for the person: `admin_apply_sanction()` refuses it (hint `person_message_missing`), and `AccountActionForm` and `DecisionForm` say so beside the field. Tests: `618`, `server/notification-emails.test.ts` and `AccountActionForm.test.tsx`.

**A banned person's copy of their data (S1-E13-10; GDPR art. 15 and 20).** Behind the `banned_account_rights` switch, on since Terms 1.1 and Privacy notice 1.4 (S1-E14-12). A ban's email, which already carries the reasons (S1-E13-14), also carries a one-time link: `email_worker_claim()` adds both through `with_ban_notice()`, and `issue_banned_copy_link()` makes the token at that moment and keeps only its hash in `banned_account_copy_links`; `server/notification-emails/account-copy.ts` writes the words. The link opens `/account-copy#<token>` (`src/features/account-copy/`), signed out: `banned_copy_link()` says where it stands and changes nothing, and the button calls `open_banned_copy()`, which starts the hour and answers the data file (`data_export_of()`, the same as Download my data). The browser builds the ZIP with `buildDataExportZip()`, so nothing is stored; chapter pictures come one by one through `/api/account-copy/picture` (`server/account-copy-picture.ts`) and the storage policy `chapter_images_select_account_copy`. Items that are illegal to share are left out (`banned_copy_left_out()`) and named in the email and on the page. No link leaves by itself with a case about a sexual image of a child or an address never confirmed (`banned_copy_checks()` lists every reason, so a warning about a child never hides that the address was never confirmed): staff check first, and that check counts only for the same reasons and, for a child, until the next decision (`banned_copy_may_go()`), on the account page (`AccountDataCopy`, `admin_banned_copy()`, `admin_send_banned_copy()`), and also send new links there. Lifting the ban stops the link. Tests: `623`, `server/notification-emails.test.ts`, `server/account-copy-picture.test.ts` and `e2e/account-copy.spec.ts`.

**The list of copies that wait for a check (S1-E13-13; GDPR art. 12(3)).** Behind the same `banned_account_rights` switch. `banned_copies_waiting()` finds every copy that is owed and that `banned_copy_may_go()` holds back, one row per account with the earliest day it is due: one month after the ban (until the link was opened once), the day an open copy, move or delete request is due, one month after a person closed the account that was then banned, or the end of the twelve months. An address that was never confirmed is listed only once the person asks, because only their own message can show whose address it is. `admin_banned_copies_waiting()` gives the list to staff who may send a copy, and leaves out a case about a child for anyone without the safeguarding permission. `WaitingCopies` (`src/features/data-requests/components/staff/`) shows it on `/staff/data-requests` and `/staff/moderation`, because support do one kind of check and safeguarding moderators the other. There is nothing to tick off: sending the link or planning the deletion records the check, and the row goes. Tests: `638`, `WaitingCopies.test.tsx` and `e2e/account-copy.spec.ts`.

**The deletion a banned person asks for (S1-E13-11; GDPR art. 17).** Behind the same `banned_account_rights` switch. Support log the request as any other (`/staff/data-requests`); on its page `DataRequestBannedDeletion` (with `DataRequestBannedDeletionActions`, `useBannedDeletion()` and `api/bannedDeletion.ts`) reads `admin_banned_deletion()` and takes the place of the identity panel, because the person can't sign in to confirm. "Plan the deletion" calls `admin_plan_banned_deletion()`: an `account_deletions` row with the date (`banned_deletion_date()`) and a letter in `email_outbox` (`account_deletion`, and `account_deletion_parent` when a parent asked). `email_worker_claim()` fills the letter through `banned_deletion_email_items()`: a new copy link and `banned_deletion_json()`, written by `server/notification-emails/account-deletion.ts`. The nightly job `delete-banned-accounts` runs `delete_banned_accounts()`: once the date has come, the letter has left and the copy link is used or over, `delete_banned_account_content()` deletes everything by `account_deletion_rules()` (forum posts lose their words), except what `content_is_held_for_moderation()` holds; the job tries again every night, and when `banned_deletion_waits()` is empty the sign-in address goes too (`erase_closed_account()`). `admin_change_banned_deletion()` stops it, or lets it happen the next night once the copy was opened. Lifting the ban stops a deletion staff planned. The scrambled email address stays, so the ban still refuses the address. Tests: `624`, `server/notification-emails.test.ts`, `bannedDeletion.test.ts`, `DataRequestBannedDeletion.test.tsx` and `e2e/banned-deletion.spec.ts`.

**The time limits of a ban (S1-E13-12; GDPR art. 5(1)(e)).** Behind the same `banned_account_rights` switch; the day it first goes on is kept in the setting `banned_account_rights_since`. The nightly job `run-banned-account-terms` runs `run_banned_account_terms()`: `send_older_banned_copies()` emails the copy link to people banned before that day, `plan_ended_banned_accounts()` plans the deletion of a banned account's content 12 months after the ban with a letter 30 days before (`banned_content_terms()` gives the dates; the letter is the S1-E13-11 one with `kept_months`), and `delete_ended_ban_records()` deletes the ban, its case and the scrambled address after 3 or 5 years (`ban_record_ends_at()`, `delete_moderation_case()`). The deletion itself is still `delete_banned_accounts()`. While the setting `banned_content_deletion` is `count_only`, nothing is planned and staff see the count on `/staff/data-requests` (`BannedContentCount`, `admin_banned_content_count()`). `sanctions.was_under_18` marks a person who may ask to end the ban early: `EarlyBanEnd` on the account and case pages offers "Keep the ban" (`admin_keep_ban()`), and "Lift" ends it. Tests: `625`, `server/notification-emails.test.ts`, `BannedContentCount.test.tsx`, `EarlyBanEnd.test.tsx` and `e2e/banned-deletion.spec.ts`.

**Closing an account because of age (S1-E2-32; Terms 1.1, sections 2 and 15).** Outside the `age_check_countries` nothing is deleted when no proof of age comes. `age_proof_closing_at()` gives the end of the 14 days (a request to correct a date never counts), and `admin_age_decisions_waiting()` lists the accounts for `AgeDecisionsWaiting` on `/staff/users/age-checks`. On the account page `CloseForAge` reads `admin_age_closing()`: the four reasons, the fixed words for the person (setting `age_closing_messages`) and why a reason can't be used yet (`age_closing_problem()`). It calls `admin_close_account_for_age()`, which is a ban with `sanctions.age_reason`, so the email with the reasons, the data copy and the appeal work as for every ban. `banned_content_terms()` and `ban_record_ends_at()` read the reason for the time limits, and the letter's variants are in `server/notification-emails/account-deletion.ts`. Lifting the ban opens the account read-only with 14 new days. The warning emails come from `age_warning_of()` and `server/age-check-emails.ts`. Behind the `banned_account_rights` switch: while it is off nobody can be closed this way. Tests: `637`, `CloseForAge.test.tsx`, `server/age-check-emails.test.ts`, `e2e/age-closing.spec.ts`.

**Possible returning users (ADMIN-2f2).** `/api/signup-context` (`functions/api/signup-context.ts`, locally `server/pages-functions-plugin.ts`) adds `ipToken` from `server/signup-ip.ts`: the visitor's IP scrambled under this month's and last month's key (`IP_SCRAMBLE_SECRET`), signed with `SIGNUP_CONTEXT_SECRET`. The sign-up form passes it as `signup_ip` (`src/features/auth/api/signUp.ts`); `create_profile_from_sign_up()` step 7 calls `record_sign_up_ips()` (which then takes the token out of the login's sign-up data, PRIVACY-FIX-1), which checks it with `verified_signup_ips()`, keeps the values in `sign_up_ips` and, through `recently_banned_ip_matches()`, calls `flag_possible_returning_user()`: a `returning_user` case on the new profile and `case_account_links` rows. Never a block. The case page shows them in `CaseAccountLinks` (`src/features/moderation/components/`, with `LinkAccountForm`), through `useCaseAccountLinks` and `admin_case_account_links()`, `admin_link_returning_user()` and `admin_unlink_returning_user()`, which write the audit log.

**Drawn avatars (ADMIN-2g).** Settings › Profile shows `AvatarBuilderSection` (`src/features/avatars/`): a live preview, three tabs of picture tiles and colour swatches with the background colour under them whichever tab is open (`AvatarEditorTabs`, on the shared `src/components/ui/Tabs.tsx`; parts, tabs, `avatarPartsUnderTabs` and `avatarPartsNotOffered` from `lib/avatarOptions.ts`; no drop-downs since AVATAR-1, no clothes since 7 Nov 2026), Surprise me, Undo, Save and "Use my initials instead". Save calls `set_my_avatar_recipe()`, which checks the recipe with `avatar_recipe_valid()` and keeps it in `profiles.avatar_recipe`. Every round avatar (`ProfileAvatar`, `PersonAvatar`) asks `profile_avatar_look()` (the recipe and the initials colour in one read, G11a) through `AvatarImage` and draws it with `lib/drawAvatar.ts` (DiceBear's Micah art, head and shoulders so the clothes show, loaded on first use; credited under the editor; ADR 0016). Profile picture uploads are gone: no insert policy on the `avatars` bucket any more.

```
admin_pictures_to_check() / admin_case_picture()
  → record_picture_opened()   audit log 'picture.opened' (once per 10 minutes per picture and person)
     → notify(picture_opened_by_staff) to every owner and the usernames in picture_open_alert_handles
        (one row per staff member per hour; always emailed)
  /staff home → PictureOpeningsPanel → admin_recent_picture_openings() (the last seven days)
```

**Pictures in chapters (S1-E3-09).** The same check, for a picture inside a chapter:

```
Chapter editor › Picture button (only while the picture_uploads flag is on; its own toolbar button since G9e)
  PictureInsertDialog (file, alt text, "I have the right to use this picture")
    → useChapterPictureUpload → uploadChapterPicture() (src/features/pictures/api/pictureUploads.ts)
       preparePicture(): redrawn on a canvas, so no location data, at most 1600 px
       chapter-images/<chapter ID>/<ID>.webp, then rpc register_chapter_picture(), then the check
    → a chapterPicture block in the editor, stored as ![alt](picture:<ID>) on its own line
save_chapter_draft() → check_chapter_pictures(): at most 30, each with alt text, each the writer's
get_chapter() → pictures: { <ID>: { state, bucket, path } } → ChapterText → ChapterPicture
  passed: the picture and Report; pending or held: "Picture being checked"; removed: the marker
```

Covers and profile pictures now go through `preparePicture()` too. Tests: `185` in `supabase/tests/database/`, `src/lib/chapter-pictures.test.ts`, `e2e/chapter-pictures.spec.ts`.

"Replace picture" on a picture block and "Change link" on a music or video card (GAPS-8) take the same road as a new insert: `PictureReplaceControl` → `useChapterPictureUpload`, or `EmbedLinkChange` → `useEmbedAddition` → `/api/embed`; the block then keeps its place and takes the new ID (`updateAttributes`). The blocks learn which chapter they are in from `EditingChapterContext` (`src/features/writing/lib/editingChapter.ts`), which `ChapterEditorPage` provides around the text.

**Drawings in chapters (S1-E3-11).** Insert › Drawing opens `DrawingInsertDialog`: `useSketchPad` holds the strokes (pointer or arrow keys), `SketchPadCanvas` paints them with `paintDrawing()` (`src/features/writing/lib/sketchPad.ts`), and "Insert drawing" turns the sheet into a PNG and sends it through the same `uploadChapterPicture()` as any chapter picture, so the drawing is checked and stored as a picture. No new table. Tests: `src/features/writing/lib/sketchPad.test.ts`, `e2e/chapter-drawings.spec.ts`.

**Music and video in chapters (S1-E3-10; ADR 0008).** A writer pastes a link; our server, not the reader's browser, looks it up:

```
Video link button or Insert › Music (ChapterInsertControls, flag media_embeds) → EmbedInsertDialog
  → parseEmbedLink() (src/lib/embed-links.ts: Spotify, Apple Music, YouTube, Vimeo, Loom only)
  → POST /api/embed (server/embeds.ts; functions/api/embed.ts) → oEmbed title (server/embeds/oembed.ts)
  → register_chapter_embed() as the writer → chapter_embeds → the card ![title](embed:<ID>) in the text
get_chapter() → embeds: { <ID>: { state, service, media_path, title } } → ChapterText → ChapterEmbed
  → nothing from the service until Play → EmbedPlayer (youtube-nocookie.com, Vimeo dnt=1)
```

A card is reportable (`embed`); a moderator removes one card without touching the chapter (CaseEmbedPanel on the case page). ChapterText hands pictures and cards to its drawers through a context, so a re-render never rebuilds a playing card. Tests: `186` in `supabase/tests/database/`, `src/lib/embed-links.test.ts`, `src/lib/chapter-embeds.test.ts`, `server/embeds.test.ts`, `e2e/music-and-video.spec.ts`.

**Design a cover in Canva (S1-E3-12; ADR 0009).** The new tab goes to Canva and back; our server holds the secrets:

```
Story settings › "Design it in Canva" (CanvaCoverLink, flags canva_covers and picture_uploads)
  → new tab /canva/start (CanvaStartPage, useCanvaStart) → PKCE verifier and state in sessionStorage
  → POST /api/canva/design (server/canva.ts; functions/api/canva/[[path]].ts)
      not connected: Canva's consent page → /canva/return?code → POST /api/canva/connect
        → tokens encrypted (server/canva/tokens.ts) → save_canva_connection() → canva_connections
      connected: a blank 1600 × 2560 design, correlation state = the story's ID → Canva's editor
  → Return → /canva/return?correlation_jwt (CanvaReturnPage, useCanvaReturn)
  → POST /api/canva/return: the token checked (server/canva/jwt.ts), the design exported as a PNG
  → uploadPicture() (picture check) → update_my_story(cover upload) → "Your Canva cover is saved"
Settings › Canva (CanvaSettingsSection) → POST /api/canva/disconnect → revoke, disconnect_canva()
```

While `CANVA` isn't "real", `server/canva/stub.ts` plays Canva with its own pages. Tests: `187` in `supabase/tests/database/`, `server/canva.test.ts`, `server/canva/canva-parts.test.ts`, `e2e/canva-covers.spec.ts`.

**Appeals (S1-E10-07).** On `/my-reports` each statement shows until when it can be appealed (six months, DSA art. 20(1)); `AppealSection` → `submit_appeal()`. Staff decide on `/staff/appeals` (`AppealsPage` → `admin_appeals_queue()`, `admin_decide_appeal()`); a moderator never decides an appeal on their own decision. Changing a decision restores the item and lifts the sanction; the person is notified (`appeal_decided`) either way.

**An appeal that came by email (S1-E10-30; DSA art. 20).** A banned person can't sign in, so they appeal by writing to the support mailbox. Support or a moderator opens the account (`/staff/users/<id>`, section "Appeal by email": `BanAppealPanel`, `RecordAppealForm`, `useBanAppeal`) and saves the day the email arrived and the person's words: `admin_ban_appeal()` says where it stands, `admin_record_appeal()` makes an ordinary row in `appeals` with `received_on` and `recorded_by_user_id`. The day the email arrived decides whether it is in time. The appeal is decided on `/staff/appeals` like every other one, by someone other than the first decider where there is one, and while it is open it holds the item it is about and the sign-in address (`banned_deletion_waits()`). `admin_decide_appeal()` then queues the answer through `queue_appeal_outcome()` (an `email_outbox` row with delivery `appeal_outcome`), and `server/notification-emails/appeal-outcome.ts` writes it: the decision, the reason and, when it stands, where else to complain; the subject names only the appeal. The same email goes to a person who appealed on the site and was banned afterwards. An account whose address is already deleted gets the answer by hand from the mailbox, and the queue says so. The staff log never holds the person's words. Tests: `639`, `BanAppealPanel.test.tsx`, `server/notification-emails.test.ts` and `e2e/banned-deletion.spec.ts`.

**Moderator mail (S1-E10-11).** `/moderator-mail` for members and `/staff/moderator-mail` for staff, `src/features/moderator-mail/`. One shared inbox; replies go out as "The moderation team"; internal notes stay with staff; a reply notifies the member (`moderator_mail_reply`). Since user stories bundle 10 (boards J22 to J24) the member pages open with `MailBreadcrumb` and list the threads as rows with a meta line (`MailThreadRows`: the state, the reference, the linked decision and `dayAndTime()`); a thread reads as blocks with the team's tinted; the staff pages stay plain. Since NEWLOOK-12b the member pages sit in Settings' frame under Privacy and safety (`MailFrame` on `SettingsSubPage`), each row has an Open button, and the form and the answer sit in one box.

**Support tickets (S1-E11-13; ADMIN-2h1).** `/support` for members (Settings links to it) and `/staff/support` for owner, admin and support, `src/features/support/`. Every request is a numbered ticket (`support_tickets`, `support_ticket_messages`, `support_ticket_events` for the history). Members read theirs only through `my_support_tickets()` and `my_support_ticket()` (no notes, no staff names); staff work through `admin_support_*` functions that log every view and change. A Contact us message is saved as a ticket by `server/contact.ts` through `submit_contact_ticket()`, signed with `SUPPORT_TICKET_SECRET`. Email in and out (ADMIN-2h2): a new in-app ticket and every staff answer queue a row in `support_ticket_emails` (triggers); `run-support-email-worker` wakes `/api/support-emails` (`server/support-emails.ts`), which claims them with the notification emails' worker key and sends them with `[#number]` in the subject and our Message-ID. Brevo's inbound parsing posts emails to `/api/support-inbound?key=…`, which signs each one for `receive_support_email()`: it threads by our Message-ID or the number (only for that ticket's person), reopens a waiting or closed ticket, or starts an email ticket. Views and timers (ADMIN-2h3a): the inbox's saved views are presets of its filters with counts from `admin_support_view_counts()`; each row's first-reply due time comes from `support_first_reply_due()` (working days, the `support_first_reply_target_working_days` setting); `auto-solve-support-tickets` (hourly) closes tickets left pending on the person for `support_auto_solve_days` and queues a polite `auto_solved` email. Canned replies (ADMIN-2h3b): `/staff/support/canned` (`CannedRepliesPage`) lists `support_canned_replies`, changed through `admin_save_canned_reply()` and `admin_delete_canned_reply()` (audit log with before and after words); on a ticket, `CannedReplyPicker` sits in `SupportReplyForm`'s `renderTools` and `lib/fillCannedReply.ts` fills `{{name}}` (the display name from `admin_support_ticket()`) and `{{number}}` in the ticket's language before the words go into the box. Merge and spam (ADMIN-2h4a): `TicketActionsPanel` calls `admin_merge_support_tickets()` (messages move, the merged ticket closes with `merged_into_ticket_id`, a `merged` email tells the person the new number, and `support_ticket_for_email()` follows the pointer) and `admin_mark_support_spam()` (Spam view only, waiting emails cancelled, answers refused by `refuse_reply_to_spam()`, later mail from the sender lands in Spam through `support_sender_is_spam()`). Reports, data requests and retention (ADMIN-2h4b): `TicketLinksPanel` on the ticket page calls `admin_convert_ticket_to_report()`, which saves a `public_notices` row linked to the ticket (`support_ticket_id`, and `support_ticket_number`, which outlives the ticket) and, when the address is one of ours, attaches it to the item's case through `attach_notice_to_case()`; and `admin_open_ticket_data_request()`, which calls `admin_open_data_request()` with the ticket's first day as the received date. `admin_ticket_links()` lists both. The nightly `purge-old-support-tickets` job (`purge_old_support_tickets()`) deletes tickets closed more than `support_ticket_keep_years` ago, and `export_support_tickets_of()` adds the person's tickets, without staff notes, to `export_tables_of()` (Download my data and the staff copy). The member's pages follow user stories bundle 10 (boards J15, J20, J21): `/support` lists the requests as rows with a meta line (the state from `lib/ticketStatusPill.ts`, "We answered" while the team wrote last, the number and `dayAndTime()` from `src/lib/dayAndTime.ts`) beside `ReportInsteadCard`; `/support/new` puts the warm 112 and Report note beside the form; one request reads as blocks (`TicketMessageList` with `layout="blocks"`, the team's tinted); each page opens with `SupportBreadcrumb`, built on the shared `src/components/ui/Breadcrumb.tsx`. Since NEWLOOK-12b (boards J15, J20, J21) the three pages sit in Settings' frame: `SupportFrame` puts them in `SettingsSubPage` (features/account: Settings' side menu, `SettingsSideMenu`, beside the breadcrumb and the page), `SettingsPageHead` (components/ui) draws the title row, the list is one box of rows with an Open button each, and the report and 112 notes are the shared `BoxNote`. Closed is the one final state since S1-E11-115: `TicketClosing` sends `status` and `closeReason` to `admin_update_support_ticket()`, which keeps `closed_at` and `close_reason`; a member's answer (`reply_my_support_ticket()`, `receive_support_email()`) opens the ticket again and clears both; `purge_old_support_tickets()` counts two years from `closed_at`. Database test 700.

**Rate limits (S1-E10-12).** `take_rate_limit(action)` counts `rate_limit_events` per account over the last hour, with a lower limit for an account under 24 hours old (setting `rate_limits`), and raises 54000 with the hint `wait_minutes:<n>`; every form that can hit a limit says how many minutes to wait. A new account's comment may hold one link (`refuse_new_account_links()`, hint `too_many_links`).

**Safety contacts, staff side (S1-E10-13b).** `/staff/safety-contacts` (`src/features/safety/`): support, admins and the owner confirm, change, add or remove contacts, each logged with before and after values; `create_monthly_safety_checks()` (pg_cron, the 1st of each month) opens a check per market that closes once every contact is confirmed; `SafetyContactWarningBanner` warns on every staff page while a contact is 45 days unchecked. The page reads `admin_safety_contact_list()`: the note, the confidence and who checked a contact are closed to members and visitors (S1-E10-35). The migration `s1_e10_37_safety_contacts_checked_again` holds the check of 24 December 2026: 9 corrected contacts, 4 new ones and the new dates. `content/safety-contacts.json` stays as the record of October. Database test 692.

**The accessibility statement and the no-cookie check (S1-E14-03).** `/legal/accessibility` is the fifth Legal centre document, reached from the footer's "Legal". `scripts/check-third-party.ts` (`npm run third-party:check`, after the build) fails on any web address in the bundle on a host nobody reviewed; `e2e/accessibility-statement.spec.ts` fails on any cookie or unreviewed storage key.

Tests: `164` to `169` in `supabase/tests/database/`, `server/picture-check/*.test.ts`, `e2e/picture-check.spec.ts`, `e2e/appeals-and-mail.spec.ts`, `e2e/safety-contacts-admin.spec.ts`, `e2e/accessibility-statement.spec.ts`.

## Writing to us (S1-E14-04)

```
footer "Contact us" · Settings › Legal · /legal/contact "Write to us" · "Ask a moderator to check it"
  │  /contact (router) → ContactPage (JoinBand, board J10) → ContactForm   src/features/contact/
  │     in the card under "Send a message", then ContactOtherWays (OtherWayWords, ContactBugRow);
  │     the topic, the message, the email (a visitor) or the account's email (signed in),
  │     the hidden honeypot field; checked with src/schemas/contact.ts
  │  useContactForm → api/contact.ts → POST /api/contact (JSON)
  ▼
functions/api/contact.ts (Cloudflare) · server/pages-functions-plugin.ts (locally)
  │  server/contact.ts handleContact(): the same zod schema → a filled honeypot gets a reference
  │  and nothing is sent → submit_contact_ticket() counts it (S1-E10-19: take_public_form_send(),
  │  by address and by connection from server/form-sender.ts) → past the limit: 429, nothing saved
  │  or sent → the ticket's number, or C-<year>-<4 digits> when nothing could be saved → two emails,
  │  the sender's only when the message was counted:
  │    staff: "[C-2026-0482] Account problem", the message, "@handle (user ID …)" or "not signed in",
  │           reply-to the sender
  │    sender: "We've received your message (C-2026-0482)", "we reply within one month"
  ▼
Brevo's HTTP API (BREVO_API_KEY, by hand) on Cloudflare · Mailpit (http://127.0.0.1:54324) locally
```

The message is kept as a support ticket (S1-E11-13); nothing is logged and the IP address is never stored. Abuse: the honeypot and the database's limit (S1-E10-19): `public_form_sends` holds one row per counted message, two keyed hashes and a time, emptied every night by `purge_public_form_sends()` (`docs/runbooks/contact-form.md`).

## Reporting without an account and removal orders (S1-E10-02)

```
footer "Report without an account" · /legal/contact "Report illegal content" / "Authorities: send a removal order"
  │  /report (router) → NoticePage → NoticeForm                            src/features/notices/
  │     the kind (the report reasons, or a removal order), the link, why, name and email
  │     (optional only for child sexual content), the good-faith box, the hidden honeypot;
  │     lib/noticeDraft.ts checks it; src/schemas/notice.ts is the shared contract
  │  useNoticeForm → api/notice.ts → POST /api/notice (JSON)
  ▼
functions/api/notice.ts (Cloudflare) · server/pages-functions-plugin.ts (locally)
  │  server/notice.ts handleNotice(): the schema → a notice that looks like a bot (honeypot or
  │  under 3 seconds) gets a made-up answer; an order never meets this check → signs the fields
  │  with NOTICE_SECRET → rpc submit_public_notice(payload, signature)
  ▼
submit_public_notice() (…_s1_e10_02_public_notices.sql)
  │  checks the signature against Vault's public_notice_secret → public_notices row with an
  │  N-000123 or TCO-0001 reference → item_for_public_address() matches /s/…, /s/…/<code>, /u/…
  │  → attach_notice_to_case(): opens or joins the item's case (an order: one hour from receipt)
  │  → an order logs on_call_alerts at once (the phone alert is S1-E10-09)
  │  → take_public_form_send() counts the typed address (S1-E10-19); past the limit the notice stays
  │  saved and receipt_allowed is false, so no receipt goes to that address
  ▼
server/notice.ts emails the acknowledgement (reference and time of receipt) and, for an order,
the support inbox. Staff: the case page's "From the public form" (admin_case_notices), the queue's
orders and "Notices to check by hand" (admin_on_call_alerts, admin_unmatched_notices,
admin_close_unmatched_notice). Deciding a case marks its notices decided for the decision email
(S1-E10-04). purge_old_public_notices() deletes closed notices after 3 years.
```

Set-up by hand: `docs/runbooks/notice-form.md`.

## Copied-work reports (S1-E10-08)

```
story page: the reader selects a passage, presses Report      src/features/reporting/
  │  ReportButton reads the selection (on pointer down too, a mouse press can clear it)
  │  ReportDialog → "Copied from a published work" → CopySourceFields: the selected passage
  │  and the published work's title, author, ISBN or link and matching passage, all optional
  │  api/reports.ts → rpc report_item(…, copy_details)            (the public form: /report sends
  │                                                                copySource, S1-E10-02)
  ▼
reports.copy_source_* and reported_passage (…_s1_e10_08_copied_work.sql)
  ▼
case page: CaseReports → CopiedWorkComparison (the source, the two passages side by side)
  │  AskForDetails → admin_request_report_details() → report_detail_requests
  │     the reporter: Settings → ReportQuestionsSection → my_report_detail_requests(),
  │     answer_report_detail_request()
  │  DecisionForm "Add a public note" (stories and chapters only) → admin_decide_case()
  │     → add_copied_work_note() → copied_work_notes
  ▼
story page: CopiedWorkNote ← story_has_copied_work_note()     src/features/reading/
```

## The helplines for the reader's country (S1-E10-13a)

```
ReportDialog or /legal/contact → <SafetyContactsBlock />                 src/features/safety/
  │  useVisitorCountry: profiles.country_code (signed in) or /api/signup-context (signed out)
  │  useSafetyContacts(country) → api/safetyContacts.ts → safety_contacts (read by everyone)
  │     no row → "Call your local emergency number", the ZZ directories (Child Helpline International,
  │     INHOPE) + rpc note_safety_contact_gap() for staff
  │     rows but no emergency number → "Call the local emergency number" stands first (S1-E10-24)
  │  CountryPicker: "Not your country?", the ten covered countries, Romania first
  ▼
content/safety-contacts.json (research G4) → scripts/build-safety-contacts-migration.ts
  → …_s1_e10_13a_safety_contacts_seed.sql (generated; never a number typed from memory)
```

## Staff roles (S1-E2-07a)

```
/staff/roles (StaffRolesPage, inside StaffLayout since S1-E11-01)        src/features/staff/
  │  GrantRoleForm → AccountPicker (S1-E11-01b): "Find the account" → useAccountSearch →
  │     api/accountSearch.ts → admin_find_accounts(text) (username start, pen name, whole email;
  │     the email masked; an email match logged) and admin_reveal_email(id) ("Show email", logged)
  │  useStaffRoles → api/staffRoles.ts
  │     admin_list_staff(), admin_grant_role(user ID) / admin_remove_role() / admin_set_permission()
  │     a refusal carries a HINT (no_such_account, reason_missing, last_owner, not_staff, own_role,
  │     owner_only_role, not_allowed, sign_in_again) → failureFromRefusal() → its own sentence
  ▼
…_s1_e2_07a_staff_roles.sql
  │  staff_may(area, access): the caller's role in staff_role_areas (architecture 1.8.3), plus the
  │  permission the row needs, AND is_staff_session() (any staff role until the Vault secret
  │  staff_email_domain is set; then only a Google Workspace sign-in, S1-E2-07b)
  │  every staff policy and admin_* function asks staff_may(); every change → log_staff_action()
  ▼
staff_roles, staff_permissions, audit_log; account_state() answers staff_account for staff
```

On production, the first owner is made once with `bootstrap_first_owner()` from the SQL editor (it can't be called through the API). Staging and local databases don't need it: the seed's `owner` persona already holds the owner role, so the function refuses there. On staging, personal staff accounts (Robert's own, with the owner role, included) get their role from the `owner` persona at /staff/roles.

## Staff accounts on the staff domain (S1-E2-07c)

```
/staff/… signed out → StaffLayout keeps the address (rememberStaffReturn) and goes to
/staff/sign-in (staff/components/signIn/StaffSignInPage, board S13, NEWLOOK-14)
  → "Continue with Google" → startSocialLogIn('google', 'staff')
/auth/social-return (SocialReturnPage) → api/socialReturn.ts                src/features/auth/
  │  case 3c: api/staffSignIn.ts → finish_staff_sign_in(): on the first Google sign-in with a
  │     Workspace account of the staff domain it makes the profile (<first name> + the setting
  │     staff_handle_suffix, no year of birth, is_staff_account) → the kept address, or /staff
  │  case 3d (mode=staff, not staff): signed out, nothing kept → /staff/sign-in?account=not-staff
  │  a signed-in member at /staff still sees StaffAccessRefused
  │  the sign-up form asks is_staff_email() first and says "sign in on the admin site"
  ▼
…_s1_e2_07c_staff_accounts.sql
  │  handle_new_auth_user(): a staff address can't sign up with a password or a link
  │  is_staff(), staff_may(): a staff-domain account views staff_default_view_areas() only
  │  account_state() → staff_account (read-only on the main site), report_item() refuses staff,
  │  can_message() refuses a staff recipient, check_handle() refuses the staff ending
```

The domain lives only in the Vault secret `staff_email_domain` (ADR 0015); with no secret set, nothing here changes anything.

## Usernames and pen names (S1-E2-04)

```
/setup (SetupPage, SetupForm) or /settings (SettingsPage, AccountNamesSection)   src/features/account/
  │  typing: HandleField → useHandleCheck
  │     1. lib/nameRules.ts answers length, spaces and invisible characters at once
  │     2. after a short pause: api/accountNames.ts → check_handle(candidate)
  │  saving: useNamesForm → useMyNames → set_my_handle() / set_my_pen_name()
  ▼
check_handle() / set_my_handle()                     …_s1_e2_04_handles.sql
  │  has_invisible_characters() → name_word_check():
  │     name_matching_words() folds case, accents, look-alikes (confusable_characters, Unicode
  │     TR39) and digits (0 → o), then name_reserved_reason() (reserved_names + the brand words
  │     in settings) and name_has_listed_word() (username_word_lists), unless a moderator approved
  │     the exact name (username_approvals)
  │  username_skeleton(): another name that looks the same is "taken" (unique index)
  │  30 days between changes (settings); the old name → log_account_change() → audit_log
  ▼
profiles.handle (+ handle_slug, handle_skeleton by trigger), profiles.pen_name
```

The word lists start in `content/username-word-lists/` and reach the database through `scripts/build-word-list-migration.ts`; the look-alike table through `scripts/build-confusables-migration.ts`. A moderator approves a false hit with `admin_approve_username()` (its button arrives with S1-E11-02).

## Creating a story (S1-E3-01)

```
/write (YourWritingPage) → "New story"    → /write/new (NewStoryPage)      src/features/writing/
/write → "View 72 comments" → /write/comments (ChapterCommentsPage, GAPS-5)   useMyChapterComments → my_chapter_comments()
  │  board D01 (user story 5.1): "Story Atlas" (/plan) beside "New story"; the total beside
  │     "Latest comments" and each story's "last updated" come from lib/dashboardChapters.ts;
  │     two adverts, PageAdSlot pageKey="write" (slots write_wide and write_lower)
  │  board D04 (user story 5.4, NEWLOOK-7a): no live story → WriteEmptyState ("Nothing written
  │     yet", New story, "Plan before you write" → /plan, "Join a class" → /class, the empty
  │     box, FirstStoryGuides: three guide cards staff picked for the Write page, GUIDES-6,
  │     and FirstReaderSteps in the side column);
  │     figures only once a chapter is out (WriterDashboardTop hasChapterOut)
  │  the simplified look (CALM-7c): the figures on one glass Hero, each story a hairline row
  │     with one meta line (lib/writerStoryFacts.ts), quiet buttons, "Continue draft" the main one
  │  the choices: useStoryFormOptions → every language (lib/world-languages.ts, S1-E3-01)
  │     and useStoryCategories → api/stories.ts → categories
  │  typing (NEWLOOK-7a, boards D16, D02, D17): NewStoryStepBar over one step at a time,
  │     NewStoryCategoryStep (CategoryPickCards, LanguagePicker), NewStoryBasicsStep (TagInput
  │     merges look-alikes with lib/tags.ts, the same rule as the database's normalise_tag()),
  │     CoverSection (DrawnCoverPicker, CoverColourSwatches); NewStoryPreview draws the card live
  │     (lib/newStoryPreviewFacts.ts) and NewStoryFormFoot holds Next, Back and Create
  │  saving: useNewStoryForm → src/schemas/story.ts (zod) → api/stories.ts → create_story()
  ▼
create_story(title, blurb, language_code, category_slug, tag_names, cover)   …_s1_e3_01_stories.sql
  │  is_active_member() (the account gate: a read-only account gets {outcome: not_active})
  │  is_story_language_code() (any ISO 639-3 language, S1-E3-01, RTL-2), categories, check_story_cover()
  │  story_slug_for(): the public address, never the user ID
  │  set_story_tags(): normalise_tag(), reuse or add a tags row, at most 10 (trigger)
  ▼
stories (user_id = auth.uid(), cover_kind and the drawn cover's design and colours), story_tags
  │  the writer reads them back through stories_select_own and story_tags_select_own
  ▼
/write lists them (useMyStories); readers see nothing until publish_chapter() (S1-E3-03) sets
first_published_at and get_story_page() (S1-E3-05) serves the public page (ADR 0004).
```

**Automatic covers (S1-E3-13):** the form makes the story's ID (`crypto.randomUUID()`) and hands it to `create_story()`, so `automaticCoverFor(storyId)` can draw the design the story will get before it exists ("Right now: Sky, picked for you automatically"). Nothing is stored for an automatic cover: every screen calls `resolveCoverChoice()` (a drawn choice, else the ID's design), and rows of cards call `designsForRow()` so two neighbours never share a design while a chosen design is never moved.

## Story settings, deletion and the story page (S1-E3-05)

```
/write → "Story settings" → /write/s/<slug>/settings (StorySettingsPage)     src/features/writing/
  │  the same sections as the new story form, filled from the story (useStorySettingsForm),
  │  plus StoryStatusSection (Ongoing | Completed, the comments switch, Pause new comments: CALM-8)
  │  saving: storySettingsSchema (zod) → api/stories.ts → update_my_story(slug, changes)
  │  SaveBar (G9d): stays at the foot of the window, says "You have unsaved changes" while
  │  isDirty, and Cancel puts the last saved answers back (useStorySettingsForm.discard);
  │  StorySettingsSide beside the boxes: the menu and a small live preview
  │  DeleteStoryControl: Delete story → DeleteStoryDialog (type the title) → delete_my_story(slug); Undo → restore_my_story(slug)
  ▼
update_my_story(): is_active_member(), my_live_story_id() (the caller's own live story),
  check_story_basics() (shared with create_story()), check_story_cover(), set_story_tags();
  the slug never changes          (built in s1_e3_05; later migrations replaced it: the live
                                   version is in supabase/schema.sql)
delete_my_story(): deleted_at = now(); restore within content_purge_days (30);
  purge_deleted_stories() runs nightly (pg_cron) and skips content_is_held_for_moderation()
  ▼
/s/<slug> (StoryPage, src/features/reading/) → useStoryPage → get_story_page(slug)
  │  null unless: not deleted, first_published_at set (or the caller owns it) and
  │  not is_moderated_away('story', id) (Lane C's contract) and rating_allows(rating) (S1-E3-06)
  ▼
StoryHero, the lilac band (S1-E20-13): the cover, the title, the writer, two lines of facts
(StoryFactsLine: the category as a link, the state, "Updates on Fridays" from lib/updateRhythm.ts
and the rating with its (i); then the chapters, words, reads, likes and "In 21 libraries", which
get_story_page() counts with story_library_total()), Read in and the blurb. StoryHeroActions comes
before the blurb on a phone: a reader's place "Chapter 14 · 93% read · 1 min left" with the main
button, then Add to library, Follow story, Like and Thank, then StorySmallLinks (Share, Report, Block);
then two columns. StoryMainColumn: StoryChapters → StoryChapterList (a reader with a place sees the
first two, the last three and their own chapter, anyone else the first eight; the rest are folded
but stay in the HTML, lib/chapterFolding.ts; StoryChapterRow draws each row with its words, and its
tick, percentage or New), StoryWorldLinks (what the writer shares from the Story Atlas) or a
classic's ClassicEditions, RankBadges beside StoryTagChips, StoryMoreLinks and the one advert in
StoryAdSlot. StorySideColumn: the writer's box, then StoryLabels, the one box of facts ("First
published" is a classic's first_published_year, copied from classic_works by a trigger, or the year
of first_published_at). On a classic the facts come first, with EditionFactRows, the source and the
license (ClassicCredit) and the tags inside, then ClassicAuthorCard;
the words (V85) are the published text's, chapters.published_word_count, set by every publish and by
the classics loader, read through get_story_page()'s chapter list and written by lib/storyWords.ts
("2,140 words", "2.140 de cuvinte"); the reader's bar and the Next line at a chapter's end take the
same counts, so they need no extra request;
the Report link is Lane C's shared
<ReportButton itemType="story"> → report_item('story', id), S1-E10-01)
```

Tests: `supabase/tests/database/103-story-settings.test.sql`, `e2e/story-settings.spec.ts`.

## Ratings and labels (S1-E3-06)

```
/write/new and /write/s/<slug>/settings → StoryLabelsSection                  src/features/writing/
  │  LabelCheckbox (Fan fiction, Parody, Deals with abuse or coercion), the content note,
  │  the Rating track with its "i", "Did you use AI?"
  │  checked by storyLabelsSchema (src/schemas/story.ts): a rating and an AI answer are required;
  │  abuse or coercion needs 16+ or 18+ and a content note (17 Oct 2026)
  ▼
create_story(…, labels) / update_my_story(slug, {labels}) → check_story_labels()
                                                        …_s1_e3_06_ratings_and_labels.sql
  stories.rating, is_fan_fiction, is_parody, deals_with_abuse_or_coercion, content_note,
  ai_disclosure, ai_undisclosed_labelled_at (staff only)
  ▼
get_story_page(slug): readers get null unless rating_allows(rating) (the owner is exempt)
  rating_allows(): age_band() from the date of birth; 18+ needs the full date, no check that says
  less or failed and, where the law asks for one (adult_check_needed_here(): the account or the
  connection in age_check_countries), the "18 or over" result (S1-E10-16); a visitor counts as
  under 16 (L14). In one of our apps (the header "x-client-app: yes", is_app_request(), S1-E5-53)
  18+ is closed for everyone but the writer; that is a rule of the app stores for the apps' first
  version, not the protection of under-18s, which is the age rule above (rating_allows_by_age())
  ▼
the story page's fact chips and at-a-glance numbers (NEWLOOK-5a), and StoryLabels
adds the Rating and AI use rows, Fan fiction and Parody when they are ticked, and the content note
Staff: admin_raise_story_rating() (never lowers; audit_log; a 'statement_of_reasons_needed'
  job for S1-E10-04) and admin_set_ai_undisclosed_label() (after confirmed reports, Q24);
  the staff screen is S1-E11-08. The jobs table (platform) is the queue other stories read.
```

Tests: `supabase/tests/database/104-ratings-and-labels.test.sql`, `e2e/ratings.spec.ts`.

## The chapter editor and the autosave (S1-E3-02a)

```
"Create and write chapter one" (useNewStoryForm) or "Write chapter one" (NewChapterButton)
  → create_chapter(story_slug) → {ok, code}              …_s1_e3_02a_chapters.sql
  ▼
/write/s/<slug>/c/<code> (ChapterEditorPage)                           src/features/writing/
  │  useChapterDraft → the chapters table (chapters_select_own: the owner only)
  │  useChapterEditor → TipTap with chapterEditorExtensions (only the allowed formatting);
  │    the stored Markdown becomes a document (lib/chapterMarkdown.ts) and back on every save;
  │    lib/chapterMarks.ts writes the bold and italic so that no reader sees asterisks (S1-E3-17;
  │    cases shared with the apps in contracts/rule-cases/chapter-marks.json)
  │  EditorBar (board D05, NEWLOOK-7b): Back with the story's title, "Chapter 4 · Draft · Saved"
  │    (SaveWord), the Layout, Focus mode, Compare versions after a conflict, Preview, Schedule
  │    and Publish chapter (a Sheet)
  │  EditorToolbar (role=toolbar, one tab stop, aria-keyshortcuts) in EditorToolbarDock (at the
  │    bottom over the keyboard below 1024 px, useKeyboardInset): the "+" InsertMenu (picture,
  │    video link, scene break, drawing, music), the Poem button; LinkDialog (Ctrl+K)
  │  EditorPaper: the white paper, the toolbar across its top from 1024 px, the title, the text,
  │    the words, the minutes and the typeface at its foot
  │  useAutosave: half a second after typing stops, every 10 s while a save is owed, and on blur
  │    → chapterDraftSchema (src/schemas/chapter.ts: no HTML, safe links, ş/ţ corrected)
  │    → api/chapters.ts → save_chapter_draft(code, title, body, expected_version)
  │  SaveStatus (role=status, hidden unless the writer must act: conflict, refused save with
  │    Retry, a rule broken, an account that can't save); EditorChaptersColumn on the left
  │    (WritingChapterList, Add chapter, the Today box from writing_days) and EditorSettingsColumn
  │    on the right from 1024 px (Chapter settings: the title in step with the paper's, Kind,
  │    EditorCommentsSwitch → setMyStoryCommentsOn() → update_my_story({comments_enabled}) for
  │    the whole story, the rating; readers waiting, the folded ChapterPlanPanel; the plan is a
  │    Sheet below)
  ▼
save_chapter_draft(): is_active_member(), the caller's own live chapter (locked), a stale
  expected_version → {status: conflict} (S1-E3-02b shows it), check_chapter_text() (the same
  rules again), count_words(); the draft_version moves on
delete_my_story() / restore_my_story() now take the chapters along
```

Offline, paste and conflicts (S1-E3-02b):

```
every edit → useDeviceKeep: half a second later the title and text go to IndexedDB
  (lib/draftStore.ts, key: the chapter code, with the version they are based on)
offline (useOnlineStatus, S1-E1-05) → nothing is sent; the save words say the words are kept
back online, or the editor opens with a device copy → that copy is sent at once
the server has the text → the device copy is forgotten
a conflict → "Keep this version" (save over the server's version) or "Compare versions"
  (CompareVersionsDialog: both side by side; "Keep this one" on the other loads it)
  either way useConflictChoices first calls keep_unpicked_chapter_version() (S1-E3-16): the version
  that loses goes in History, whatever the 10 minutes say; if that fails, nothing changes
History (NEWLOOK-7b, board D20) → the bar's History button → useEditorHistory saves first, then
  useChapterHistory reads my_chapter_versions() (the writer's own, 90 days) and the chosen
  chapter_revisions row; ChapterHistoryView draws the versions, the word compare
  (lib/wordDiff.ts) and the box; Restore → restore_chapter_version() keeps the draft as an
  autosave and puts the version back; the trigger keep_chapter_autosave() keeps a version at
  most every 10 minutes of the writer's own saves; both go through keep_chapter_words(), which
  never keeps the same words twice; purge_old_chapter_autosaves() nightly
  a recipe or a how-to guide (S1-E3-18): every version also keeps the boxes
  (chapter_revisions.layout_fields, only when boxes_of_layout() says they belong to the layout);
  Restore puts words and boxes back through checked_layout_fields(), without a photo deleted
  since then (boxes_without_lost_pictures(), body_without_lost_pictures()); a version without
  boxes answers no_boxes, and the box says so before (lib/versionBoxes.ts). These editors have no
  formatting bar, so BoxesToolbar holds the History button alone
a poem's "This poem" box (NEWLOOK-7b, board D15) → PoemPanel → usePoemSettings →
  set_chapter_line_numbers() (chapters.show_line_numbers: get_chapter() answers it and the
  reader's poemStanzas numbers every fifth line only then; the editor's poemLineNumbers()
  decorations always show them) and set_chapter_rating() (chapters.own_rating, never below the
  book's; chapter_is_readable() checks it per poem)
paste → TipTap's transformPastedHTML → lib/pasteCleaning.ts (Word lists, Docs wrappers,
  headings snapped, scripts and pictures out; in a Poem chapter each line's leading tabs and
  em spaces become indent steps through lib/leadingIndent.ts) → the editor's schema → Markdown
  on save
```

Publishing (S1-E3-03):

```
PublishPanel (in a Sheet from the editor's bar, board D05) ← useChapterPublishing (keeps the
  status after each action and refreshes the chapter list)
  │  "Publish chapter" / "Schedule chapter" / "Update chapter": the autosave saves first
  │    (saveNow, isAllSaved) so what goes live is what is on screen (Q10)
  │  the date and time are on the writer's own clock → src/lib/local-time.ts → an instant (CALM-8b)
  │  Preview → ChapterPreviewDialog → ChapterText (src/features/reading/, the reader's renderer)
  ▼
publish_chapter() / schedule_chapter() / cancel_schedule() / update_published_chapter() /
unpublish_chapter()                                           …_s1_e3_03_publish.sql
  chapter_publish_now(): draft → published copy, dates, story stamps, a revision,
  a 'chapter_published' job (IDs only; S1-E7-01 reads it)
publish_due_chapters(): pg_cron every minute (docs/runbooks/scheduled-jobs.md)
chapter_is_readable(id): published, not deleted, not moderated away (S1-E4-01a, S1-E6-01)
get_story_page(): public while story_has_readable_chapter(); 'chapters' from story_page_chapters()
  → StoryChapterList on /s/<slug>
```

The last chapter (CALM-6; Robert's decision card "A switch when publishing", 20 Nov 2026):

```
PublishPanel → LastChapterSwitch "This is the last chapter" (a draft, a scheduled chapter, the
  │  latest published one); "Chapter 14 is marked as the last…" above the button; "Publish chapter 15"
  ▼
useChapterPublishing → api/lastChapter.ts: my_chapter_last_state() (what the panel shows),
  publish_chapter(code, as_last), schedule_chapter(code, at, as_last), set_chapter_last(code, on)
  ▼                                                     …_calm6_last_chapter.sql
chapters.is_last (one live mark per story, index chapters_one_last_per_story)
chapter_publish_now(): a marked chapter going out turns the story Completed (publish_due_chapters too)
check_last_chapter_mark(): the mark comes off, and the story is Ongoing again, after unpublish,
  cancel, delete, or a chapter published, scheduled, moved or restored after it
update_my_story(): Ongoing clears the mark; Completed by hand marks nothing
story_last_chapter_number() → last_chapter_number in get_chapter(), get_story_page(),
  latest_place_json() and my_library(); next_chapter_json() → next_chapter
  ▼
src/features/reading/lib/chapterPlace.ts: "Chapter 14 of 15" only while a chapter is marked,
  else "Chapter 14"; "Next chapter Thursday" / "Last chapter Thursday" (chapterDayWording() in
  src/lib/local-time.ts, the reader's own calendar) in ChapterEnd, StoryChapterList
```

Tests: `supabase/tests/database/392-last-chapter.test.sql`, `src/features/writing/components/PublishPanel.test.tsx`, `src/lib/local-time.test.ts`, `e2e/last-chapter.spec.ts`.

Managing chapters (S1-E3-04), at `/write/s/<slug>/chapters` ("Manage chapters" on a story card, or the story in the editor's breadcrumb):

```
ManageChaptersPage (board D03 of the new look, NEWLOOK-7a: the story's title, the lead line
  │                  "Ongoing · Young Adult · 2 chapters out, chapter 3 in draft" from lib/chapterStats.ts,
  │                  New chapter, Download, Story settings and Open the plan)
  │  → ChapterList (more than 10 chapters: the newest 6, then "Show chapters 1 to N")
  │    → SortableChapterList (dnd-kit: mouse and touch drag the whole row; the click a drop
  │                           lands on the title is dropped, lib/blockClickAfterDrag.ts)
  │      → ManagedChapterRow (drag mark, number, the title over a MetaLine from
  │        lib/chapterListText.ts, "64 reads · 18 likes · 9 notes" from useWriterDashboard)
  │        → ChapterRowActions (Earlier, Later, then MoreMenu: Rename, Preview, Schedule,
  │          Unpublish or Publish again, Copy link, Delete; Earlier and Later move into More
  │          under 600 px)
  │  → RecentlyDeletedChapters (Restore, days left), DeleteChapterDialog (asks first)
  │  → ChaptersSide (from 1200 px: "N readers waiting" once 5 or more, and The plan)
  │  → MoveChapterDialog: a move that gives a published chapter a new number asks first
  │    (lib/chapterMoves.ts decides; drafts and scheduled chapters move straight away; G9d)
  ▼
useManageChapters (the list from api/manageChapters.ts; a new order shows at once)
  ▼
move_chapter() / set_chapter_order() / rename_chapter() / delete_chapter() /
restore_chapter() (+ publish_chapter(), unpublish_chapter())  …_s1_e3_04_manage_chapters.sql
  renumber_story_chapters(): 1, 2, 3… with no gaps
purge_deleted_chapters(): pg_cron 03:29, 30 days after a delete (docs/runbooks/scheduled-jobs.md)
```

"Was chapter 13" (GAPS-11): every reorder writes one `chapter_moves` row per chapter whose number changed (`record_chapter_moves()`, called by `move_chapter()` and `set_chapter_order()`, which now also takes the dragged chapter's code), with `was_picked` true for the chapter the writer moved. `chapter_move_notes(slug)` answers, for the writer's own story, each chapter whose number differs from the one it had before its first move in the last 7 days; `fetchStoryChapters()` reads it beside the list and `chapterMovedNote()` (`lib/chapterListText.ts`) writes "Moved here from chapter 14" or "Was chapter 13" under the row's meta line. A chapter put back shows nothing; deleting or restoring another chapter is not a move. Only the writer reads the table (`chapter_moves_select_own`); rows go after 90 days, beyond a story's newest 2,000, and with their chapter. Tests: `supabase/tests/database/332-chapter-moves.test.sql`, `src/features/writing/lib/chapterListText.test.ts`, `e2e/manage-chapters.spec.ts`.

Stored format and why: ADR 0005. Tests: `supabase/tests/database/110-chapters.test.sql`, `111-save-chapter-draft.test.sql`, `src/features/writing/lib/chapterMarkdown.test.ts`, `src/schemas/chapter.test.ts`, `src/features/writing/hooks/useAutosave.test.tsx`, `lib/draftStore.test.ts`, `lib/pasteCleaning.test.ts` (Word, Google Docs and hostile fixtures in `src/test/fixtures/paste/`), `e2e/chapter-editor.spec.ts`, `e2e/chapter-editor-offline.spec.ts`; publishing: `112-publish.test.sql`, `113-schedule.test.sql`, `src/lib/romania-time.test.ts`, `ChapterText.test.tsx`, `e2e/publish.spec.ts`; managing: `114-manage-chapters.test.sql`, `src/features/writing/lib/chapterListText.test.ts`, `e2e/manage-chapters.spec.ts`.

The covers bucket and the `picture_uploads` flag (off) are the contract for uploaded covers (`…_s1_e3_01_covers_bucket.sql`); the upload screen is its own story once the picture check (S1-E10-05) exists. `is_moderated_away()` is a stub for Lane C's moderation (shared contract). Tests: `supabase/tests/database/100` to `102`, `e2e/create-story.spec.ts`.

## Reading a chapter (S1-E4-01a)

`/s/<story>/<chapter>`, from a chapter title on the story page, Previous and Next, or a shared link:

```
ChapterReaderPage → useChapter → api/chapter.ts → get_chapter(story_slug, chapter_code)
  │                    reader_visible_story(): live, not moderated away, rating_allows(), not blocked
  │                    chapter_is_readable(): published, not deleted, not moderated away
  │  ChapterReading (CALM-5): the screen once the chapter may be read
  │  ChapterBar (Back to the story, the title, "Chapter n of N · 3 min left", Contents, Aa, Next chapter)
  │  ReadingPaper (the sheet of paper; full width on phones) → ChapterReaderHeader (H1 in Literata)
  │     → ChapterText (the Markdown as HTML, 20 px, 17 px on phones) → ChapterEnd
  │  ChapterNavigation (Previous, the dots, Next) → ChapterEndAbout (WIDE-4: About this story,
  │     the story and the writer with Follow, fetched when near) → the 728 × 90 advert → ChapterComments
  │     (these and About this story wait one frame, useAfterFirstPaint, so the text paints first;
  │      the copy notice and the "Share quote" watcher listen from the first paint; the navigation,
  │      About this story, the rows after the latest chapter and the comments come in one lazily
  │      loaded file, TheRestUnderThePaper.tsx, to keep the reader in its script budget)
  │  ReaderRow (NEWLOOK-5b, boards B02/B03/B18, .tmc-reader-row): from 1024 px a grid of the
  │   text column (at most 720 px) and the 160 × 600 rails (RailAd once AdSense is live,
  │   reader_rail_ad(); the right one from 1024 px, both from 1280 px)
  │  ReaderSideColumn from 1024 px, only while a panel is open: Contents, Characters or the
  │   paragraph's notes, 360 px in the right rail's place; below 1024 px they open in ReaderSheet
  │  (WIDE-1: "Side panel when a chapter opens" Hidden in Settings › Reading turns the column
  │   off: Contents and Characters open under the bar, .tmc-reader-popover)
  ▼
useRecordRead → record_chapter_read(): +1 on today's chapter_reads total, once per tab
```

Speed (S1-E4-01b): the route's loader in `src/app/router.tsx` calls `prefetchChapter()` (`api/chapterPrefetch.ts`) the moment the address matches, so the Supabase library, the session and `get_chapter()` load while the reader's code downloads; `get_chapter()` itself goes out at once, before the Supabase library has even loaded (`api/chapterEarlyRead.ts` sends the same request with the stored session's token, or the anon key for a visitor, and steps aside for the library when the session is unreadable or about to end, or the request fails; reader speed, 27 Nov 2026); `useChapter` takes that answer, and when it has already arrived by the reader's first draw it shows it in that draw (`peekAnsweredChapter`). `useSession` starts from the session stored in this browser (`src/lib/storedSessionUser.ts`) instead of waiting for Supabase's first Auth event, so the chapter query isn't held back by it (reader speed, 23 Nov 2026). The loader also calls `holdForReader()` (`src/lib/readerFirst.ts`): every other request through the shared Supabase client (`src/lib/supabase.ts`) waits until the reader has painted its first paragraph and calls `releaseForReader()` (at most 1.5 s), so the shell's own questions don't redraw the page while the chapter is drawn; `ChapterText` draws the first 12 blocks first and the rest one frame later (`lib/firstScreenful.ts`), and reads the Markdown again only when the text changes (reader speed check, 25 Nov 2026). Every page except the 404 page is loaded only when opened (`lazyPage()` in the router, QA-6), so the first download is the frame alone; `npm run bundle:check` (`scripts/check-bundle-size.ts`, in CI after the build) fails when that download or the reader's grows past its budget. The banner slot, `ChapterBannerSlot`, comes after the `<article>` and shows nothing until `pick_banner()` (S1-E12-01; `hooks/useChapterBanner.ts`).

Copying (S1-E4-06a): the text sits in `ProtectedChapterText`, which cancels `contextmenu`, `copy`, `cut` and `dragstart` on the chapter text only (no `user-select: none`, so selecting, find and screen readers still work); `CopyNotice` under the chapter says it makes copying harder and can't stop screenshots (Q9), and `copyWording.test.ts` keeps "can't be copied" out of every locale file. The Publish panel tells the writer the same (`publish.webReadingNote`). A public-domain classic (`chapter.story.isClassic`, from the writer row's `classic_author`) passes `allowCopy`, so it copies freely and shows no copy notice (CLASSIC-COPY, Robert, 28 Nov 2026).

Tests: `140-get-chapter.test.sql`, `141-chapter-reads.test.sql`, `hooks/useRecordRead.test.tsx`, `hooks/useReadingProgress.test.ts`, `components/ChapterReaderPage.test.tsx` (the banner's place), `lib/chapterDots.test.ts`, `e2e/chapter-reader.spec.ts`, `e2e/reader-performance.spec.ts` (2 seconds on a throttled phone, the script budget, 200% zoom), `components/ProtectedChapterText.test.tsx`, `copyWording.test.ts`, `e2e/copy-protection.spec.ts`.

## A shared link, before and after it opens (S1-E4-04)

Someone pastes `/s/<story>/<chapter>` into WhatsApp. Two things read it:

```
1. The app's preview robot (no JavaScript):
   GET /s/…  → functions/s/[[path]].ts (Cloudflare; server/pages-functions-plugin.ts locally)
     → server/link-preview.ts: index.html + get_link_preview() with the anon key
     → <title> "Chapter · Story by Writer, translated by Translator" (src/lib/workCredit.ts),
       og:title "Story · Chapter", og:description "de <pen name> · <category> · <blurb>",
       keywords (category and tags), canonical,
       og:image /link-previews/<cover colour>.png (scripts/make-link-preview-images.ts),
       noindex on chapters, JSON-LD with genre and keywords on story pages (Q36); every rating
       the same, 18+ adds "For mature readers", 16+ and 18+ never share text (S1-E11-36)
     → a public story page (CALM-9s) also gets the story statement from src/lib/story-statement.ts
       ("Read for free <Title>, a <genre> <type> by <writer>, on <site>." + the blurb) as its
       description and og:description, the title "<Title> by <writer>, <genre>, <site>", JSON-LD
       Book (CreativeWork for poems and essays) plus a BreadcrumbList, hreflang per edition, and
       the same words as visible text in the page before the app starts. The words are in
       the language the link asks for (`?lang=sv`), else the story's own, else English
       (`previewLanguageFor()`, server/preview-language.ts, S1-E18-35), with the book's own title
       and blurb marked lang="<its language>" (wordsLanguageOf(), server/link-preview.ts).
       Unlisted and app-only
       stories get noindex, no statement and no sitemap row. A story hidden in some countries
       keeps its book page, statement and sitemap row, but its chapters are noindex and never in
       the sitemap, a classic's included (COUNTRY-2, migration 20270205100823).
2. The visitor's browser: the same page, then the app starts as usual:
   StoryPage and ChapterReaderPage → useStoryStatement → get_link_preview() → the footer's
       about column becomes StoryFooterAbout (FooterAboutContext in AppLayout), the same
       statement with the title in <cite> and the writer linked to /u/<handle>
   ChapterReaderPage → get_chapter() → is_teaser? → TeaserPage
       TeaserStoryCard (get_story_page()) · the teaser (teaser_of(): whole paragraphs up to
       40 words and at most half the chapter, cut in the database; TRIAL-WALL) · SignUpPrompt · CopyNotice
     → adult_gate (16+ or 18+, S1-E10-15)? → AdultQuestionNotice. visitor_adult_gate() decides:
       'answer' (any 16+ work, an Adult classic): a yes and a no; the yes stays in this browser
       (src/lib/visitorAdult.ts), every request then carries X-Visitor-Adult: yes,
       visitor_said_adult() reads it and the text comes (a classic whole, else the teaser).
       'log_in' (a member's Adult work): log in or join free. 'check_log_in' (an Adult classic in
       age_check_countries): the same, because the age check needs an account.
       Passages, link previews, pictures and quotes ask the same function. Tests: 602, 396
     → nothing (a 16+ story)? → useStoryPreview → get_link_preview() → NoPreviewNotice
   StoryPage and ChapterReaderPage → mature_gate (MATURE-1) set? → MatureGate, a modal <dialog>
       over the frosted page: 'answer' → confirm_mature_content() for a member, or
       src/lib/visitorMature.ts (X-Visitor-Mature: yes, read by visitor_said_mature()) for a
       visitor; 'age_check' → StartAgeCheckButton (Didit); 'log_in' → Log in or Join free.
       mature_gate_for() decides; get_chapter() sends no text while it is set
     → historical_document set (HISTDOC-1, board B25)? → the same MatureGate says "A historical
       document", the work's line on what it argues for and Terms s16, with "I understand and
       accept, open it": confirm_historical_document() keeps one acceptance per account per
       wording version (historical_document_acceptances, no work named), a visitor's lives in
       src/lib/visitorHistorical.ts (X-Visitor-Historical). In the reader, HistoricalContextNote
       opens chapter 1 and HistoricalSideNote takes the left rail on every chapter (both lazy)
```

An 18+ story's page opens for visitors (visitor_may_open_rating() in
reader_visible_story_anywhere() and get_story_page()); lists keep leaving 18+ out for them, and a
signed-in member's own age still decides (rating_allows()).

Tests: `142-teaser.test.sql`, `395-story-footer-seo.test.sql`, `396-mature-visitor-confirm.test.sql`,
`server/link-preview.test.ts`, `src/lib/story-statement.test.ts`, `src/lib/visitorAdult.test.ts`,
`e2e/teaser.spec.ts`, `537-mature1-mature-content-gate.test.sql`,
`src/features/reading/components/MatureGate.test.tsx`.

## A writer's profile, blocks and follows (S1-E5-05, S1-E6-05)

`/u/<username>`, from "See profile" on a story page, a follower's name, or Settings' "See your profile":

```
WriterProfilePage → useWriterProfile → api/writerProfile.ts → get_writer_profile(handle)
  │                  profile_for_handle(): live, look-alike letters match (username_skeleton())
  │                  null when unknown, moderated away, or this person blocks the reader
  │                  profile_story_cards(): published, not moderated, rating_allows()
  │  ProfileBand (board C04, NEWLOOK-6: ProfileAvatar, the rank and badge marks, the name, the
  │     headline, "1,284 followers · 7 stories · 43 chapters") with ProfileBandActions:
  │     FollowButton → useFollow → writer_follow_state() / follow_writer(handle, should_follow),
  │     Message, Share, ReportButton (profile, by username) · BlockDialog → set_block()
  │  ProfileTabs: Overview, Stories (/u/<username>/stories), Lists and bookshelves
  │  ProfileStories (three covers and the reading lists box), ProfileRecentPosts
  ▼  ProfileStats ("In numbers"; "See who follows you" → FollowersDialog → my_followers()),
     ProfileLevelsBox (profile_rank(), profile_reader_level())
```

Blocks: `blocks` (the blocker's own rows only) and `is_blocked_with()`, which replaced Lane A's stub, so `get_chapter()`, `record_chapter_read()`, `get_story_page()`, the profile and the follow functions all respect a block in both directions. A block ends follows both ways; the blocked person sees "This profile isn't available", never "you are blocked". Follows: `follows_users` and `follows_stories`, written only through `follow_writer()` and `follow_story()` (account gate; a blocked pair silently stays "not following"); the count is public, the list is the writer's only (Q50). The story page shows `FollowButton` twice: on the writer card and as "Follow story" under the title. Settings › "Headline and bio" saves the headline and website with `set_my_headline_and_website()` (C04: one line of at most 80 characters under the name, and an http or https address shown by its host (`lib/websiteHost.ts`) as a `rel="nofollow ugc noopener"` link that opens in a new tab, on the profile's band, `ProfileBand`) and the bio with `set_my_bio()`; "Blocked accounts" lists `my_blocked_accounts()` with Unblock.

Genre and tag follows (BOOKS-A06, BOOKS-A09): a genre or tag page shows `TopicFollowBar` under its title (`src/features/discovery/components/`): the shared `FollowButton` ("Follow Fiction", "Follow this tag") writes `topic_follows` only through `set_topic_follow()` (a slug or tag name, never an ID; account gate; only approved tags), and the "#tag" links come from `topic_tags()`, counted only over stories `listed_stories()` lets the reader see. Library's "What you follow" lists them from `my_follows()` (`FollowingSection`). Tests: `407-topic-follows` and `e2e/topic-follows.spec.ts`.

Tests: `143-writer-profile-and-blocks.test.sql`, `144-follows.test.sql`, `lib/formatting.test.ts`, `e2e/writer-profile.spec.ts`, `e2e/follows.spec.ts`.

Since bundle 3 of the user stories (boards C04 to C06; Robert, 25 Nov 2026, 09:50 UTC: no widget missing between the canvas and the live site) the profile also shows what the person does elsewhere:

```
WriterProfilePage
  │  ProfileBand: ProfileShareButton (SharingModal with the /u/<username> link,
  │     lib/profileShareLink.ts); ProfileStats (Following ← useProfileActivity), ProfileFollowersNote
  │  ProfileStories: three covers, "View 7" → /u/<username>/stories, the reading lists box
  │  ProfileRecentPosts ("View 128" → Together)
  ▼  useProfileActivity → api/profileActivity.ts → profile_activity(handle, language)
        profile_is_shown_to_caller(): the same answer as get_writer_profile() (blocks, moderation)
        following, public bookshelves, posts the caller may read (forum_post_state_for_caller())
/u/<username>/bookshelves → ProfileBookshelvesPage (board C06) → useProfileBookshelves →
        profile_bookshelves(): public lists only, never a private one; lists longer than a
        bookshelf in words (ProfileReadingLists), the rest as coloured bands (PublicBookshelfBand)
/u/<username>/stories → ProfileStoriesPage (board C05): ProfileBand and ProfileTabs, then Ongoing,
        Completed and Both (CompactSegments, kept in ?status=) over ProfileStoryRow rows (cover,
        title, meta line, blurb, small Follow), 20 at a time, beside In numbers and the side ad
        → useStoryList → browse_stories('writer', handle, completion)
```

Tests: `414-profile-activity.test.sql`, `lib/profileShareLink.test.ts`, `e2e/profile-activity.spec.ts`, `e2e/profile-stories.spec.ts`.

## Likes, comments, reactions and downvotes on a chapter (S1-E6-03, S1-E6-01, S1-E6-02, S1-E6-04)

Under the chapter text, on `/s/<story>/<chapter>`:

```
ChapterEnd
  │  LikeButton → useChapterLike → api/likes.ts → chapter_like_state() / like_chapter(story, chapter, should_like)
  │     readable_chapter(): the same rules as get_chapter() (rating, blocks, moderation)
  │     chapter_likes (one row per reader and chapter; the count is public, who liked isn't)
  ▼  ReportButton ("Report chapter", the chapter's row ID; the dialog's file loads on the first press)
```

The popularity job (S1-E5-03) reads `chapter_like_totals()`, which leaves out the writer's own like.

The story page has its own Like too (bundle 2; it moves into the reader in NEWLOOK-5b, board B02): `StoryHeroActions` → `StoryLikeButton` → `useStoryLike` → `api/storyLikes.ts` → `story_like_state()` / `like_story(story, should_like)` → `story_likes` (one row per reader and story, kept on the first edition so every language shows one total; the writer can't like their own story). Its count is the "likes" in the story page's numbers line, beside the public reads total (`story_read_total()`). Chapter likes stay on their chapters and in the popularity job.

Comments (S1-E6-01) sit under the banner slot, in their own file, fetched when the reader nears the end of the chapter:

```
ChapterComments (reading) ─lazy→ CommentsSection (src/features/comments/)
  │  useChapterComments → chapter_comments(story, chapter, page_after, oldest_first): 20 top-level
  │     comments a page, newest first unless the reader picks "Oldest first" (CommentOrderSelect, BOOKS B05),
  │     each with its replies; readable_chapter(), blocks, moderated_items, comments_enabled
  │  CommentItem's meta line: name · Writer · "On paragraph 3" (CommentParagraphLink opens that
  │     paragraph's thread through ParagraphCommentsContext) · date
  │  CommentComposer → usePostComment → post_comment(): the account gate, the limit (5 an hour on the
  │     first day, 60 after: wait_minutes in the error's hint), check_comment_text(), a 'comment_posted' job
  │     (lengths: comment_max_characters 3,000; paragraph_comment_max_characters 500 for a paragraph and
  │     its thread, applied by the comments_too_long_for_a_paragraph trigger; useCommentLimit shows them)
  │     Before sending: useKindWordsNudge checks the text against comment_nudge_words in the browser and,
  │     on a match, KindWordsNudge asks "Still want to send this?" (Edit / Send anyway). Nothing is kept
  │     or sent about it (rule 19); staff edit the lists on Staff › Settings (NudgeWordsSection).
  ▼  CommentItem → CommentBody (spoiler cover, markers) · CommentActions: CommentReactions · Reply
                   · Delete → delete_comment()
                   · ReportButton (itemType "comment"; reportable_item_owner() and _summary() have the branch)
```

Reactions (S1-E6-02) start each comment's action row: a chip per kind someone picked, and "Add a reaction" for the six (heart, fire, laugh, wow, sad, star, drawn as SVG in `ReactionIcon.tsx`):

```
CommentReactions → useReactToComment → api/reactions.ts → react_to_comment(comment_id, wanted_kind)
  │  readable_chapter() and comment_state_for_caller() = 'live'; the same kind again (or null) takes it away
  │  adding or changing one: the account gate; comment_reactions (one row per person and comment)
  ▼  chapter_comments() answers each comment's counts and the reader's own (comment_reactions_json())
```

Deleted comments go for good after 30 days (`purge_deleted_comments()`, nightly); a deleted or removed comment keeps its place as a marker only while replies stand under it.

Private downvotes (S1-E6-04) sit in the same row, on other people's live comments:

```
DownvoteButton → useDownvoteComment → api/downvotes.ts → downvote_comment(comment_id, should_downvote)
  │  readable comment, never one's own; adding one: the account gate; under 24 hours old: kept, not counted
  │  comment_downvotes (the voter and moderation staff read it; nobody gets a count)
  ▼  open_downvote_case(): at downvote_case_threshold counted accounts, a 'downvotes' case at seven_days
```

Tests: `148-chapter-likes.test.sql`, `149-comments.test.sql`, `150-comment-reactions.test.sql`, `153-comment-downvotes.test.sql`, `lib/timeAgo.test.ts`, `CommentReactions.test.tsx`, `e2e/chapter-likes.spec.ts`, `e2e/comments.spec.ts`, `e2e/comment-reactions.spec.ts`, `e2e/comment-downvotes.spec.ts`.

## Notifications (S1-E7-01)

The Inbox button in the top bar (`InboxHeaderLink` in `src/features/inbox/`, while signed in, NEWLOOK-9a) adds the unread notes to the chats with new messages and opens `/inbox`, which lists the notes (`/notifications` forwards to it):

```
chapter_publish_now() ─┐ queues chapter_published        follows_users ─ trigger follows_users_notify
post_comment() ────────┘ queues comment_posted            comment_reactions ─ trigger comment_reactions_notify
          │                                               cases (status → decided) ─ trigger cases_notify_decided
          ▼  run_notification_jobs(), every minute (pg_cron)         │
             notify_chapter_published() · notify_comment_posted()   │
                              └──────────────┬──────────────────────┘
                                             ▼  notify(): never one's own action, never across a block;
                                                grouped rows (reactions an hour, followers a day) count people
                                             notifications (the person told reads only their own rows)
InboxPage (Notes) → useInbox → hooks/useNotifications → api/notifications.ts → my_notifications()
InboxHeaderLink → hooks/useUnreadNotificationCount (every 60 s and on focus) → my_unread_notification_count()
"Mark as read" / opening a row → hooks/useMarkNotificationsRead → mark_notifications_read()
```

Reading applies the reader's rules again (`notification_is_shown()`): a chapter they can no longer open (rating, block, moderation) or someone either side now blocks is left out, so the badge and the list always agree. A moderation decision is always shown and `is_required` (DSA art. 17). Answers carry usernames and display names, never a user ID. The words for each kind are picked in `lib/notificationText.ts`. Since NEWLOOK-9a the notes are part of the Inbox (`/notifications` forwards to `/inbox?show=notes`).

Tests: `154-notifications.test.sql`, `lib/notificationText.test.ts`, `e2e/notifications.spec.ts`.

**The end of a followed story (BOOKS B06, user story 2.6).** When the chapter a `chapter_published` job names is the writer's marked last chapter (`chapters.is_last`), `notify_chapter_published()` tells the story's and the writer's followers once with the kind `story_completed` instead of `new_chapter` ("Lia Scrie finished Stația meteo.", opening the story page). It sits under Stories, and its email follows the person's New chapters choice (`email_delivery_for()`, the `storyCompleted` line in `email.json`). Tests: `404-story-completed-notification.test.sql`, `e2e/last-chapter.spec.ts`.

**Tell followers (BOOKS D06, user story 5.6).** The Publish dialog's "Tell followers" switch (`TellFollowersSwitch`, on by default) sits under "This is the last chapter", with "1,284 followers get a notification when it goes out." from `chapter_followers_to_tell()` (`api/followersToTell.ts`, writer only; another writer gets null). It counts `new_chapter_audience()`, the one list `notify_chapter_published()` also loops over, so the number and the bells always agree; nobody but the database calls that list. `publish_chapter()` and `schedule_chapter()` take `tell_followers` (default true), keep it in `chapters.tell_followers`, and `chapter_publish_now()` copies it into the job; a job with `tell_followers` false tells nobody. Migration `20270205100552_books_d06_tell_followers.sql`; tests `409-tell-followers.test.sql`, `PublishPanel.test.tsx`, `e2e/publish.spec.ts`.

**Story settings and Languages, as boards D07 and D08 draw them (user stories 5.7 and 5.8; redrawn in NEWLOOK-7a).** `StorySettingsSide` is the left column from 1024 px: "Writing / <the story> / Story settings" (`WritingBreadcrumb`, the story leading to its chapters), the heading, a menu of the eight boxes (the one at the top of the window marked, followed with an IntersectionObserver) and a small live preview with See story page. `StorySettingsPage` puts the form's sections in eight `StorySettingsBox`es in the board's order (The basics, Cover, Rating and labels, Comments and sharing, Status and who reads it, Where it shows, Languages and class, Delete story); inside a box a `FormSection` draws no heading of its own (`InWizardFormSections`) and the parts are split by hairlines. `StoryStatusSection.tsx` gives two parts, `StoryStatusField` and `StoryCommentsSection`; `StoryLanguagesRow` names the story's languages with Manage languages. Save changes, Cancel and "Changes apply when Save changes is pressed." sit under the last box. The Languages screen (`StoryLanguagesPage`) is one column: the table of languages with no "Translated by" column, "Add a language" as a flat group, and the card "One story, many languages" last; `LanguagesBreadcrumb` draws through the same `WritingBreadcrumb`. Translating one chapter (board D09, user story 5.9): `TranslationEditorHeader` puts "Writing / <the language's title> / Chapter N" over the chapter's place as the heading, the words translated so far and Save draft and Publish; below it, `SideBySidePapers` draws each side under its own head (side, language, word count) with no card around the page. The two Canva pages (boards D10 and D11, user stories 5.10 and 5.11) share `CanvaTripPage`: "Story settings / Cover", a heading that says what is happening ("Opening Canva…", "The cover is saved"), the line under it and "Back to settings"; the start page adds `CanvaStopRows` ("If something stops it"). Deleting a story (board D12, user story 5.12) opens `DeleteStoryDialog`, a centred `Sheet` (a bottom sheet on phones) that says what goes and for how long Undo can bring it back, and deletes only once the title is typed; a press before that says so beside the field (`useMissingField`).

## Notification emails (S1-E7-02)

Each person picks Instant, Daily digest or Off per kind in Settings › Notifications; account, safety and legal emails (a moderation decision) always go. Cloudflare Pages has no scheduler, so the database wakes the sender:

```
notifications (new row) ─ trigger queue_instant_email ──┐  Instant kinds and moderation decisions
queue_daily_digests(), 06:00 UTC (pg_cron) ─────────────┤  one digest per person of the day's unread
                                                        ▼
                                               email_outbox (never an address or words)
run_email_worker(), every 5 minutes (pg_cron) ─ pg_net POST /api/notification-emails, Bearer worker key
server/notification-emails.ts → email_worker_claim(key): the address, the language and the items,
   read as the recipient (blocks, ratings, moderation, as on their page) → Brevo (Mailpit locally)
   → email_worker_mark_sent(key)
Settings › Notifications → hooks/useEmailSettings → set_notification_email()
email link /unsubscribe?key= (button) or the List-Unsubscribe header (POST /api/unsubscribe)
   → unsubscribe_from_emails(key): every optional kind Off, works signed out
```

The worker key is the Vault secret `email_worker_key` and Cloudflare's `EMAIL_WORKER_KEY` (the same value); `email_worker_url` in the Vault turns the calls on (not set locally, so local pg_cron never calls out; the e2e test wakes the worker itself). Marketing email has a gate before any sender exists: `marketing_email_allowed()` is true only for an adult who opted in, and `set_marketing_email_opt_in()` refuses anyone under 18 (Q50).

**Phone notifications (S1-E16-42a).** A new chapter or a finished story also queues a row in `push_outbox` for members with a phone (`phone_addresses`, saved by the apps through `save_phone_address()`). pg_cron calls `/api/push-notifications` (`server/push-notifications.ts`), which claims the due rows; `phone_message_for()` checks again that moment (follows, blocks, age, country, quiet hours, sign-out, never Adult), the sender writes one line with no title and sends it to Apple (`server/push-notifications/apns.ts`) or Google (`fcm.ts`). Off until the flag `phone_notifications` is on and the Vault has `push_worker_url`.

Each email is written as plain text and as the branded HTML of board E03 (`server/email-layout.ts`, S1-E11-19): a round-up lists its lines, the link back is the button, and why it came and the unsubscribe link sit under the card.

Tests: `183-notification-emails.test.sql`, `server/notification-emails.test.ts`, `e2e/notification-emails.spec.ts`.

## Discover and the story lists (S1-E5-01, S1-E5-09, S1-E5-02)

`/discover` from the top bar; a shelf's "View more", a tag or the category under a story's writer (`StoryFactsLine`, S1-E20-02) or "View more" on a profile open a list page:

```
DiscoverPage
  │  board A04 (NEWLOOK-4), two columns from 1200 px:
  │  main: ReadHeader ("Stories, poems, plays and essays", the line with the classics and
  │  "How ranking works") · FeaturedBand (sky card, "1 of 3" and arrows) · the rows
  │  side: ReadSideColumn (HomeWritingCard and HomeSideContinue for a member, ReadWritersToFollow)
  ▼  DiscoverShelf × (the order of the setting discover_shelves) → useStoryShelf (21 rows, 50 for a lower row: lib/shelfOrder.ts)
  │  a book shows once (S1-E20-05): BooksOnce holds what each row shows; DiscoverShelf leaves out what the rows above it show (lib/booksOnce.ts), waits for them at most 2 seconds and hides with fewer than five books left. A member's own rows and the featured block don't count. Home does the same with Trending and Completed
  │  under five stories in the reader's languages: read again in every language, theirs first; still under five: no row (lib/shelfMinimum.ts, S1-E5-24)
StoryListPage (listFromParams() picks the list from the address; requestFromAddress() the filters)
  │  ListColumns: from 1200 px a 400 px side column with OtherLists ("Other lists", lib/otherLists.ts) beside a list named by its kind alone (NEWLOOK-4b, board A05)
  │  StoryListHeader (breadcrumb with a chevron, title, then a lead: the list's sentence (lists.<kind>Lead) or the staff line · "n stories." · the rating sentence; a deep genre band on a category)
  │  on a genre: "Most read in …" (DiscoverShelf) and the "… stories" heading
  │  StoryListFilters ("Filter and sort" and a summary line; a Sheet with sort, status, language, genre, category, then StoryListReaderChoices: "Ratings up to", Length and "Leave out", user story 1.5)
  ▼  StoryGrid ("Show 20 more", 20 a page; cards say the writer and the reads, a classic its author; Popular and Most shared number their cards in their own order) → useStoryList
both → api/storyLists.ts → browse_stories(list_kind, list_key, filters, sort_order, page_size, page_offset)
         listed_stories(): published, readable chapter, not moderated, rating_allows(), not is_blocked_with()
         list_holds_story(): which list; story_card_json(): one card, never a user ID
```
- Genre bands (G7c): a category page's band takes its colours from `--band-<tone>-from` and `--band-<tone>-to` in `tokens.css` (tone from `categoryAccents.ts`), and the `genre-band` utility in `index.css` turns the text tokens white inside it, so the breadcrumb and the "Sponsored by" line need no special version. `contrast-pairs.ts` checks white on both ends of every band.

Quick with a big library (SPEED-1): `listed_story_ids()` holds the rules above and returns only IDs, `browse_stories()` sorts on a few columns and builds whole cards for the 21 stories it answers with, and `readable_chapter_ids()` says which of a story's chapters this reader may open, for the whole story at once. A function that needs a few stories only (`more_by_writer()`, `paired_cards()`, `visible_story_by_slug()`) passes them as `only_story_ids`, so the library is never read to find one story. Test: `572-speed1-fast-story-lists.test.sql`.

Quick rows as the library grows (S1-E5-26): the first 21 stories of a plain row (Recently updated, New, Popular, Trending, Completed, Classics, a category) don't go through every story any more.

```
pg_cron refresh-story-row-entries (every 10 minutes) → refresh_story_row_entries()
  story_row_candidates(): one line per published story, every rating, no reader's own rules
  ▼  story_row_entries (only the changed lines are written; nobody signed in or out can read it)
browse_stories(), step 1d: is_kept_story_row()? → kept_story_row()
  counts and orders the lines for this reader (rating, blocks, country, language), takes the first 60
  ▼  listed_story_ids(only those 60): the live rules, asked for this reader, now
  the first 21 that pass, or 50 for a lower row (S1-E20-05) → story_card_json(); fewer than 21 left → the long way, as before
```

The kept lines never decide who may read a story: `listed_story_ids()` does, at the moment of the visit, so a story that was hidden, removed, restricted, blocked or given a higher rating a second ago is gone. The number beside "View" counts lines of ratings this reader may open and can be ten minutes old; a new story can take ten minutes to join a row, and is on every See all page at once. Everything else goes the long way: a second page, a filter, a picked sort, a search, a library under 2,000 stories (so local development and the browser tests see a change at once) and a copy older than an hour (if the job stops, the rows get slower, never wrong). Test: `698-quick-story-rows.test.sql`.

"Picked for you" and the library on a member's page (S1-E5-27): `listed_story_ids()` looks up once what the member picked, or whose library it is and whether this reader may see it, and tests the whole set of stories against that; with nothing picked, or a library that is closed to the reader, it answers without reading a story. `library_is_open_to()` says who sees a library: nobody after a block in either direction or once moderators hid the profile, and "Everyone" counts only for an owner known to be 18 or over. `list_holds_story()` stays the rule in words, and the tests hold the two to each other: `699-quick-picked-list.test.sql`.

The parts of a list (S1-E5-35): `?page=3` opens a list at its 41st story, and `PageNumbers` under the grid links the first page, the last and those 1, 2, 10 and 100 away, so every classic is a few links from the home page: `/` → `/discover/all/classics` → `?page=…` → the story. `src/lib/pageNumbers.ts` holds the rule for the screen and the server. A list with a filter or a picked sort in its address has no numbers, because a crawler would walk every combination, and its canonical link names the plain list. A later part names itself canonical and has its number in its title (`server/list-part-title.ts`, `useTitleOfListPart`). The named lists `/discover/all/<list>` have a title, a heading and language copies of their own (`server/shelf-list-head.ts`, `functions/discover/all/[list].ts`).

Apart from that copy, everything is read through the functions. A shelf asks for 21 so it knows there are more than 20 (rule 20) and passes the total to "View more". A follow or a block refreshes every list (the `story-list` query key).

The six sorts (S1-E5-02) are lines of `browse_stories()`'s order, titles and writer names in the ICU Romanian collation (`"ro-x-icu"`); a picked sort goes into the address and into `sessionStorage` (`lib/sortMemory.ts`) for the next list in this tab.

Tests: `151-browse-stories.test.sql`, `152-story-list-sorts.test.sql`, `lib/listAddresses.test.ts`, `lib/sortMemory.test.ts`, `e2e/discover.spec.ts`.

### Popularity (S1-E5-03)

```
pg_cron compute-story-scores (every hour) → compute_story_scores()
  story_signals(): reads (chapter_reads totals), likes and comments (never the writer's own),
  read-through; story_share_points(): shares (chapter_shares totals, S1-E4-05); each halved every ranking_half_life_days; weights ranking_weight_*; never downvotes
  ▼  story_scores (one number per story; staff may read it, readers only see the order)
browse_stories('popular' | 'rising', …, sort_order 'popular') orders by it; list_default_sort()
get_story_page() → 'stats' {reads, likes, comments} → StoryFactsLine's reads and likes
```

Popular is every list's default except New stories (newest), Recently updated and the follows shelf (last chapter). New and rising holds writers whose first story came out within `rising_writer_days`. Discover's shelf order is the public setting `discover_shelves`, read through `usePublicSettings().wordsOf()`. "How ranking works" links to the terms, section 10 since Terms 1.0 (DSA art. 27), which `LegalSectionCard` gives the id `section-10`.

Tests: `155-story-scores.test.sql`, `e2e/ranking.spec.ts`.


### Themes and Settings › Appearance (G2 THEMES)

A member picks one of six themes and light, night or Match my device in Settings › Appearance (`/settings#appearance`). The click goes `AppearanceSettingsSection` → `useAppearance().change()` → `appearanceStore` (the page changes at once and this device remembers it) → `set_my_appearance()` → `profiles.look`, `colour_mode`, `less_motion`, `high_contrast` and `appearance_saved_at` on the caller's own row. On another device `useAccountAppearance` (in AppLayout and StaffLayout) reads those columns at sign-in through `profiles_select_own` and shows them; a member who never saved keeps each device's own choice. `src/lib/looks.ts` lists the six themes, sets `data-look` on `<html>` and remembers it, so `public/theme-init.js` draws it before the first paint next time. `src/styles/tokens.css` turns `data-look` into colours by day; each theme is a page colour and a button colour, with every other accent worked out from the button colour (`scripts/theme-colours.test.ts` checks the rule); at night each theme keeps its button colour on black and the staff area ignores looks. The logo (`BrandMark`) is drawn in the `--logo` colour: Revolver in the main look, the theme's accent text colour in the others (LOGO-2). Tests: `src/lib/looks.test.ts`, `scripts/token-contrast.test.ts`, `supabase/tests/database/311-appearance.test.sql`, `e2e/appearance.spec.ts`.

**Less motion (bundle MOTION-1).** The same section has a "Less motion" switch (`LessMotionRow`). The click goes `useAppearance().change({ isLessMotionOn })` → `appearanceStore` (remembered on this device by `src/lib/motion.ts`) → `set_my_appearance()` → `profiles.less_motion`. `useAccountAppearance` sets `data-motion="less"` on `<html>`, and `public/theme-init.js` does the same before the first paint; `src/styles/index.css` then switches every animation and transition off, exactly as it does for the device's own reduced-motion setting. Code that moves things by itself asks `wantsLessMotion()` (the Featured band's turning, smooth scrolling to a saved place or a shared passage). On a device that already asks for reduced motion the switch shows as on and is fixed. The section's text lives in `src/locales/<language>/appearance.json` and is added by `registerAppearanceTranslations.ts` when the section first renders, so it stays out of the chapter reader's download. Tests: `src/lib/motion.test.ts`, `AppearanceSettingsSection.test.tsx`, `311-appearance.test.sql`, `e2e/appearance.spec.ts`.

**High contrast (bundle CONTRAST-1).** The same section has a "High contrast" switch (`HighContrastRow`). The click goes `useAppearance().change({ isHighContrastOn })` → `appearanceStore` (remembered on this device by `src/lib/highContrast.ts`) → `set_my_appearance()` → `profiles.high_contrast`. `useAccountAppearance` sets `data-contrast="more"` on `<html>` when the switch is on or the device asks for more contrast (`prefers-contrast: more`), and `public/theme-init.js` does the same before the first paint. The colours are in `src/styles/tokens.css` under `data-contrast="more"`: plain white pages (black at night), black text, dark edges, and the picked theme kept as its deep accent (`--accent-deep`) on buttons, links, focus rings and the logo. `src/styles/index.css` turns the blobs, the galaxy, the blur and the soft shadows off and underlines links. `scripts/token-contrast.test.ts` checks every colour pair at 7:1 for text and 4.5:1 for edges, for every theme and at night. On a device that already asks for more contrast the switch shows as on and is fixed. Tests: `src/lib/highContrast.test.ts`, `AppearanceSettingsSection.test.tsx`, `311-appearance.test.sql`, `e2e/high-contrast.spec.ts`. The build also shrinks `public/theme-init.js` in `dist/` (`shrinkFirstScriptsPlugin` in `vite.config.ts`), because that file's comments were most of what every visitor downloaded before the first paint; `scripts/theme-init.test.ts` proves the shrunk file sets the same attributes as the written one.

### The shared liquid glass components (G3 COMPONENTS)

Most screens draw their buttons, fields and cards with plain Tailwind classes, so the glass look lives in a few named classes in `src/styles/index.css` that every screen uses: `button-main` (the finishing action: the theme accent's gradient, `--plum-from` to `--plum-to`), `button-glass` (add actions and "not yet" states), `field-box` (48 px fields), the card rim (any `rounded-card bg-surface border-border`), `.segmented-track` and `.segmented-bubble`, `.avatar-bead` (a plain flat circle since CALM-3) and the sheen on `bg-chip-on`. `src/components/ui/Button.tsx` reads its variants from `buttonStyles.ts`; links drawn as buttons call `buttonClassName()`. `SegmentedControl` is a radio group with a measured bubble (Settings › Appearance uses it). `PasswordStrengthMeter` (in `src/features/auth/components/`) sits under the sign-up and new-password fields and reads `lib/passwordStrength.ts`. `PersonAvatar` and `ProfileAvatar` colour each member's circle with `src/features/avatars/lib/beadColours.ts`: one of seven cover palette colours, given at random when the profile is made (`random_initials_colour()`, the column's default) and changeable in Settings › Profile › Initials colour (`InitialsColourSection`, `set_my_initials_colour()`, `profiles.initials_colour`, G11a and CALM-3); the username picks one only while the look is still loading. The staff area stays flat. Tests: `src/components/ui/Button.test.tsx`, `SegmentedControl.test.tsx`, `src/features/auth/lib/passwordStrength.test.ts`, `src/features/auth/components/PasswordStrengthMeter.test.tsx`, `src/features/avatars/lib/beadColours.test.ts`, `scripts/token-contrast.test.ts`.

### The shell: top bar, phone headers and tab bar (G4 SHELL)

`AppLayout` draws one header at a time. `useIsNarrowScreen` follows the browser's `(max-width: 1023.98px)` query. Every header is sticky and stays over the page however far it scrolls (NAV-1). The phone header (`PhoneHeader`) is one flat lilac strip like the website top bar (`site-bar`, 12 Dec 2026; it was two floating pills), the focus header keeps its `glass-float` pills, and `scroll-padding-top` on `html` keeps anchors and keyboard focus below it (tested in `e2e/floating-header.spec.ts`). At the foot of a narrow screen the same goes for the floating `TabBar` (FOCUS-1): `scroll-padding-bottom` keeps room when the browser scrolls to a focused control, and `useFocusClearOfTabBar` (in `src/app/shell/`) nudges the page when focus lands on a control that was already on screen under the bar. From 1024 px the website `TopBar` (NEWLOOK-2, boards A01 and A02) is one flat 72 px strip across the window (`site-bar` in `src/styles/index.css`: the lilac `--nav-bar-bg` with the `--glass-border` line, no blur, no shadow) holding the logo (one link named "<brand>, Home"), then for a member the words Home, Read, Library, Write and Together (`primaryNavigation` in `src/app/navigation.ts`; Home's address comes from `useHomeAddress`) and the end AppLayout fills: `HeaderSearch` (the quiet "Search" button to `/search`), `InboxHeaderLink` (the quiet Inbox button with one count, NEWLOOK-9a) and `AccountLinks` (the avatar). A visitor gets four menus instead (`visitorMenus`, drawn with `MenuButton` in `src/components/ui/`, which shares its keys with `MoreMenu` through `menuKeyboard.ts`), Help from 1,200 px, then Search as a magnifying glass, `LanguageMenu` with placement `bar` and `VisitorBarLinks` (Log in and Join free). The `Footer` is the slim Revolver band (`--footer-band`): the emblem alone (`FooterEmblem`, S1-E20-24), `StoreBadges` (only once a store link is set in `brand.ts`), the Night/Day button and `LanguageMenu` with placement `footer`, then the page's words for search engines beside four columns of links (`footerColumns`). Below 1024 px `shellScreenFor(pathname)` in `src/app/shellScreens.ts` decides: an address in its `focusScreens` list (the editor, reading, threads and the rest) gets `FocusHeader` (Back and a short title from `shell.focus.*`; Back goes to the previous page when it is ours, otherwise to the rule's parent address), a getting-in page in its `entryScreens` list (sign-up, log-in, password reset, set-up, age check) gets `PhoneHeader` with the logo alone and no tab bar (`isLogoOnly`; Robert, 22 Dec 2026: the card already carries the title), and every other address gets `PhoneHeader` (the logo pill and a pill with `InboxHeaderLink` and the account avatar, in the top bar's order) with `TabBar` fixed at the bottom (Read, Library, Write, Together and a round Search; the current tab's label is bold with a 2 px `--thread` line under it). Read and Together are the pages at `/discover` and `/forums`: only the words changed in CALM-2. A new page that people type or read on adds one line to `focusScreens`. The header icons are plain line drawings in `src/components/icons/NavIcon.tsx`; the action icons of the messages and notifications pages (Block, Send, Settings, plus, info, the tick, the shield, the lock and the row icons) are in `ActionIcon.tsx`, kept apart so the bundle every page loads stays small (the reader has a script budget). Tests: `src/app/shellScreens.test.ts`, `src/app/shell/AppLayout.test.tsx`.

### Featured this week (S1-E5-10, LOOK-4a)

- **Staff side:** Stories › Featured (`/staff/featured`, area `featured`: owner and admin) is `src/features/staff/components/featured/FeaturedPage.tsx`. It reads `admin_featured_candidates()` through `hooks/useFeaturedPicks.ts` and `api/featured.ts`, sorts the rows on screen only (`featuredColumns.tsx`) and saves with `admin_set_featured_picks()`, which checks the role, the staff session and `may_feature_writer()` (16 or over, active), writes `featured_picks`, the audit log and a `story_featured` notification in one transaction.
- **The ranking's history:** `snapshot_story_ranks()` copies each story's rank from `story_scores` into `story_rank_snapshots` every night (pg_cron `snapshot-story-ranks`, kept 35 days), so the screen can show the change over 7 days.
- **Reader side:** `src/features/discovery/components/FeaturedBand.tsx` opens Read (board A04, NEWLOOK-4): a sky card with `FeaturedSlide` (the 140 px cover with the staff-pick ribbon, the meta line, two lines of blurb, Read the story and Add to library), "1 of 3" and two arrows. It never turns on its own. `useFeaturedStories` calls `featured_stories_now()`, which re-checks every pick for this reader (rating, blocks, moderation, the writer still 16 or over and active) each time, so nothing needs undoing by hand.
- **Tests:** `supabase/tests/database/303-featured-this-week.test.sql` and `e2e/featured-this-week.spec.ts`.

### Writers to follow and "Suggest me" (S1-E5-11, S1-E2-03b, LOOK-4c)

- **The one rule:** `may_spotlight_writer()` decides whether a person may be suggested to strangers anywhere (Writers to follow, New and rising writers, Featured): active, their own `profiles.suggest_me` switch on (null means on for 18+, off for under-18s), and 16 or over, or 13 to 15 with the parent's separate yes (`has_spotlight_consent()`). `may_feature_writer()` adds "16 or over".
- **Reader side:** `src/features/discovery/components/RisingWritersCards.tsx` draws the `writers` word of `discover_shelves` as "New and rising writers", three cards (board A04, NEWLOOK-4); `useRisingWriters` calls `rising_writers()`, which applies the rule, blocks and ratings for this reader. Each card also carries the writer's headline, how many stories this reader may open and the public follower total (`writer_card_extras()`, NEWLOOK-4a), which `suggested_writer_card()` adds to Writers to follow too; every story list's cards carry the reads total (`story_list_row_extras()`). The function starts from the members and only then opens their stories, so the classics account's thousands of books cost nothing (S1-E5-23).
- **To follow this week (user story 1.4, board A04):** the Read page's side box "Writers to follow this week" (`ReadWritersToFollow`) comes from `writers_to_follow_now()`: the writers an admin picks in Stories › Featured (`WriterFollowSection` → `useWriterFollowPicks` → `admin_set_writer_follow_picks()`, stored in `writer_follow_picks` and logged as `featured.writers_set`), or, with no pick this reader may see, the writers who gained the most followers in 7 days. It follows `may_spotlight_writer()` and blocks, like `rising_writers()`.
- **The writer's switch:** `src/features/privacy/components/SuggestMeSwitch.tsx` in Settings › Privacy saves with `set_suggest_me()`. For a 13 to 15-year-old it shows where the parent's yes stands and "Ask my parent", which posts to `/api/parent-consent/spotlight-request`.
- **The parent's side:** the consent page's optional box (`ParentAnswerForm`, signed into `answer_parental_consent()` by `server/parent-consent.ts`), and the one-question page `/parent-consent/spotlight#<token>` (`ParentSpotlightPage`, `useSpotlightRequest`), answered through `server/parent-consent/spotlight.ts` → `answer_spotlight_consent()`. Staff withdraw it on the account page (`withdraw_spotlight_consent` in `AccountActions`).
- **Tests:** `supabase/tests/database/304-rising-writers-and-spotlight-consent.test.sql`, `683-rising-writers-faster.test.sql`, `server/parent-consent/spotlight.test.ts` and `e2e/writers-to-follow.spec.ts`.

### Discover's greeting and cards (S1-E5-12, LOOK-4b)

- **Heading:** `src/features/discovery/components/ReadHeader.tsx` (board A04; the shared `PageHeader` since S1-E20-01): "Stories, poems, plays and essays", one line with how many public-domain classics there are (the total of the classics list) and "How ranking works". The greeting moved to Home.
- **Side column:** `ReadSideColumn` (board A04) draws Home's yellow `HomeWritingCard` and `HomeSideContinue` (every place, not skipping the first) for a member, then `ReadWritersToFollow` for everyone. `useDiscoverCards` calls `my_discover_cards()` (`supabase/migrations/…_look4b_01_discover_cards.sql`), which reads only the member's own places and drafts.
- **Shelves:** `discover_shelves` holds the rows in order; board A04 (NEWLOOK-4) draws following, popular, classics, writers and categories, which `DiscoverPage` keeps as its fallback.
- **Tests:** `supabase/tests/database/305-discover-cards.test.sql`, `src/features/discovery/api/discoverCards.test.ts` and `e2e/discover-cards.spec.ts`.

## The March test numbers (S1-E15-02)

`/staff/metrics` for the owner and admins (board AdminMetrics, screen 8.7):

```
pg_cron count-daily-metrics (04:07 UTC) → run_daily_metrics() → compute_daily_metrics(day)
  (15-minute time limit; both chapter counts narrow to the chapters that matter before chapter_is_readable(); S1-E15-11)
  writers_published_by_market() · signed_up_reader_count() · return_rate_on() · chapter_reads totals
  ▼  daily_metrics (one total per day, metric and market; no user ID; 3 years)
MarchNumbersPage → hooks/useMarchNumbers → api/marchNumbers.ts → admin_march_numbers(days)
  (owner and admin only: may_see_march_numbers(); the targets are settings march_target_*)
```

The return rate is an approximation from daily totals (architecture 1.7.9): reads of chapter N+1 in its first 7 days over reads of chapter N before N+1 came out. Nothing can follow one reader.

Tests: `156-daily-metrics.test.sql`, `lib/marchNumbers.test.ts`, `e2e/staff-metrics.spec.ts`.

## Growth graphs on Metrics (GROWTH-STATS-1)

First on `/staff/metrics`, for the owner and admins: members, works by members, classics, chapter reads, active members and writers who published, over time.

```
GrowthSection (range · total or new · chart or table) → hooks/useGrowthNumbers → api/growthNumbers.ts
  → admin_growth_numbers(range_days)  30, 90, 365 or null for since the start; owner and admins only
      → growth_points(first_day, step)  a point a day up to 31 days, a week up to about 6 months, then a month
          → growth_days() → counted_members() · counted_member_works() · classics
          → daily_metrics for reads and active members (the nightly totals)
GrowthSection → GrowthChart × 6 → GrowthPlot (lib/growthCharts.ts + the followers line's geometry) · GrowthTable
```

- **Who counts, in one place:** `counts_for_metrics()` is the only rule: a live account with a confirmed email that isn't staff, on the staff domain, the classics account, banned or a test account from the seed. `counted_members()` and `counted_member_works()` hand out the rows; any page that shows a member or works total counts those, so two pages never disagree. Both return IDs, so only other database functions can call them.
- **No new data:** the graphs read dates and nightly totals that were already kept.
- **Tests:** `570-growth-numbers.test.sql`, `lib/growthCharts.test.ts`, `e2e/staff-metrics.spec.ts`. A test that needs a seed persona to count as a member takes `seed_persona` out of its `raw_app_meta_data` first.

## How regularly members post (GROWTH-STATS-2, S1-E15-07)

Under the growth graphs on `/staff/metrics`, for the owner and admins: regular posters (published in 3 of the last 4 weeks), members who posted this week, new members who publish, second pieces and first pieces answered, week by week.

```
Every night: count-daily-metrics → compute_daily_metrics() → compute_posting_metrics(day)
  → posting_totals(day)  eight counts, so each share keeps both its numbers
      → member_pieces() → counted_member_works()  public works by members who count
      → first_outside_comment_at(chapter, writer)  another member's first comment
  → daily_metrics (3 years, totals only)
On screen: PostingSection → hooks/usePostingNumbers → api/postingNumbers.ts → admin_posting_numbers(26)
  → one point a week, from its last counted night → PostingChart × 5 → GrowthPlot · PostingTable
```

- A piece is a published chapter, poem or essay in a public work; its day is `chapters.first_published_at`, so an edit never counts. Everyone in a share has had the full 14 days or 24 hours, and a share of nobody shows "No number yet", never 0% (`postingValue()`).
- Tests: `603-posting-numbers.test.sql`, `src/features/staff/lib/postingNumbers.test.ts`, `e2e/staff-metrics.spec.ts`.

## First pieces waiting for a comment (FIRST-PIECES-1, S1-E15-08)

Under the posting numbers on `/staff/metrics`, for the owner and admins: `FirstPiecesSection` → `hooks/useFirstPieces` → `api/firstPieces.ts` → `admin_first_pieces_waiting()`. It takes each member's first piece from `member_pieces()`, keeps those from the last 14 days that are open to comments and have no `first_outside_comment_at()`, longest wait first, 100 at most. It is counted live, stores nothing and gives only what a visitor can open: titles, the writer's public name and the address. Tests: `604-first-pieces-waiting.test.sql`, `api/firstPieces.test.ts`, `e2e/staff-metrics.spec.ts`.

## Live numbers and the compliance log (S1-E11-04)

The same `/staff/metrics` page, below the March numbers (board AdminMetrics):

```
MetricsOverviewSections → hooks/useMetricsOverview → api/metricsOverview.ts → admin_metrics_overview()
  sign_ups_by_age_group() (groups from the year of birth, never the year) · age_check_numbers()
  · cases_by_tier(30) (cases by tier; "in time" = decided by the deadline)
AnalyticsCards → lib/analytics (status from the VITE_ANALYTICS_* settings, the event count; no database)
ComplianceLogSection → hooks/useComplianceLog → api/complianceLog.ts
  → admin_compliance_log(for_export) (compliance_log_entries + removal orders from public_notices
    + launch_task()) · admin_log_compliance_entry() · admin_complete_compliance_entry()
    · admin_set_launch_date()   (owner and admin only: staff area compliance_log; each one audited)
  → lib/complianceLogCsv.ts + lib/downloadCsv.ts for "Export DSA log (CSV)"
```

A done entry is proof and can't be changed. The ANCOM notice is due 45 days after the `launch_date` setting (Law 50/2024).

Tests: `184-metrics-and-compliance-log.test.sql`, `lib/metricsOverview.test.ts`, `lib/complianceLogCsv.test.ts`, `lib/complianceEntryForm.test.ts`, `e2e/staff-compliance-log.spec.ts`.

## Epic S1-E1 at a glance (checked by S1-E1-QA)

What the Foundations epic left in place, and where to find it. The epic report, `docs/epic-reports/S1-E1.md`, lists what works, the known gaps and the steps Robert does by hand.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/` (`src/features/website/` since CMS-1b; first `src/features/home/`) and `/design` (`src/features/design-system/`, local and staging only), inside the shell in `src/app/shell/` | S1-E1-01, S1-E1-03 |
| Hooks | `useAppearance` and `useAccountAppearance` (`src/features/theme/hooks/`; `useThemePreference` until G2), `useInterfaceLanguage` and `useAccountLanguage` (`src/features/language/hooks/`) | S1-E1-03, S1-E1-04 |
| Supabase calls | `src/features/language/api/profileLocale.ts`, through the one client in `src/lib/supabase.ts` | S1-E1-04 |
| The type of a database function call | `src/lib/supabaseRpc.ts`: looks up only the function that is called, because the library's own type compares every function with every other one and stops the type check at about 2,100 functions | S1-E2-32 |
| Tables | `profiles`, `staff_roles`, `feature_flags`, `settings`, `audit_log` | S1-E1-02, S1-E1-04 |
| Functions | the account gate (`age_band()`, `is_active_member()`, `is_staff()`, `is_staff_session()`), `log_staff_action()`, `set_my_locale()` | S1-E1-02, S1-E1-04 |
| Jobs | none yet; the first `pg_cron` jobs come with S1-E3-03 (scheduled chapters) | |
| Tests | `supabase/tests/database/` (one file per table, `090` for the epic), `e2e/` (`epic-s1-e1.spec.ts` walks the epic's journeys and runs axe on every screen), `scripts/` (repository checks) | each story, S1-E1-QA |

**One main journey through the whole epic:** kid_14_waiting opens the app on a second device. `index.html` runs `public/theme-init.js` (light or night before the first paint, S1-E1-03) → `src/main.tsx` starts the translations in this browser's language, Romanian on a first visit (S1-E1-01, S1-E1-04) → the router draws `AppLayout` with the top bar, the page and the footer (S1-E1-03) → `useAccountLanguage` asks Supabase for the stored session, then reads `profiles.locale` → Postgres checks `profiles_select_own` and returns only kid_14_waiting's own row (S1-E1-02) → the screen switches to English. If kid_14_waiting tried to publish, the write policy would ask `is_active_member()`, which says no: under 16 and read-only in March (S1-E1-02). `e2e/epic-s1-e1.spec.ts` walks this journey.

## Epic S1-E2 at a glance (checked by S1-E2-QA)

What the Accounts epic left in place. The epic report, `docs/epic-reports/S1-E2.md`, lists what works, the known gaps and the stubs still on.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/sign-up`, `/join/<code>`, `/auth/confirm`, `/sign-in`, `/forgot-password`, `/reset-password` (`src/features/auth/`); `/setup`, `/settings` (`src/features/account/`); `/staff/roles` (`src/features/staff/`); `/legal/*` (`src/features/legal/`) | 2-01, 2-02, 2-04, 2-05, 2-07a, 2-10, 14-01, 14-02 |
| Hooks | `useSignUpForm`, `useSignUpMarket`, `useSignInForm`, `useMyNames`, `useHandleCheck`, `useMySessions`, `useStaffRoles` | each story |
| Server code | `functions/api/password-check.ts`, `functions/api/signup-context.ts` (Cloudflare Pages), shared with local development through `server/` | 2-01, 2-10 |
| Tables | `invites`, `consents`, `legal_documents`, `legal_document_versions`, `markets`, `sign_in_failures`, `username_approvals`, `reserved_names`, `username_word_lists`, `confusable_characters`, `staff_permissions`, `staff_role_areas`, new `profiles` columns | each story |
| Functions | the sign-up trigger `handle_new_auth_user()`, `account_state()` with its new steps, `check_handle()`, `set_my_handle()`, `set_my_pen_name()`, the log-in pause, `list_my_sessions()`, `staff_may()` and the `admin_*` role functions | each story |
| Tests | `supabase/tests/database/015` to `028` and `091` (the epic), `e2e/epic-s1-e2.spec.ts` and each story's spec | each story, S1-E2-QA |

**One main journey through the whole epic:** an invited adult opens `/join/<code>` → `SignUpPage` asks `check_invite()`, the current legal versions and `/api/signup-context` (the country, signed) → the form checks the date of birth with `src/lib/birthDate.ts` (the year with `src/lib/age.ts` before DOB-1) → `supabase.auth.signUp` → the trigger `handle_new_auth_user()` checks the age and the country token, creates the profile, takes an invite place (S1-E11-17 moved it after the profile, so the log can name the new account) and records the consents → the confirmation email (Mailpit) → `/auth/confirm` → `/setup` → `set_my_handle()` → `account_state()` answers `active`. `e2e/epic-s1-e2.spec.ts` walks it, then logs out and in and resets the password.

## Epic S1-E3 at a glance (checked by S1-E3-QA)

What the writing epic left in place. The epic report, `docs/epic-reports/S1-E3.md`, lists what works, the known gaps and the stubs still on.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/write` (Your writing), `/write/new`, `/write/s/<story>/settings`, `/write/s/<story>/c/<chapter>` (the editor), `/write/s/<story>/chapters` (Manage chapters) in `src/features/writing/`; the story page `/s/<story>` in `src/features/reading/` | 3-01, 3-05, 3-02a, 3-04 |
| Shared pieces | `src/components/covers/` (drawn and automatic covers), `src/lib/romania-time.ts` and `src/lib/local-time.ts`, `src/lib/safe-links.ts`, `ChapterText` (the reader's renderer) | 3-01, 3-13, 3-03 |
| Hooks | `useNewStoryForm`, `useStorySettingsForm`, `useStoryActions`, `useMyStories`, `useChapterDraft`, `useChapterEditor`, `useAutosave` (with `useDeviceKeep`, `useDeviceDraft`), `useChapterPublishing`, `useManageChapters` | each story |
| Tables | `categories`, `tags`, `stories`, `story_tags`, `chapters`, `chapter_revisions`, `jobs` (a queue staff read; S1-E7-01 and S1-E10-04 consume it) | 3-01, 3-02a, 3-06 |
| Functions | `create_story()`, `update_my_story()`, `delete_my_story()`/`restore_my_story()`, `get_story_page()`, `rating_allows()`, `create_chapter()`, `save_chapter_draft()`, the publishing functions with `chapter_publish_now()` and `chapter_is_readable()`, the chapter management functions, `admin_raise_story_rating()`, `admin_set_ai_undisclosed_label()` | each story |
| Jobs (pg_cron) | `publish-due-chapters` (every minute), `purge-deleted-stories` (03:23), `purge-deleted-chapters` (03:29); `docs/runbooks/scheduled-jobs.md` | 3-03, 3-05, 3-04 |
| Tests | `supabase/tests/database/100` to `114` and `092` (the epic), `e2e/epic-s1-e3.spec.ts` and each story's spec | each story, S1-E3-QA |

**One main journey through the whole epic:** adult_writer opens `/write/new` → `useNewStoryForm` checks the answers with `src/schemas/story.ts` and calls `create_story()` (the rating and labels checked again by `check_story_labels()`) and `create_chapter()` → the editor opens on chapter one → `useAutosave` sends `save_chapter_draft()` every 10 seconds and on blur → "Publish chapter" saves first, then `publish_chapter()` → `chapter_publish_now()` copies the draft, stamps the story and queues a `chapter_published` job → `get_story_page()` now shows the story to readers whose age `rating_allows()` → Manage chapters reorders with `move_chapter()` → a scheduled chapter goes live through `publish_due_chapters()`. `e2e/epic-s1-e3.spec.ts` walks it in the browser and `092-epic-s1-e3.test.sql` in the database.

<!-- Lane B: demo content (23 Oct 2026). -->
## Demo content (Lane B, 23 Oct 2026)

Thirty-six synthetic stories (and, once their texts arrive, about 20 public-domain classics) live as Markdown files and reach staging as one generated top-up:

```
content/demo-stories/demo-NN.md        front matter (writer, rating, cover, tags, blurb) + "## " chapters
content/classics/texts/classic-*.md    the same, plus author, author_died, source_edition
        │  npm run demo:build  →  scripts/build-demo-content.ts
        │     checks every rule (lengths, ratings, ș/ț, no HTML), fixed ids, refuses on any problem
        ▼
supabase/staging-topups/demo-content-2a.sql   pasted into staging's SQL editor; also runs locally
        │  creates the 5 synthetic writers + the classics account (the agreed exception), the stories,
        │  their tags (set_story_tags) and their chapters already published (check_chapter_text,
        ▼  count_words), with fixed ids so a second run adds nothing
public.stories, story_tags, chapters   read by Discover, the story page and the reader (Lane A)
```

- The rules the writers follow are in `content/demo-stories/README.md`; the five stories Robert reads whole are marked `sample: yes`.
- Tests: `scripts/build-demo-content.test.ts` (the parser, every rule, the SQL shape, and that the committed SQL matches the files).
- Classics show their real author (S1-E5-06, 25 Oct 2026): the classics stay owned by the classics account, and `stories.classic_author_id` points at `classic_authors` (name, year of death; public, no accounts). `story_writer_name()` puts the author on every byline (`story_card_json()`, `get_story_page()`, `get_chapter()`, `get_link_preview()`), and the story page shows the author's name and translator in the hero with no Follow or profile, and no writer's box (board B21, NEWLOOK-5a). The build writes each classic's author into part 2a and on its own into `supabase/staging-topups/classic-authors.sql`, for a staging database that already ran 2a. Staff add classics later with "Add a classic work" (S1-E11-16). Tests: `supabase/tests/database/158-classic-authors.test.sql`, `e2e/classic-authors.spec.ts`. Years before Christ (BC-YEARS, 27 Nov 2026): `classic_authors.died_year` and the first publication years may be negative, from -3000 with no year 0 (migration `20270205100824`); `src/lib/historicalYear.ts` writes them as "428 BC" or "428 î.Hr." and lets staff type "-428". Source and licence (CLASSIC-CREDIT, 28 Nov 2026; two rows in the box of facts since S1-E20-13): `ClassicCredit` shows "Source:" with the edition linked (or "Source to be added") and "Licence:", and the numbers say "In the library" and "Source" (`classicSourceShortName()`); `src/features/reading/lib/classicCredit.ts` works both out from the source link's host (Wikisource CC BY-SA 4.0, Standard Ebooks CC0, Project Gutenberg Australia a public-domain transcription).
- Authors with no year of death (LIVING-1, 16 Dec 2026): `classic_authors.died_year` may be null for a living or unknown author, such as a modern anthem's lyricist. The loader (`scripts/classics/load-classic.sql`) saves `"author_died": null` that way, `admin_add_classic_author()` treats "no year" as its own value, and Staff › Classics (`ClassicCard`, `ClassicAuthorFields`, `ClassicEditionsTable`) prints the name alone. Database test 535.
- Anthem flags (ANTHEM-FLAGS-1, 16 Dec 2026): `classic_works.anthem_kind` and `flag_country`, set by the loader (`scripts/classics/load-classic.sql`, Step 3e); `story_classic_author()` sends `anthem_flag` for an official national anthem only. `src/lib/anthemFlags.ts` lists the flags held in `public/flags/` (credits in `credits.json`); `coverLookOf()` puts the code on the cover choice, `DrawnCover` draws it (`.cover-flag` in `src/styles/index.css`, room from `coverFlagRoom()` in `src/lib/cover-title.ts`), and the story page adds `AnthemLine` (with `useAnthemFlagCredit`) and the "National anthem" fact.
- Cover colour from the pack (CLASSIC-COLOUR-1, 17 Dec 2026): a pack work's `"cover_colour"` (one of the twelve keys; "ink" for scripture) replaces the colour `classic_cover_colour()` picks from the ID. The loader's Step 3f calls `set_classic_cover_colour()`, which only the database owner may run, and writes the audit row. Database test 538.
- Part 2b, `supabase/staging-topups/demo-content-2b.sql` (TOOL-3), is hand-written and runs after 2a: follows, chapter likes, comments with some writer replies, emoji reactions and 30 days of read totals, made only by the active adult test accounts and never across a block. Every choice comes from an md5 of the story, chapter and person (`pg_temp.demo_number()`), so a second run makes the same choices and adds nothing. Each story gets a fixed popularity from its slug, so shelves and the ranking differ. Tests: `scripts/demo-content-2b.test.ts` (the file's shape) and `npm run demo:check-2b` (runs 2a and then 2b twice on the local database and checks the rules).

## Epic S1-E4 at a glance (checked by S1-E4-QA)

What the reading epic left in place. The epic report, `docs/epic-reports/S1-E4.md`, lists what works, the known gaps, the stubs still on and Lane A's by-hand list for staging.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | the reader `/s/<story>/<chapter>` (`ChapterReaderPage`), the teaser and "No preview for this story" on the same address for signed-out visitors (`TeaserPage`, `NoPreviewNotice`), all in `src/features/reading/` | 4-01a, 4-04 |
| Shared pieces | `ProtectedChapterText` and `CopyNotice` (copy off, Q9), `ChapterBannerSlot` (empty until S1-E12-01), `formatRomaniaShortDate()` and `dateLocaleFor()` in `src/lib/romania-time.ts` (British dates in English) | 4-06a, 4-01b, 4-01a |
| Hooks | `useChapter` (with `api/chapterPrefetch.ts`), `useRecordRead`, `useReadingProgress`, `useChapterBanner`, `useStoryPreview` | 4-01a, 4-01b, 4-04 |
| Server code | `functions/s/[[path]].ts` → `server/link-preview.ts` (Open Graph tags, JSON-LD, noindex); `public/link-previews/` from `scripts/make-link-preview-images.ts` | 4-04 |
| Tables | `chapter_reads` (daily totals per chapter, never who read) | 4-01a |
| Functions | `get_chapter()` (the teaser for visitors), `record_chapter_read()`, `get_link_preview()`, `is_blocked_with()` (a stub until S1-E5-05); internal `reader_visible_story()`, `teaser_of()`, `word_total()`; the setting `teaser_length` (600) | 4-01a, 4-04 |
| Tests | `supabase/tests/database/140` to `142` and `093` (the epic), `server/link-preview.test.ts`, `e2e/epic-s1-e4.spec.ts` and each story's spec (`chapter-reader`, `reader-performance`, `copy-protection`, `teaser`) | each story, S1-E4-QA |

**One main journey through the whole epic:** someone pastes `/s/<story>/<chapter>` into WhatsApp → the preview robot gets the page from `functions/s/[[path]].ts`, which asks `get_link_preview()` and writes the Open Graph tags (`server/link-preview.ts`) → a visitor opens it: the route's loader starts `get_chapter()` early (`prefetchChapter()`), which answers with `is_teaser` and the first 40 words (at most half the chapter) → `TeaserPage` shows the story card, the teaser (copy off) and "Log in to read on" → signed in, the same address gives the whole chapter in `ChapterReaderPage`; `useRecordRead` adds one to today's total in `chapter_reads`. `e2e/epic-s1-e4.spec.ts` walks it in the browser and `093-epic-s1-e4.test.sql` in the database.

## Epic S1-E6 at a glance (checked by S1-E6-QA)

What the comments, reactions and follows epic left in place. The epic report, `docs/epic-reports/S1-E6.md`, lists what works, the known gaps and the stubs still on.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | the like button and the comments under the chapter (`src/features/reading/components/LikeButton.tsx`, `src/features/comments/`), Follow on the writer's profile and the story page (`src/features/people/components/FollowButton.tsx`) | 6-03, 6-01, 6-02, 6-04, 6-05 |
| Tables | `chapter_likes`, `story_likes`, `comments`, `comment_reactions`, `comment_downvotes`, `follows_users`, `follows_stories`, `topic_follows` | each story |
| Functions | `like_chapter()`, `chapter_comments()`, `post_comment()`, `delete_comment()`, `react_to_comment()`, `downvote_comment()` (with `open_downvote_case()`), `follow_writer()`, `follow_story()`; every one asks `readable_chapter()` or the profile's rules first | each story |
| Jobs | `purge-deleted-comments` nightly; `post_comment()` queues `comment_posted` for notifications | 6-01 |
| Tests | `148`, `149`, `150`, `153`, `144` and `096` (the epic); `e2e/epic-s1-e6.spec.ts` and each story's spec | each story, S1-E6-QA |

**One main journey through the whole epic:** teacher opens `/s/<story>/<chapter>` → `ChapterComments` loads `CommentsSection` after the text → "Post comment" calls `post_comment()`, which asks `readable_chapter()` (rating, blocks, moderation) and `is_active_member()` before saving → the list reads again through `chapter_comments()`, each comment shaped by `comment_json()` with its reactions and `downvoted_by_me` → a heart goes through `react_to_comment()`, a downvote through `downvote_comment()`, which may open a `D-` case in the moderation queue. `e2e/epic-s1-e6.spec.ts` walks it in the browser and `096-epic-s1-e6.test.sql` in the database.

## Epic S1-E7 at a glance (checked by S1-E7-QA)

What the notifications epic left in place for March. The epic report is `docs/epic-reports/S1-E7.md`.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | the Inbox button in the top bar (`InboxHeaderLink`, NEWLOOK-9a) and the Inbox's notes at `/inbox?show=notes` (`/notifications` forwards there; `src/features/inbox/`) | 7-01 |
| Tables | `notifications` (the person told reads their own) | 7-01 |
| Functions | `notify()`, `run_notification_jobs()`, the triggers on `follows_users`, `comment_reactions` and `cases`; `my_notifications()`, `my_unread_notification_count()`, `mark_notifications_read()`; `notification_is_shown()` applies the reader's rules when they look | 7-01 |
| Jobs | `run-notification-jobs` every minute, `purge-old-notifications` nightly | 7-01 |
| Tests | `154` and `097` (the epic); `e2e/notifications.spec.ts`, `e2e/epic-s1-e7.spec.ts` | 7-01, S1-E7-QA |

**One main journey:** adult_writer presses Publish → `publish_chapter()` queues `chapter_published` → within a minute `run_notification_jobs()` gives each follower of the writer or the story one row → teacher's bell asks `my_unread_notification_count()` and shows 1 → the page lists "Lia Scrie published Chapter 2 of …" through `my_notifications()`, which leaves out anything teacher may not open → "Read now" opens the chapter and marks the row read.

## Epic S1-E5 at a glance (checked by S1-E5-QA)

What the discovery epic has in place. S1-E5-08, the public home page, and S1-E5-07, the seasonal doodle, came in CMS-1 (retired in NO-DOODLES); journey 6 of the check walks from the home page to a story. The epic report is `docs/epic-reports/S1-E5.md`.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/discover` (`DiscoverPage`), the See all, category, tag and writer list pages (`StoryListPage`) in `src/features/discovery/`; the writer profile `/u/:handle` in `src/features/people/`; the story numbers on the story page (`StoryAtGlance`) | 5-01, 5-09, 5-02, 5-03, 5-05 |
| Tables | `story_scores` (staff may read it); `blocks` (S1-E5-05); `story_row_entries` and `story_row_refreshes` (the copy behind the rows, closed to everyone) | 5-03, 5-05, 5-26 |
| Functions | `browse_stories()` with `listed_stories()`, `list_holds_story()`, `list_default_sort()`; `compute_story_scores()` and `story_signals()`; `get_writer_profile()`, `set_block()`; `get_story_page()`'s `stats` | 5-01, 5-02, 5-03, 5-05 |
| Settings | `discover_shelves` and `rising_writer_days` (public), `ranking_weight_*`, `ranking_half_life_days`, `ranking_window_days` | 5-03 |
| Jobs | `compute-story-scores`, 13 minutes past every hour; `refresh-story-row-entries`, every 10 minutes | 5-03, 5-26 |
| Tests | `151`, `152`, `155` and `098` (the epic); `e2e/discover.spec.ts`, `e2e/ranking.spec.ts`, `e2e/writer-profile.spec.ts`, `e2e/epic-s1-e5.spec.ts` | 5-01 to 5-09, S1-E5-QA |

**One main journey:** teacher likes a chapter in the reader (`like_chapter()`) → on the hour `compute_story_scores()` adds the like, halved for every 7 days of age, to the story's score → a visitor opens `/discover/c/fiction` → `StoryListPage` asks `browse_stories('category', 'fiction')` with no sort → `list_default_sort()` says popular → the story comes first, as long as `rating_allows()`, the blocks and the moderation checks let this reader see it.

## Epic S1-E15 at a glance (checked by S1-E15-QA)

What the March numbers epic left in place for March. The epic report is `docs/epic-reports/S1-E15.md`.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/staff/metrics` (`MarchNumbersPage`, `MarchTargetCard`, `CountryLists`; growth graphs in GROWTH-STATS-1) in `src/features/staff/components/metrics/` | 15-02 |
| Tables | `daily_metrics` (owner and admins read it); fed by `chapter_reads` (S1-E4-01a) | 15-02 |
| Functions | `compute_daily_metrics()`, `run_daily_metrics()`, `writers_published_by_market()`, `signed_up_reader_count()`, `return_rate_on()`, `admin_march_numbers()` | 15-02 |
| Settings | `march_target_writers`, `march_target_readers`, `march_target_return_rate`, `daily_metrics_keep_years` | 15-02 |
| Jobs | `count-daily-metrics`, 04:07 UTC every day | 15-02 |
| Tests | `156` and `099` (the epic); `lib/marchNumbers.test.ts`; `e2e/staff-metrics.spec.ts`, `e2e/epic-s1-e15.spec.ts` | 15-02, S1-E15-QA |

**One main journey:** teen_17 opens a chapter → `record_chapter_read()` adds one to the day's total in `chapter_reads`, keeping nothing about teen_17 → at 04:07 UTC `run_daily_metrics()` stores yesterday's totals in `daily_metrics` → the owner opens `/staff/metrics` → `useMarchNumbers` calls `admin_march_numbers()`, which checks `may_see_march_numbers()` and answers totals only.

## Epic S1-E10 at a glance (checked by S1-E10-QA)

What the Safety epic has in place so far. The epic report, `docs/epic-reports/S1-E10.md`, lists what works, the open Must stories, the known gaps and the stubs still on.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | the Report dialog (`src/features/reporting/`), the safety block (`src/features/safety/`), `/staff/moderation` and `/staff/moderation/cases/:id` (`src/features/moderation/`), the sanction notice (`src/features/account/`) | 10-01, 10-13a, 10-03a, 10-06 |
| Hooks | `useReportItem`, `useSafetyContacts`, `useVisitorCountry`, `useModerationQueue`, `useCase`, `useSanctions`, `useMySanctions` | each story |
| Tables | `reports`, `safety_contacts`, `safety_contact_gaps`, `report_reason_tiers`, `cases`, `case_actions`, `sanctions`, `banned_email_hashes`, `moderated_items` | each story |
| Functions | `report_item()`, `reportable_item_owner()`, `reportable_item_summary()`, `attach_report_to_case()`, `admin_moderation_queue()`, `admin_decide_case()`, `admin_apply_sanction()`, `admin_lift_sanction()`, `admin_pause_reporting()`, `is_moderated_away()`, `account_state()` (suspended, banned), `note_safety_contact_gap()` | each story |
| Tests | `supabase/tests/database/042` to `045` and `094` (the epic), `e2e/epic-s1-e10.spec.ts` and each story's spec | each story, S1-E10-QA |

**One main journey through the whole epic:** a reader presses `<ReportButton>` → `ReportDialog` shows the helplines (`SafetyContactsBlock`) and the reasons → `report_item()` stores the report and `attach_report_to_case()` opens or joins the item's case with its tier and deadline → the moderator opens `/staff/moderation`, the case page, and sends a decision → `admin_decide_case()` closes the case and calls `admin_apply_sanction()` → `account_state()` answers `suspended` and every write policy refuses → the person sees `SanctionNotice`. `e2e/epic-s1-e10.spec.ts` walks it.

**The help numbers in the apps (S1-E16-30):** the Report window shows `SafetyContactsBlock.kt`; "Wrong country?" opens `SafetyCountryPicker.kt` with the 21 countries of `SafetyCountries.kt`, the same list as `src/features/safety/lib/countries.ts` (`scripts/contracts/safety-countries.test.ts` compares them).

## Content settings, markets and languages (S1-E11-03, S1-E11-05; CMS-1a)

The owner and admins change how the platform works from `/staff/settings` (`src/features/settings/`), with no migration and no release.

- **Where it starts:** `SettingsPage` checks the person holds the `settings` area (`useMyStaffAccess`), then shows the sections: flags (`FlagsSection`), every named setting grouped by `lib/settingGroups.ts` (`ValueSettingsSection`), the Discover mix (`DiscoverMixEditor`), rate limits (`RateLimitsEditor`), categories, reserved names, the username word lists, and markets and languages (`MarketsSection`).
- **How one click travels:** an admin switches a flag → `useSettingsAdmin().change()` → `api/settingsAdmin.ts` → `admin_set_flag()` checks `staff_may('settings', 'act')`, updates `feature_flags` and writes `settings.flag` to `audit_log` with the before and after state, all in one transaction → the hook reads the flags again, and every other visitor's app re-reads public flags and settings within a minute (`useFeatureFlags`, `usePublicSettings`).
- **Keeping a value's shape:** `admin_set_setting()` asks `setting_value_problem()` first, so a number stays a number, nothing goes below zero, a list doesn't repeat an item and an object keeps its parts. The reason word comes back as the error's hint and `SettingsFailureNotice` words it.
- **Markets and languages:** `languages` (one row per BCP 47 code, with its status) and `staff_languages` (who reads what, set on Staff › Roles by `StaffLanguages`). `admin_set_language_status()` refuses to open a language no moderator reads; `admin_set_market()` refuses Ready or Open without the legal check, Open without an open language, and lets only the owner open a market. `markets.is_open` follows `markets.status` by trigger, so sign-up (S1-E2-10) is unchanged. Since S1-E3-01 (26 Nov 2026) a story's language no longer has to be open: see "A story in any language" below.
- **The Nordic markets and languages (MARKETS-2a):** Sweden, Denmark, Norway and Moldova arrive as closed markets, and Swedish, Danish and Norwegian Bokmål as closed interface languages. One list names the interface languages: `src/schemas/interfaceLanguages.ts` in the app and its twin `interface_language_codes()` in the database. The language menus offer only the open ones (`useOpenInterfaceLanguages` → `useLanguageOptions`), and `set_my_locale()` saves only an open one. On a first visit with no choice made in this browser, the browser's own language decides (LANG-3, replacing the country rule): `startingLanguageOf()` in `src/lib/language-preference.ts` starts the app in it (English or Romanian; the address's language when it names one; English otherwise), and `useFirstVisitLanguage` (in `AppLayout`) adds any other language once open (`lib/firstVisitLanguage.ts`). Nothing is saved. At a plain address a visitor reading in Romanian then moves to the `/ro` page (`LocalisedWebsiteLayout`, `AppPageLanguageLayout`). Missing Nordic keys read in English (`fallbackLng` in `src/lib/i18n.ts`). Emails, tickets, notices and statements stay in Romanian or English: `writtenLanguageFor()` and `written_language_for()` give a Nordic reader English.
- **Ten interface languages (S1-E18-01):** German, French, Spanish, Italian and Portuguese join as closed languages (migration 101358). How a language's text travels: `src/locales/<code>/*.json` → one file a language in `src/lib/other-languages/` → downloaded by `src/lib/i18n-loading.ts` when somebody reads in it, together with English, which stands in for each missing text. `server/start-files.ts` lists the files of a language that has texts, so the browser asks for them early. `scripts/check-other-languages.ts` checks the files (missing texts, plural forms, placeholders) and `scripts/contracts/staff-texts.ts` is the one list of staff texts, shared with the app texts. Staff write a text in any language in Interface text (`TextKeyEditor`), also one that isn't translated yet. The parent's and guardian's emails, `/llms.txt` and the legal pages' line name the open languages (`useEmailLanguage`, `languageNamesIn()`).
- **Languages I read (MARKETS-2c):** Settings › Language › Reading languages (`ReadingLanguagesSection` → `useReadingLanguages` → `set_my_reading_languages()` → `profiles.reading_languages`, private to the member). `useStoryShelf` and `useStoryList` ask `useReadingLanguageFilter()` for the languages: the saved pick, or the interface language plus English for a member, or only the language menu's language for a signed-out visitor. `languageFilterFor()` in `src/lib/storyListQuestion.ts` sends them as one comma-separated `language` filter to `browse_stories()` for Discover's lists, the genre and tag pages and See all (`followsReadingLanguages()`); a library, a reading list, a writer's page and search show every language. On See all the language drop-down starts on "Languages I read", and "Any language" (`?language=any`) turns the filter off. `listed_stories()` splits the filter on commas. Test: `358-reading-languages.test.sql`.
- **Popular in a country (MARKETS-2d):** Discover's Popular shelf (`PopularShelf`) and the Popular See all page carry a "Popular in" drop-down (`PopularInSelect`): "Everywhere" plus every country at least one confirmed member lives in (`member_country_codes()`, read through `popular_in_countries_with_members()` and `api/popularInCountries.ts`; Robert, 30 Nov 2026). The public setting `popular_in_countries` now only names the eleven focus markets, shown if that read fails. It starts on the reader's own country (`useStartingPopularIn()` → `useVisitorCountry`: the profile country, or the connection's when signed out). The choice goes to `browse_stories(popular_in => 'SE')` and into the address (`?country=SE`, or `everywhere`). `record_chapter_read()` also adds one to `chapter_reads_by_country` (a total per chapter, day and the reader's profile country, never who read); the hourly job `compute_story_country_scores()` turns each member country's reads, and the likes and comments of members whose profile is there, into `story_country_scores`. A story with fewer than 5 reads in a country isn't ranked there (`popular_in_minimum_readers`), and a country with fewer than 5 ranked stories shows the overall ranking: `popular_in` comes back null (`popular_in_minimum_stories`), nothing on the page explains it, and the drop-down stays away unless the reader picked that country (S1-E20-02). On a phone the drop-down's label is for screen readers only, because the heading beside it says the same, and a drop-down with no room goes under the heading (`ShelfHeader` in `Shelf.tsx`, S1-E18-22). Ratings, blocks and app-only rules stay in `listed_stories()`. Test: `359-popular-in-country.test.sql`, `442-popular-in-countries-with-members.test.sql`, `e2e/popular-in.spec.ts`.
- **A story in any language (S1-E3-01; Robert, 26 Nov 2026):** the `languages` table no longer limits what a story is written in. The writer picks from every ISO 639-1 language (every ISO 639-3 language since RTL-2, below): `src/lib/world-languages.ts` (the codes) → `useWorldLanguageChoices()` in `src/features/writing/hooks/useStoryFormOptions.ts` (names from the browser in the interface language, `languageChoices()` in `src/lib/language-names.ts`) → `LanguagePicker` (a search field above the drop-down) in `StoryBasicsSection` and `AddLanguageForm` → `create_story()`, `update_my_story()` or `add_story_language()` → `check_story_basics()` → `is_story_language_code()`, which accepts `world_language_codes()` (the same list; `src/lib/world-languages.test.ts` compares the two) or a row of `languages`. Readers' filters go the other way: `useLanguagesWrittenIn()` (`src/features/discovery/hooks/`) → `story_languages_written_in()`, the languages of the stories this reader may see (through `readable_language_editions()` and `listed_story_ids()`, so ratings, blocks, moderation and countries count; S1-E5-18 made it quick enough for 19,000 stories, and `608-language-filter.test.sql` holds it to the older rule), used by See all (`StoryListFilters`), Search (`SearchLanguageFilter`) and Reading languages. Who reads what (`StaffLanguages`) still offers only the table's languages. Tests: `418-story-any-language.test.sql`, `LanguagePicker.test.tsx`.
- **Any ISO 639-3 language (RTL-2; Robert, 30 Nov 2026):** the list above grew from the 182 ISO 639-1 codes to every ISO 639-3 language (7,863), two letters where ISO 639-1 has a code and three letters otherwise (`vec`, `nds`, `rup`, `prs`), the BCP 47 rule. `scripts/world-languages/generate-world-languages.ts` writes `src/lib/world-language-table.ts` (code and ISO English name) from the `iso-639-3` package, and with `--sql` prints the codes for a migration's `world_language_codes()`. `worldLanguageChoices()` names each language "Venetian (vec)": the browser's name in the interface language where it knows one, the ISO English name where it doesn't. `LanguagePicker` is now a typing box like Genres: a chip for the chosen language, a search field whose pop-up list offers `most_used_story_languages()` (through `useMostUsedStoryLanguages()`) while empty and up to 50 matches once typed (`lib/languagePickerChoices.ts`, every name folded once so a keystroke only compares text). `stories.language_code`, `classic_works.original_language` and `browse_stories()`'s "languages first" accept three letters. Staff type the language the same way where they pick one for a story: the Stories filter (an empty field means every language), a story's settings and a classic's new edition (`StaffStoryFiltersBar`, `StaffStorySettingsFields`, `ClassicEditionForm`), because a drop-down of 7,863 languages ran wider than a phone and was slow to draw. Tests: `448-story-iso-639-3-languages.test.sql`, `languagePickerChoices.test.ts`, `world-languages.test.ts`.
- **Tests:** `supabase/tests/database/170-settings-admin.test.sql`, `171-markets-and-languages.test.sql`, `356-nordic-languages.test.sql`, `e2e/settings-admin.spec.ts` and `e2e/nordic-languages.spec.ts`.

## The website CMS, notices and help (S1-E11-06, S1-E11-10, S1-E11-12, S1-E5-08; CMS-1b)

Website pages get their text only from the CMS, never from the locale files (decided 17 Oct 2026, 19:14). For March the content lives in the app's database behind one contract, `WebsiteContentStore` (`src/features/website/api/websiteContentStore.ts`), so moving it to the website's own database later swaps only the store.

- **Where it starts (visitors):** every website page lives at its plain address in English and at `/<language>/…` in any other language (LANG-1): `/` (or `/ro`) is `WebsiteHomePage`, `/help` is `HelpCentrePage`, `/help/:slug` is `HelpPageView` and `/c/:slug` a landing page, all inside `LocalisedWebsiteLayout`. `NoticeStrip` sits in `AppLayout` above every page; a notice whose `audience` is `members` shows only to signed-in people (NOTICE-1), one without an audience to everyone. Each reads through `useWebsiteContent(kind, schema)` → `appDatabaseStore().readLive()` → `website_content()`, which takes the wanted language before English and the country's own wording before the shared page, and shows a translation only when it is finished (`cms_is_fully_translated()`); until then the visitor gets the whole English page (LOCALISE-2). A failed read falls back to the last copy the browser saw (`lib/lastKnownContent.ts`). See "Website addresses" below.
- **Where it starts (staff):** `/staff/website`, `/staff/website/notices` and `/staff/website/help` are `WebsiteAdminPage`, open to the owner and admins only (`staff_may('website_cms', 'act')`). Staff pick the language at the side (`PagePlacePicker`: one page per entry, edited in the picked language; "Country wording" stays on "Every country" unless one country needs its own), edit with counted fields and a live preview, then save a draft or publish with a "show from" date (`PublishControls`).
- **How one click travels:** Publish → `useWebsiteEditor().act({ kind: 'publish', draft })` → `admin_save_cms_draft()` then `admin_publish_cms_version()`. The second checks the role, asks `cms_content_problems()` for empty, too-long or broken-link fields (refused with the list as the error's hint, read back by `websiteErrorFrom()` and shown under each field), marks the version published and writes `website.published` to `audit_log` with the before and after copy, in one transaction.
- **One table:** `cms_versions` holds every version of every kind (home page, notice, help page, question): one draft per entry, published versions with their "show from" date, and removals. Version 1 (the 16 Oct 2026 copy) is seeded by `…_s1_e11_06_website_content_v1.sql` with no `user_id`.
- **The landing page (NEWLOOK-3b; board A02):** `WebsiteHomePage` shows, in the order of the drawing of 23 Dec 2026 (S1-E11-85), `LandingHero` (title, buttons, note and `LandingPassagePanel`), `LandingFacts`, `LandingStoryParts` (tabs with `LandingPartPicture` beside the words), `TrendingShelf`, `LandingSteps` (the thread between the steps is `useThreadReveal`), `CompletedShelf`, `LandingStay`, "Before you join" (the questions; the first one, "What is …?", only here) and `LandingClosing` (the last band), all in `src/features/website/components/landing/` and `HomeShelves.tsx`; what classes can't say is in `LandingStyles`; no adverts on this page. The passage is `useLandingPassage` → `landing_passage()` (a random paragraph or stanza of 12 to 60 words, a stanza with its lines (S1-E5-20), from any chapter of a classic rated for all ages or 13+, never one hidden in a country, class-only, app-only or removed; `landing_paragraphs()` splits the chapter, `passage_reads_alone()` leaves out a paragraph that isn't whole sentences or holds the title or the author's name, and the genres and tags in the settings `guess_game_hidden_genres` and `guess_game_hidden_tags` (Staff › Settings › Content), anthems and classics without a genre stay out; S1-E11-113; so do chapters with a word of `guess_game_hidden_chapters` in the title, such as Notes or Preface, and paragraphs with a note mark or words about the printed book; S1-E5-54), and "Another passage" asks again, skipping the story shown. Since HERO-1 it also returns `choices`, the answer and two other classics' titles in random order, which `LandingPassageGuess` turns into "Which story is this?" (three titles A, B, C, no score; Robert, 4 Dec 2026 and 12 Dec 2026, 04:51 UTC); with fewer than three the panel keeps the title and author line. `LandingFacts` holds the faces strip (HERO-2): `useWritingRightNow` → `writing_right_now()` (members with a chapter draft saved or a chapter published in the last 7 days; Robert, 12 Dec 2026 as a total, and up to six faces of adults with a profile open to everyone and "Show me in Writing right now" on, never staff, the classics account, sanctioned members or blocks either way; nothing while the flag `writing_now_row` is off), with the switch `WritingNowSwitch` in Settings › Privacy (`set_shows_in_writing_now()`, `profiles.shows_in_writing_now`). Tests: `511-writing-right-now.test.sql`. A shelf on this page shows at most one Bible and one anthem (`oneOfAKind()`, `src/features/discovery/lib/`). The small editor's Prose/Poem/Play choice and Aa text-size button work (BUGS, 12 Dec 2026; `LandingWriteSketch.test.tsx`), the layout also changes the title's prompt, the field's look (`tmc-poem`, `tmc-play`) and the bar (`sketchToolsByLayout`: prose has Bold, Italic, Heading, Quote, List, Scene break, Link and Undo, no Picture; a poem Poem title, Stanza break and Centre, with Enter for a new line and Enter twice for a new stanza; a play Act, Scene, Character and Direction, `lib/sketchLayoutCommands.ts`; Robert, 12 and 13 Dec 2026): the story field is a small TipTap editor loaded on its own (`LandingSketchEditor`, so the first load stays the same), `lib/sketchEditor.ts` runs the chapter editor's formatting and turns the text into chapter Markdown, and Join free keeps it with `keepFormattedSketch()` (`src/lib/keptSketch.ts`), so the draft opens in Write formatted. Recipe and How-to add their boxes (`LandingSketchFields`, `lib/sketchFields.ts`). The blocks read the optional `heroNote`, `factsLine`, `storyParts`, `steps`, `stay` and `closing` of the home page; `cms_home_page_problems()` checks them through `cms_landing_parts_problems()`, `cms_landing_lists_problems()` and `cms_home_added_problems()` (the marked line, the class tools and the last band), and the retired LOOK-2/LOOK-3 fields (points, reasons, safety lines, bands) only when an older version still holds them (`cms_home_retired_problems()`); `cms_is_fully_translated()` skips those retired fields for a new-look page (`supabase/migrations/…_newlook_3b_landing.sql`). The first HTML's words (`visibleWordsOf()` in `server/website-head.ts`) follow the same blocks. Tests: `643-new-home-page.test.sql`, `473-newlook-landing.test.sql`, `src/features/website/lib/sketchWords.test.ts`, `server/website-head.test.ts` and `e2e/home-hero.spec.ts`.
- **The home headline (HEADLINE-1; canvas Version 57, Robert, 11 Dec 2026):** the hero's h1 is `HeadlineLines`, which puts each sentence of `headlineFirst` on its own line (`sentencesOf()` in `src/lib/sentences.ts`) and `headlineSecond` last in raspberry, so "Read more. Write more." / "Talk about it." shows as three lines. The words live in version 1 of the home page, rewritten by `…_headline1_home_v57.sql`, which also replaces the note under the buttons and adds the search description. Tests: `HeadlineLines.test.tsx`, `505-headline1-home-v57.test.sql`.
- **Split headings (SPLIT-HEADINGS; canvas Version 107, Robert, 14 Dec 2026):** a section heading in its own column beside a FAQ, a form or another widget breaks into balanced lines of at most three words from 1024 px. `splitHeadingLines()` (`src/lib/splitHeadingLines.ts`) picks the lines and `SplitHeadingWords` (`src/components/ui/SplitHeadingWords.tsx`) draws them inside the h2 with breaks hidden below 1024 px; used by the home page's questions, `LandingQuestions`, `FirstChapterBlock` and `TryEditorBlock`. Full-width headings and hero titles don't use it. Test: `splitHeadingLines.test.ts`.
- **Help in six groups (S1-E20-04; approved by Robert, 31 Dec 2026):** `help_groups` and `help_page_places` keep each help page's group, its place and the three pages of the yellow note once for every language. `website_content('help_page')` adds them to each page, so the apps get the groups too. `HelpCentrePage` draws `HelpNote` and `HelpGroups` (`lib/helpOrder.ts` sorts). Staff choose in Website › Help: `HelpGroupField` and `HelpNotePicker`, through `useHelpPlaces`, `admin_set_help_group()` and `admin_set_help_note()`.
- **The glass public pages (G5b):** `QuestionList` gives its questions one `name`, so only one opens at a time, and `QuestionsStructuredData` adds schema.org FAQPage data beside it (`lib/faqStructuredData.ts`, plain text from `lib/cmsPlainText.ts`). `HelpCentrePage` has a search field that narrows `HelpTopicTiles` and the questions in the browser (`lib/helpSearch.ts`, no request), and `HelpStillStuck` beside the questions. `HelpPageView` adds a breadcrumb and "Updated … · N min read" (`readingMinutes`). Since NEWLOOK-12b (boards J25, J26) Help opens with a lilac band holding the heading and the 64 px search field (`SearchInput isLarge`), `HelpStillStuck` is a box with Ask for help, Contact us and Report something (compact beside a help page), and a help page sits beside an "In this page" box whose links jump to the ids `CmsMarkdown` puts on each section heading (`lib/cmsHeadings.ts`). The home questions add "Something else?" links; the contact page adds `ContactOtherWays` (`src/features/contact/`).
- **Tests:** `supabase/tests/database/172-website-cms.test.sql`, `e2e/website-cms.spec.ts`, `301-home-rights-card.test.sql`, `e2e/home-hero.spec.ts` and the unit tests in `src/features/website/lib/`. LOCALISE-1: `373-one-page-per-entry.test.sql`, `src/lib/websitePlace.test.ts`, `e2e/localised-pages.spec.ts`.
- **Website addresses (LANG-1, replacing LOCALISE-1):** `src/lib/websitePlace.ts` is the one place that reads and writes the language at the start of an address (`placeOfPath`, `pageLanguageOf`, `pathWithoutPlace`, `pathAtPlace`, `olderAddressForward`, `pagePathOf`); the app and the server share it. English needs no prefix; every other language does. The router has one website tree for `/` and one per language (`websiteLanguageRoute` in `src/app/router.tsx`). `LocalisedWebsiteLayout` checks the language is English or offered by a market (else "page not found") and keeps the address and the interface in the same language. A page whose words aren't written in the address's language yet shows the English ones, names the plain address as its canonical link and lists no other language (S1-E18-02), so search engines never see the English page twice. Older `/<country>/<language>/…` addresses forward: `OlderAddressForward` in the app and a 301 from `server/localised-page-function.ts` (served by `functions/<language>/` and the old `functions/<country>/` files). `pageAlternates()` in `server/website-head.ts` writes one hreflang per listed language plus x-default (English). Inside website pages, on the landing pages' buttons and in the footer, links go through `WebsiteLink` (or `useWebsiteLink()`), so a reader stays in their language, also when the link opens Contact us, Discover or the forums list (`/ro/contact`; S1-E11-86); `CmsMarkdown` uses it for the links staff write, which stay written without a place (`/help/reporting`). The Legal centre keeps `/legal/...`.
- **App page addresses (LANG-2):** Discover, its named, category, genre and tag lists, the forums list and Contact us are English at the plain address (`/discover/g/romance`), Romanian under `/ro` (`/ro/discover/g/romance`) and in every other open language behind its code (S1-E18-02; see "A new language in search" below). `src/lib/appPageLanguages.ts` lists the languages and the pages (`isAppPagePath`); `inEveryAppPageLanguage()` in `src/app/router.tsx` copies their routes under each language, inside `AppPageLanguageLayout` (`src/features/discovery/components/`), which switches a signed-out visitor with no language chosen to the address's language on the page the visit starts on. On the server `server/language-pages-function.ts` (served by one small file a language, `functions/ro/[[path]].ts` and so on) sends `/ro/discover…`, `/ro/forums`, `/ro/contact` and `/ro/legal/…` to the same functions as the English pages; `server/app-page-language.ts` gives `server/app-page-head.ts` and `server/list-page-head.ts` the language, the canonical address and the hreflang links (each open language, x-default English). English pages carry the researched search words ("free", "online", "no download") from `src/locales/en/seo.json` and `searchPages.json`; `withAppPageLanguageCopies()` in `server/sitemap.ts` lists each page's copies in the other open languages after it.
- **A new language in search (S1-E18-02):** when staff open a language in Settings, its pages need nothing else to be found. `website_places()` offers every open interface language in every open market (`supabase/migrations/…_s1_e18_02_languages_in_search.sql`), and `server/open-languages.ts` reads that list and keeps it ten minutes. The heads name the language in their hreflang links, the sitemap lists its addresses and the home page's data names it. While a language is closed its addresses lead to the plain ones (302, `closedLanguageForward()` in `server/app-page-language.ts`) and nothing names them. The words of the first HTML come from `server/page-texts.ts`: a new language adds one line there, and `server/page-texts.test.ts` fails when its files are written and the line is missing. `src/lib/otherLanguageTexts.ts` holds the texts for the word files the browser shares (`listFormWords.ts`, `searchTitleWords.ts`, `pageHeadWords.ts`), so a reader downloads only their own language. A word that isn't translated reads in English, never in Romanian. Landing pages (`/c/…`): see the next point. Tests: `672-languages-in-search.test.sql`, `server/open-languages.test.ts`, `server/language-pages.test.ts`, `e2e/languages-in-search.spec.ts`.
- **A landing page in a new language (S1-E18-21):** put the language's words beside `ro` and `en` in each block (`"sv": {…}`, the same fields as `en`), in the editor (Language beside English) or in a migration that updates `landing_page_versions.content`. Nothing else is needed: a trigger (`set_landing_page_languages()`) refuses a code outside `interface_language_codes()` and works out `landing_page_versions.languages`, the languages with every text in place (`landing_missing_words()` names what is left; the search fields may stay empty). A reader asks with `landingPageArguments()` (`src/lib/landingPageRead.ts`, shared by the browser, `server/start-data.ts` and `server/landing-preview.ts`), and `landing_page(page_slug, wanted_language)` sends their language only when it is complete and open; otherwise they read the whole English page (`landingLanguageShown()`). An unfinished language never stops staff from publishing; a finished one is checked with the same rules as Romanian (`landing_language_problems()`). Drawn link cards and the titles staff see in lists stay English and Romanian. Migration `…_s1_e18_21_landing_pages_every_language.sql`; tests `671-landing-page-languages.test.sql`, `src/features/landing-pages/lib/editedLanguages.test.ts`, `server/landing-preview.test.ts`, `e2e/landing-page-languages.spec.ts`.
- **Form words on list pages (SEARCHWORDS-1):** `src/lib/listFormWords.ts` gives each category and genre page its form (fiction, poetry, drama, non-fiction; a genre's from `genres.group_key`) and the words people search with, from `searchPages.json` (`formWords`, `formWordsShort`). `server/list-page-head.ts` puts them in the first HTML's title and description ("Romance: stories and novels · Read free online"), and `useListSearchName` gives the browser's title the same words. The visible heading stays the name alone.
- **Genre words (SEARCHWORDS-2):** about fifty genres have the words people search with in `searchPages.json` (`listPages.genreWords`, keyed by genre slug: "romance novels, love stories…", "elegies, sad poems…"). `formWordsOf()` in `server/list-page-head.ts` puts them in the genre page's description in place of the form words; any other genre keeps its form's words.
- **Lists people search for examples of (S1-E5-36, 26 Dec 2026):** Sonnets, Fables and Haiku say "examples" in their title too ("Sonnets: poems and examples"). The words are `listPages.genreTitleWords` in `searchPages.json`, read by `listSearchName()` in `src/lib/listFormWords.ts`, so the first HTML and the browser's title match. A genre without an entry keeps its form's words.
- **Legal page addresses (S1-E14-10):** the legal pages follow the rule of the app pages above: English at the plain address (`/legal/terms`), Romanian under `/ro` (`/ro/legal/terms`) and any other open language behind its code, from the same list in `src/lib/appPageLanguages.ts`.
- **Moods (MOODS-1):** twelve moods in `public.moods` (Feel-good, Sad, Scary, Raw, Twisty, Dark, Hopeful, Cozy, Funny, Romantic, Tense, Nostalgic), up to two per story in `stories.mood_slugs`, saved by `set_my_story_moods()` (`supabase/migrations/20270205101220_moods1_story_moods.sql`). The writer ticks them in `MoodPickerField` (new story step 2 and story settings) through `api/moods.ts` and `useMoods`; `story_list_moods()` lists the moods in use for the Discover filter that comes next.
- **Mood filter (MOODS-2):** `browse_stories()` takes `mood_slug` (`supabase/migrations/20270205101221_moods2_mood_filter.sql`), the address carries `?mood=` (`lib/listAddresses.ts`), and "Filter and sort" offers only the moods in use through `MoodFilterSelect` and `useStoryListMoods` → `story_list_moods()`.
- **Mood in Search (S1-E5-16):** the search page's filters have the same Mood drop-down, `src/features/search/components/SearchMoodFilter.tsx`, on the same `mood_slug` filter and `?mood=` address. It offers all twelve moods from the `moods` table (`useMoods`), not only those in use, because `story_list_moods()` reads the whole library and search must not get slower; an empty result says "… with these filters" and Clear filters (`withoutFilters()` in `lib/searchFilters.ts`) takes every filter off.
- **Mood pages (MOODS-3):** `/discover/m/<mood>` ("Sad: stories and poems") is the popular list with its mood fixed by the path, like a genre page: `listFromParams()` and `pinnedLabelOf()` (`hooks/useGenrePage.ts`) on the screen; `functions/discover/m/[mood].ts` → `server/list-page-head.ts` → `story_list_search_head('mood', …)` for the first HTML, with each mood's search words in `searchPages.json` (`listPages.moodWords`); `sitemap_entries()` step 15 lists every mood page with one listed story (`supabase/migrations/20270205101222_moods3_mood_pages.sql`). The stories are checked as one set, by `searchable_stories_among()`, because every visitor of a list page waits for this answer (S1-E5-19); it holds the same rule as `story_is_searchable()`, so change both together.
- **Story page words from labels (STORYLABELS-1):** `story_genre_name()` names a story's first genre (else its first recommended tag) and `story_search_tags()` lists its genres, moods and tags, both in the story's language (`supabase/migrations/20270205101223_storylabels1_story_page_words.sql`); `get_link_preview()` passes them to `server/link-preview.ts` (title, description, keywords, JSON-LD) and to the story footer.
- **Saved-search pages (SAVED-1; Robert, 17 Dec 2026, proposal 4 of the genres and tags doc):** every combination of two or three of Discover's filters, always in the order form, genre, mood, has one address (`/discover/poetry/sad`, `/discover/romance/sad`, `/discover/fiction/romance/sad`; `savedSearchPath()` and `parseSavedSearchSegments()` in `src/lib/savedSearch.ts`). On the screen the routes `/discover/:first/:second[/:third]` open `StoryListPage`, which reads the filters back with the moods list (`hooks/useSavedSearchPage.ts`) and pins them like a genre page (`withPinnedFilters()` and `genrePageMove()` in `hooks/useGenrePage.ts`: a filter change on a genre, mood or saved-search page opens the new combination's own address). On Cloudflare `functions/discover/[first]/[second].ts` and `[third].ts` (and `/ro/…` through `server/language-pages-function.ts`) run `server/list-page-head.ts` → `server/saved-search-head.ts` → `saved_search_head()`; the title is "Sad poems and verse" (`savedSearchName()` in `src/lib/listFormWords.ts`). A page is listed from 1 story (`tag_page_story_minimum()` is now 1 for every list page, Robert: "Google decides"), and `sitemap_entries()` step 16 lists every combination real stories fill (`saved_search_paths()`, `supabase/migrations/20270205101225_saved1_saved_search_pages.sql`).
- **SEO-PASS-1 (18 Dec 2026, the search skills' review pass):** a saved-search page's one heading is its search name ("Sad poems and verse", `listWebsiteHead()` and `useSavedSearchTitle()`), not the labels joined by a dot; every list page search engines may list carries CollectionPage, ItemList and BreadcrumbList JSON-LD tied to the website's `#website` id (`server/list-page-data.ts`); a book page's first HTML holds its "More like this" links (`server/story-more-links.ts`: `story_list_links()` then `saved_search_head()` for each name, asked through `findMoreLinks` by `server/link-preview.ts`); and the English story statement reads "a lyric poem", not "a lyric poetry poem" (`tidyGenreTypeWords()` in `src/lib/story-statement.ts`).
- **More like this (MORELINKS-1; Robert, 17 Dec 2026, proposal 4 of the genres and tags doc):** the story page's left column lists the saved-search pages its own labels lead to ("Sad poems and verse"): `StoryMoreLinks` → `useStoryListLinks` → `api/storyListLinks.ts` → `story_list_links()` (`supabase/migrations/20270205101226_morelinks1_story_list_links.sql`), which answers only for a story search engines may list and only with listed pages (the form with each mood, the form with the first genre, then form, genre and first mood). Each link's name is `savedSearchName()`, its address `savedSearchPath()`. Test: `supabase/tests/database/551-morelinks1-story-list-links.test.sql`.
- **Mood hint from tags (MOODHINT-1, proposal 5):** under the tag box, `MoodTagHint` offers to tick a mood when a typed tag names one ("#trist" → Sad), from the fixed English and Romanian word lists in `src/features/writing/lib/moodFromTags.ts`; the tag itself stays.
- **Classics' moods (CLASSICMOODS-1, proposal 6):** `content/classics/tags/mood-rules.tsv` says which genre or tag gives which mood; `scripts/classics/build-tags-sql.py` works out up to two per work and `scripts/classics/tag-classic.sql` saves them in `stories.mood_slugs` (and the work's language editions) in the Load classics workflow's tags mode.
- **Tag links (TAGLINKS-1):** staff link an approved tag to a genre (open to every age) and a mood in Staff › Tags (`components/staff/TagLinkFields.tsx`, the new Approved view at `/staff/tags/approved`); `admin_link_tag()` saves `tags.genre_slug` and `tags.mood_slug` and logs `tag.linked`, `tag_link_suggestion()` prefills the drop-downs, and `story_genre_name()` and `story_search_tags()` add the linked words to a story page's search title, keywords and JSON-LD (`supabase/migrations/20270205101224_taglinks1_tag_genre_mood_links.sql`).
- **One page, many languages (LOCALISE-1):** in `cms_versions` a row with no `market_code` is the shared page every country sees; a row with one is that country's own wording. The shared page takes every interface language (`languages.is_interface`). English must be complete; any other language may leave fields empty once the English page exists (`cms_content_problems()`). In TypeScript "every country" is the empty text `everyCountry` (`api/websiteContentStore.ts`).
- **Addresses with no page (S1-E1-13):** `server/missing-page.ts` answers 404 with noindex, and the app with its "Page not found" screen, for an unknown help page, guide, landing page, category or tag and for an unknown address under a language. An app page that has no address in that language forwards (302) to its plain one (`/ro/search` to `/search`); `src/lib/plainPageStarts.ts` lists those pages and a test compares it with the router. Any other unknown address still goes out with 200 through `public/_redirects`, and `NotFoundPage` writes the noindex tag itself.
- **The title of the spaces list (S1-E11-58):** `functions/spaces/[[path]].ts` sends `/spaces` through `server/app-page-head.ts`, which writes "Spaces · Book clubs and writing groups" and the site's name from `spaces.json` and `seo.json`; one space's own page keeps `server/space-head.ts`.
- **Final addresses for search engines (S1-E11-62):** the database still lists the website's pages with a country in front (`/ro/en/guides`); `withFinalAddresses()` in `server/sitemap.ts` turns each into the address the page lives at (`/guides`) and lists it once. `functions/en/[[path]].ts` forwards `/en/…` to the plain address (301), and `withFilledWords()` in `server/website-head.ts` puts the site's name where staff wrote `{{productName}}`.
- **Search tags for the new addresses:** `server/website-head.ts` reads the place from the address, writes the canonical link (always the address with the place) and one `hreflang` link per open language of each open market (`website_places()`), plus an `x-default` link to Romania's English page for visitors from countries not open yet (SITEMAP-2); `sitemap_entries()` lists the same addresses. On Cloudflare each market has a one-line file, `functions/<country>/[[path]].ts`, that re-exports `server/localised-page-function.ts`. **Adding a market means adding its file**; until then its pages open in the app without search and share tags.

## Interface text and email templates (S1-E11-18, S1-E11-19; CMS-1c)

Admins change the app's own words, and the Auth emails', from Staff › Website without a release. The locale files stay the default and what `npm run i18n:check` checks; overrides live in `interface_text_overrides`, one version per key and BCP 47 locale.

- **Where it starts (the app):** `src/main.tsx` calls `installInterfaceTextOverrides()` (`src/lib/interface-text-overrides.ts`) right after the translations start. In the background it reads `published_interface_text(locale)` once per language and writes each override over the file text; a namespace that loads later gets its overrides when it is added. If the read fails, the file text stays.
- **Where it starts (staff):** `/staff/website/interface-text` and `/staff/website/emails` (`src/features/interface-text/`). The key list comes from the bundled locale files (`lib/localeCatalogue.ts`), so the admin site can't invent a key.
- **How one click travels:** Publish → `useInterfaceTextEditor().act()` → `admin_save_interface_text()` (checks the role, refuses an empty text, changed placeholders or the literal product name, fixes ş and ţ) → `admin_publish_interface_text()` (logs `interface_text.published` with the before and after text) → every visitor's app shows it on its next load.
- **Emails:** `functions/api/send-email.ts` → `server/send-email.ts` is the Supabase Auth Send Email hook: it checks the Standard Webhooks signature, picks the email and language, lays the `email:` overrides over `email.json` and sends through Brevo. Every link opens our own site (`VITE_BRAND_SITE_DOMAIN`: `/auth/confirm`, `/reset-password`), never the Auth address Supabase sends as `site_url`; a change of email sends `token` to the current address and `token_new` to the new one (Supabase's names are reversed). It is switched on by hand (GO-LIVE); until then Auth uses `supabase/templates/`.
- **Branded HTML emails (boards E01 to E05):** every Auth and notification email has a plain-text part and an HTML part drawn by `server/email-layout.ts`: a 600 px table layout on the lilac band #F6F1FB (the new look's board E01 since NEWLOOK-13a), the PNG logo (`public/brand/email-logo.png`, by the site's absolute address) and the product name in Funnel Display, one white card (#E6DCEF edge, 16 px corners) with the heading in Literata, one raspberry button (#CA064B, 12 px corners) with the full link as text under it, and a footer where the company name links to `companySiteUrl` and "Questions? Write to …" names the support address (both from the brand config). The link note is also the hidden preheader. The words are the same `email.json` keys with the admins' overrides (`pasteLink` and `questions` are shared ones); a line that ends in `{{link}}` becomes a link or the button's label. `scripts/build-auth-email-templates.ts` draws `supabase/templates/` with the same layout. Notification emails keep their one-click unsubscribe link and headers; Auth emails never have them. Every other email has the same layout through `server/letter-email.ts` (27 Nov 2026): parent consent and the spotlight question, the data request emails to parents, the teacher check, support tickets, the opening list, the waitlist alert to staff, moderation decisions, and the Contact us and public notice acknowledgements. Those emails are written as lines of text, so `letterEmail()` turns the same lines into the card (the subject as heading, the first "words: address" line as the one button, any other address as a link) and keeps the plain text exactly as before; the legal acknowledgements and decisions, whose words are written in code, go through `withLetterLayout()`, which reads the paragraphs back from the finished text. The staff copies of Contact us and removal orders stay plain.
- **Tests:** `supabase/tests/database/173-interface-text.test.sql`, `e2e/interface-text.spec.ts`, `server/send-email.test.ts`, `server/email-layout.test.ts` and the unit tests next to each file.


## Logo and emblem (BRAND-1a, BRAND-1b)

The owner and admins upload a logo and an emblem for the light and the night theme; the emblem is also the browser tab icon (Robert, 4 Nov 2026). An empty slot shows the bundled default from `public/brand/`: the sleeping cat curled into a G (Robert, 11 Nov 2026, LOGO-2: Revolver in the main look with a Revolver wordmark, the tab icon Revolver in a light browser and white in a dark one, and the black `emblem-stamp.svg` only for stamps), shown in the app and staff headers and the staff footer through `BrandMark` and alone in the member footer through `FooterEmblem`, and the product name as text for the logo.

- **Where it starts (staff):** `/staff/website/branding` is `BrandingTab` inside `WebsiteAdminPage` (`src/features/branding/`). Each slot is a `BrandSlotCard` with a `BrandSlotPreview` on its theme's page colour.
- **How one click travels:** "Upload a picture" → `useBrandUpload(slot)` → `uploadBrandPicture()` (private `brand-assets` bucket, folder = the slot) → `register_brand_picture()` → the picture check → `admin_set_brand_asset(slot, picture)` (logs `website.brand_asset_set`). Staff uploaded it, so it skips the moderator step once the check passes (`picture_needs_person()`, G12a); a picture the check flags still waits for one. "Use the default" → `admin_clear_brand_asset()` (logs `website.brand_asset_cleared`).
- **What everyone reads:** `brand_assets_published()`: per slot, the newest picture once approved, otherwise the earlier approved one (`brand_shown_picture()`), so the logo never drops to the default while a new one is moderated.
- **Where it shows (BRAND-1b):** `TopBar` draws `BrandMark`: the emblem (decorative, `alt=""`) and the name as text, or an uploaded logo with the name as its alt text. Both theme versions are in the page and `.tmc-light-only` / `.tmc-night-only` (`src/styles/index.css`) show one. `BrandTabIcon` (in `AppLayout` and `StaffLayout`) swaps the `<link rel="icon" data-brand-icon>` tags that `index.html` starts with (the bundled cat, light and dark by the browser's own mode). Both read `useBrandAssets()` → `fetchPublishedBrand()` → `brand_assets_published()` plus a signed address per picture, read again every 50 minutes; until then, or if the read fails, the defaults show.
- **Tables:** `brand_assets` (one row per slot: `picture_id`, `earlier_picture_id`, who chose it).

**Seasonal looks (bundle G12a, removed).** The seasonal themes, the Staff › Website › Seasonal looks tab, `admin_set_seasonal_look_dates()` and the `seasonal_look_dates` setting were removed in the flat themes bundle, part 3 (`supabase/migrations/20270205100430_flat3_remove_seasonal_looks.sql`). Earlier `website.seasonal_looks` rows stay in the audit log.

**Genre and tag page backgrounds (bundle G12b).** Staff › Website › Genre and tag pages (`/staff/website/list-pages`, `ListBackgroundsTab`, `ListBackgroundRows` and `ListBackgroundEditor` in `src/features/website/components/staff/`) chooses the deep band at the top of a genre or tag page, for every market ("Everywhere") or one.
- **How one click travels:** Save background → `useSaveListBackground()` → `saveListBackground()` (`api/staff/listPageBackgrounds.ts`) → `admin_set_list_page_background()` (owner or admin; a real genre or approved tag through `list_page_target()`, a real market, one of the six band colours; logs `website.list_background_set`). "Use the default" → `admin_clear_list_page_background()`.
- **What visitors read:** `StoryListHeader` asks `useListPageBackground()` → `fetchListPageBackground()` (`src/features/discovery/api/listPageBackground.ts`) → `list_page_background(kind, key, country)`: the market's own colour, else the one for every market, else null (a genre keeps its accent from `categoryAccents.ts`; a tag keeps the plain heading). The country comes from `useVisitorCountry()`.
- **Table:** `list_page_backgrounds` (one row per genre or tag and market; `user_id` is the admin who chose it, left out of Download my data with its reason). Only owner and admins read it; visitors get only the colour name.
- **Tests:** `supabase/tests/database/290-brand-assets.test.sql`, `e2e/brand-assets.spec.ts`.

**The line under a genre or tag title (BOOKS-A06, BOOKS-A09).** Under the backgrounds, the same tab has "Lines under the title" (`ListLinesSection` and `ListLineForm`): one short sentence per genre or tag and language, as boards A06 ("Maps, magic and long journeys.") and A09 draw it. Website text comes only from staff, never from the locale files (decided 17 Oct 2026, 19:14).
- **How one click travels:** Save line → `useSaveListPageLine()` → `saveListPageLine()` (`api/staff/listPageLines.ts`) → `admin_set_list_page_line(kind, key, language, line)` (owner or admin; a real genre or approved tag through `list_page_target()`, a language from `languages`, at most 200 characters; an empty line takes it off; logs `website.list_line_set` only when the line changed). The card lists the saved lines through `admin_list_page_lines()`.
- **What visitors read:** `StoryListHeader`'s `ListHeading` asks `useListPageLine()` → `fetchListPageLine()` (`src/features/discovery/api/listPageLine.ts`) → `list_page_line(kind, key, page_language)`: `{line, language}` in the page's language, else in English (LOCALISE-1), else null. The line leads the lead under the title in place of the list's own sentence, with `lang` set to the language it is written in.
- **Table:** `list_page_lines` (one row per genre or tag and language; `user_id` is the admin who wrote it, left out of Download my data with its reason).
- **Tests:** `supabase/tests/database/408-list-page-lines.test.sql`, `e2e/list-page-lines.spec.ts`.

## Landing pages (S1-E11-14; CONTESTS-13a1)

A landing page is a page at its own address, `/c/<name>`, for a contest, a campaign or some information. Admins build it from fixed blocks (hero, text, key dates, who can enter, prize, how to enter, rules, questions and answers) in Romanian and English side by side; there is no free HTML and no colour of their own, only four brand themes.

- **Where it starts (visitors):** `/c/:slug` is `LandingPageScreen` (`src/features/landing-pages/`). `usePublicLandingPage()` → `fetchPublicLandingPage()` → `landing_page(slug)`, which returns the live version (never a draft or a scheduled one) with `state` "live", or "ended" from its take-down date; an archived page, or one with nothing live, is Not found. `LandingPageView` draws `LandingHero` (since NEWLOOK-3d, board A10 of the website new look: the kicker, the one h1 in Literata with its raspberry second line, the Join button and a quiet "How it works", the staff's optional note, and the live count in a yellow box from `useLandingWordsThisMonth()` → `landing_words_this_month()` with the writers from `useLandingWritersThisMonth()` → `landing_writers_this_month()`, both read every minute and silent under five writers), then `LandingBlockView` for each block (the Steps block repeats the hero's `LandingJoinButton`; Questions is `LandingQuestions`, which open and close), in the visitor's interface language. A visitor's Join button opens `/sign-up?next=<the hero's link>`; `SignUpPage` keeps that path (`features/auth/lib/pathAfterSignUp.ts`) and `OnboardingSteps` opens it when setup is done, instead of Discover. Tests: `supabase/tests/database/406-landing-hero-live-count.test.sql`, `474-newlook-campaign-board-parts.test.sql`, `e2e/landing-campaign.spec.ts`.
- **Where it starts (staff):** `/staff/website/landing-pages` is `LandingPagesTab` inside `WebsiteAdminPage` (owner and admins), and `/staff/landing-pages` (`LandingPagesAdminPage`) for anyone with the landing pages area (S1-E11-34). `NewLandingPageForm` → `admin_create_landing_page()` (refuses a badly formed, reserved or taken address). `?page=<id>` opens `LandingPageEditor`: the form (`LandingEditorForm`: the theme chips, the list of blocks (`BlockListRow` with Edit, Up, Down and Remove, and a "Needs a fix" pill) beside the one open block (`BlockCard`, "Editing block 2 of 5" and Next, since G12c), `BlockLanguageColumn` for each language, `BlockSharedFields`, `QuestionItemsFields`, `AddBlockRow`), a phone and desktop `LandingPreview`, `LandingPublishBar` and `LandingVersionHistory`.
- **How one click travels:** Publish → `useLandingPageEditor().act({ kind: 'publish', draft })` → `admin_save_landing_page_draft()` then `admin_publish_landing_page()`, which asks `landing_page_problems()` for what is missing (a hero first, every required field in both languages, a contest's key dates and Rules link, dates in order) and refuses with the list as the hint, which `labelOfField()` turns into "Block 3: Rules, English: Link text". The limits live twice, in `src/schemas/landingPages.ts` (`landingFieldRules`) and `landing_block_field_rules()`, so the counters and the server agree. Each create, publish, restore and archive writes `landing_page.*` to `audit_log`.
- **Tables:** `landing_pages` (address, type, archived) and `landing_page_versions` (one draft per page, published versions with "show from" and "take down on"). `c` is a reserved name, so no username can take the address.
- **Tests:** `supabase/tests/database/261-landing-pages.test.sql`, `e2e/landing-pages.spec.ts`, `src/features/landing-pages/lib/blocks.test.ts`.
- **The footer's pages:** "About the apps" (`/c/apps`) and "For partners" (`/c/partners`) in `footerColumns` (`src/app/navigation.ts`) are information landing pages seeded live by `supabase/migrations/20270205100553_books_footer_apps_partners_pages.sql`, which runs the same publish checks first; staff rewrite them like any other page. "About us" (`/c/about`, bundle ABOUT-1) is seeded the same way by `…_about1_about_us_page.sql`; `/about` forwards there (`public/_redirects` and the router). Its words store the product name as `{{productName}}`, which `fetchPublicLandingPage()` fills from the brand config (`lib/brandWords.ts`). Tests: `412-footer-pages.test.sql`, `419-about-us-page.test.sql`, `e2e/footer-pages.spec.ts`.
- **The About us page (ABOUT-3):** `/c/about` is still a landing page, but nine block kinds of its own draw it (listed in `landingBlockKinds`, `src/schemas/landingPages.ts`, and `aboutKinds`, `lib/heroLook.ts`): `LandingBlockView` → `familyBlockView()` → the lazy `components/about/AboutBlockView.tsx`, which picks `MissionValuesBlock`, `NameMeaningsBlock`, `FounderStoryBlock`, `PersonFactsBlock`, `BigNumbersBlock`, `GoalCardsBlock`, `JourneyBlock`, `IconTilesBlock` or `HelpBandBlock`. Their lists are typed one item a line (`lib/aboutLines.ts` reads them: `icon | title | words`, `goal | words`, `when | title | words | now`); the database checks the same lines (`landing_about_problems()` and `landing_about_lines_problems()`, called from `landing_block_extra_problems()`), so a line naming an icon, photo or goal the page doesn't have can't be published. Icons are `AboutIcon` (Lucide line icons copied as SVG, rule 16). The hero's `showcase` value `cover_wall` draws `CoverWallHero` → `useAboutCoverWall()` → `about_cover_wall()` (up to 18 public covers rated for everyone, members' and classics, in random order; at most one anthem and one work per writer or classic author since ABOUT-5b), and `lib/arrangeCoverWall.ts` keeps two covers of one colour from touching. The wall draws its covers twice so it can drift for ever; both copies are links, the second out of the Tab order and hidden from screen readers. `JourneyBlock` keeps the open stops in `hooks/useJourneyStops.ts` and draws the thread with `JourneyThreadLine`, whose `hooks/useJourneyGlide.ts` measures the stops, lets the line glide after the reader and opens each stop as the line reaches its dot (the sums are in `lib/journeyGlide.ts`; under reduced motion the line stands still and nothing opens by itself). `LandingPageView` marks the article `data-about-page`, so `AboutMotionStyles` can take the edge off every grey box on this page only (board v5.6). "Follow the thread" scrolls the first dot onto the tip (`journeyTipShare`) and focuses its stop. Pictures are in `public/about/`. `server/landing-preview.ts` fills `{{productName}}` in the page's link preview (`landingPreviewWithSiteName()`). Goal 5's card carries `data-contrast-exception`, the one place `e2e/support/accessibility.ts` skips the contrast rule. A button's words take the plain form of a brand token (`fillBrandTokensPlain()`), never a Markdown link. The page ends with its live numbers (S1-E5-15), which no staff member types: `LandingPageScreen` → the lazy `AboutNumbers` → `about_page_numbers()`, one line that `count_about_page_numbers()` replaces every 10 minutes (pg_cron). Seeded by `…101303_about3_about_us_rebuild.sql`, changed by `…101339_about5_about_us_after_the_first_look.sql`. Tests: `419-about-us-page.test.sql`, `563-about3-about-sections.test.sql`, `576-about5-cover-wall-and-words.test.sql`, `e2e/about-page.spec.ts`, `lib/journeyGlide.test.ts`, `lib/arrangeCoverWall.test.ts`, `lib/aboutLines.test.ts`, `lib/heroLook.test.ts`, `server/landing-preview.test.ts`.
- **The product pages (S1-E11-92; Plays first):** `/c/plays` is a landing page whose hero has the `showcase` value `tool`: `LandingHero` → the lazy `components/tools/ToolHero.tsx`, a tinted band that also draws the page's try box (its partner, `partnerKinds` in `lib/heroLook.ts`). The other blocks (`toolKinds`) go `LandingBlockView` → the lazy `components/tools/ToolBlockView.tsx` → `PictureCardsBlock` (lines read by `lib/pictureCardLines.ts`), `RenameCastBlock` (on `TryBand`), `TryPlayBlock` `MoreLinksBlock` ("More to try", up to three links read by `lib/moreLinkLines.ts`, above the last band of five public pages; S1-E11-100) or `ClosingBlock`. Both play boxes read the text with `lib/typedPlay.ts`, which asks the editor's own `pastedParagraphToPlay()`, and draw it with `PlayLines` in the reader's play classes. `hooks/useTriedValue.ts` keeps what a visitor typed while the tab is open; nothing is stored or sent. `ThreadSteps` and `ClosingBand` (`src/features/website/components/landing/`) are shared with the home page. In the database, `landing_tool_field_rules()` and `landing_tool_problems()` hold the new blocks' rules, called from `landing_block_field_rules()` and `landing_block_extra_problems()`. To add a product page: add its try box's kind to `src/schemas/landingPages.ts`, `heroLook.ts`, `ToolBlockView.tsx` and `landing_tool_field_rules()`, then seed the page in a migration. `server/landing-words.ts` writes the text of every landing page into its first HTML. Tests: `649-plays-page-and-tool-blocks.test.sql`, `components/tools/ToolBlocks.test.tsx`, `lib/typedPlay.test.ts`, `lib/pictureCardLines.test.ts`, `server/landing-preview.test.ts`, `e2e/plays-page.spec.ts`; for the links `657-more-to-try-links.test.sql` and `e2e/menu-footer.spec.ts`.
- **The Write page (S1-E11-93):** `/c/write` has the `tool` hero too; its try box is the page's `try_editor` block, drawn there by `TryEditorTool` (the home page's `LandingWriteSketch` with `isWide`). `ThreeWaysBlock` splits each sheet's small line at its middot (`splitMeta()`). `AtlasMapBlock` shows Story Atlas with a sample story from the CMS: `lib/atlasSample.ts` reads the lines, `lib/atlasSampleCast.ts` turns them into Story Atlas's own `StoryCast`, and the lazy `AtlasMapSample` draws them with the real `RelationshipMap`, so a change to the planner's map shows on the public page too. `PictureCardNote` draws each card's note; a card line may end in its own tint. A closing band's `closing_picture` picks one of four pictures (`ClosingBand`; files in `public/landing/` and `public/about/`). Later pages replace a live page with `pg_temp.publish_page()`, as in the migration `…_s1_e11_93_write_page.sql`: it keeps the page's "More to try" box. Tests: `650-write-page.test.sql`, `components/tools/WritePageBlocks.test.tsx`, `lib/atlasSample.test.ts`, `e2e/write-page.spec.ts`.
- **The Cookbooks page (S1-E11-99):** `/c/cookbooks` is new. Its hero's try box is the `try_recipe` block: `TryRecipeSample` uses the recipe reader's own servings buttons and sums (`RecipeServingsScaler`, `ingredientAmountText()`), so a change to the reader shows here too. The `cook_view` block draws the cook view's own step, `CookStepPanel` (`src/features/reading/recipe/`, shared with `CookView`), and `guide_card` lists what a how-to guide needs; both sit in a `SplitBand` (words on one side, a card on the other), which later pages reuse. `lib/recipeSample.ts` reads the lines staff type. The two recipe parts load as chunks of their own, so the other product pages don't carry the recipe texts. The migration adds a link to a live page's "More to try" box with `pg_temp.add_more_link()`.
- **The Story Atlas page (S1-E11-97):** `/c/story-atlas` is new, and the Write menu, the footer, Write and Plays now link to it instead of to the Help page. Its hero's try box is the `try_atlas` block: `TryAtlasBlock` holds the tabs and `TryAtlasPanel` (a lazy chunk with the planner's texts) draws the open part from `components/tools/plan/`: the relationship map is the real one (`AtlasMapSample`), a chapter is the board's own `BoardCardFace`, a face is `CharacterFace`; the character list, the world entry and the notes repeat the planner's look, because its own rows save to the database. The `plan_share` block shows the characters up to the chapter a reader reached. `lib/planSample.ts` reads the lines staff type, and `landing_plan_sample_problems()` checks them. A questions block may have a `note` under the contact address. To point a live page's links somewhere else, copy `pg_temp.relink_page()` from the migration. The map in it fits from 1280 px (S1-E11-103); under that it scrolls inside its own box, by keyboard too.
- **The Read page (S1-E11-94):** `/c/read` was rebuilt from Anna's drawing. Its hero's try box is the `try_reader` block: `TryReaderBlock` loads `TryReaderSample` (a lazy chunk with the reader's settings texts), which draws a passage with the reader's own Paper, Typeface and Text size controls (`ReadingSettingsBarGroups`) and look (`readingPageFor`, `readingTextStyle`), and a bookmark on the pressed line. The picks live in the tab (`useTriedValue`) and never touch the saved reading settings. `classics_languages` shows the first words of classics, one language at a time; each panel has its own `lang`. `trending_row` and `completed_row` are the site's shelves (`HomeShelves`) with the page's own titles. `lib/readingSample.ts` reads the lines staff type, and `landing_reading_sample_problems()` checks them.
- **The Together page (S1-E11-95):** `/c/together` was rebuilt from the drawing. Its hero's try box is the `try_comments` block (`TryCommentsBlock`): each line of the story is a button, and the pressed one shows its comments in a region that screen readers announce. The pressed line lives in the tab (`useTriedValue`); nothing is sent. `two_lists` (`TwoListsBlock`) draws two lists side by side, each with a link to a page of ours. `lib/talkLines.ts` reads the lines staff type, `landing_together_problems()` checks them, and `server/landing-words.ts` puts every comment in the first HTML.
- **The Classes page (S1-E11-96):** `/c/teachers` was rebuilt from the drawing. Its hero's box is the `class_room` block (`ClassRoomBlock`): a class with one assignment, every word from the CMS. `class_points` (`ClassPointsBlock`) lets a visitor give points with the live rules, 3 a chapter and 10 a week. `try_certificate` (`TryCertificateBlock`) loads the live `CertificateSheet` with the teacher's own choices of color and pattern (`CertificateColourChoices`, `CertificatePatternChoice`); its `sample` prop swaps in a stand-in crest and drops the link to the check. The choices live in the tab (`useTriedValue`); nothing is sent. `lib/classLines.ts` reads the lines staff type, `landing_class_problems()` checks them, and `server/landing-words.ts` puts the words in the first HTML. The `timeline` block now draws tinted, numbered cards, and a `closing` band can have a button of its own. Under the first four weeks, the `more_links` block `teachers-reading` links to the Fables, Fairy tales and Short stories lists (S1-E5-37); it is ordinary CMS content, so staff can change or remove it. In the first HTML, `server/landing-words.ts` writes every `more_links` name as an ordinary link in the page's language.
- **The Book clubs page (S1-E11-98):** `/c/book-clubs` is new. Its hero's box is the `try_space` block (`TrySpaceBlock`), which loads `TrySpaceSample` with the spaces' own `SpaceBannerChoice`, `SpaceBannerBand`, `SpaceFacts` and `SpaceRulesCard`; `SampleSpaceJoin` says what `SpaceJoinActions` says after a press, but changes only the box. The name, the color and the way to join live in the tab (`useTriedValue`); nothing is sent. `lib/spaceLines.ts` reads the threads staff type, `landing_space_problems()` checks them, and `server/landing-words.ts` puts the words in the first HTML. Read and Together link to it.
- **American spelling (S1-E18-19):** the English texts say color, center and organize. `scripts/check-american-spelling.ts` runs inside `npm run i18n:check` and fails when a British word comes back in `src/locales/en`; a new word is one line there. In the database, `english_spelling_pairs()` holds the words the two spellings write differently and `english_spellings()` gives a search term or a tag in both. `search_query()`, `search_tags()`, `search_spaces()`, `search_filter_words()` and `tag_for_name()` read it, so "colour" finds "color" and a writer who types "humour" gets the tag Humor. An old tag address (`/discover/t/Humour`) finds the tag too, and `handleListPage()` (`server/list-page-head.ts`) forwards it with a 301. The texts of Help, guides and landing pages were copied into new versions by the migration `…101441_s1_e18_19_american_spelling.sql`.
- **Joined tags (S1-E18-39):** two tags that mean the same in two languages ("winter" and "iarnă") are one tag. `join_tags(kept, old)` moves the stories, follows, picked topics and page texts, deletes the old tag and remembers it in `joined_tags`, with its names, and in `joined_tag_stories`, with its stories, so a wrong join can be undone. `tag_for_name()`, `topic_ids_of()` and `story_list_search_head()` read `joined_tags`: a writer who types the old name gets the tag that stayed, and `handleListPage()` forwards the old address with a 301. To join another pair, call `join_tags()` in a new migration, the way the end of `…101616_s1_e18_39_joined_tags.sql` does, and write the names in every language there. Release it while no classics load runs. Test `710`.
- **The page about retelling The Wonderful Wizard of Oz (S1-E11-101):** the migration `…101521_s1_e11_101_oz_page.sql` publishes the campaign page `/c/retell-the-wonderful-wizard-of-oz`, made only of blocks the page builder already has. Its version waits for 1 January 2027 (`show_from`; S1-E11-111 moved it from 4 January) and holds the words of every language of the site. In a database without the classic, the page leaves its cover out. The same migration switches `prompt_picks` off, unless staff set it themselves. It adds no writing prompt: those come with S1-E11-104. A later migration, `…101551_s1_e11_109_oz_page_names_the_book.sql`, gave the page, its prompt and the guide on story structure the book's full title and moved the page to this address. Staff change the page in the page builder.
- **The menus' landing pages (LANDING-CTA; boards A10d to A10g):** each visitor menu in `visitorMenus` (`src/app/navigation.ts`) opens its landing page first: About reading (`/c/read`), About writing (`/c/write`), About the community (`/c/together`) and For teachers (`/c/teachers`), seeded live by `…_landing_pages_write_read_together_classes.sql` with the same publish checks. Each hero shows the product: its `showcase` field picks one of four drawings in `components/showcase/` (`LandingShowcase` → `ShowcaseEditor`, `ShowcaseReader` (in the night tokens), `ShowcaseForum` or `ShowcaseClassSpace`), real HTML drawn from the hero's `showcase_*` words (`lib/showcaseLines.ts`: one person a line as "name: words", "> " highlights) and one `role="img"` named by `showcase_alt`, which `landing_block_extra_problems()` requires in both languages. A hero's `button_direct` sends visitors straight to its link (Start reading to Discover, Write to us to Contact us) instead of Sign up first. Two blocks a visitor can use before joining: `try_editor` (`TryEditorBlock`, the home page's `LandingWriteSketch`, nothing saved) and `first_chapter` (`FirstChapterBlock`, a random all-ages classic's opening through `useLandingPassage(language, 'opening')` → `first_chapter_passage()`, S1-E11-113, with "Another one"). A quote may carry a `note`, which puts it on a paper card with the note beside it. The steps repeat the main button only on a page without its own call to action. Staff pick the picture and the direct button in `HeroShowcaseFields`. Tests: `520-landing-pages-cta.test.sql`, `lib/showcaseLines.test.ts`, `components/showcase/LandingShowcase.test.tsx`, `LandingJoinButton.test.tsx`, `FirstChapterBlock.test.tsx`, `e2e/landing-cta-pages.spec.ts`.
- **Halved copy and live facts (LANDING-FIX-1a; Robert, 14 Dec 2026):** `{{classicsCount}}` in landing or home copy is filled with the real number of public classics: `fetchPublicLandingPage()` reads `landing_classics_count()` beside the page and `withBrandWords()` → `fillClassicsCount()` (`lib/classicsCount.ts`) writes "4,475" ("4.475 de" in Romanian), or "thousands of" when there is none; the home page's stay cards read it through `useLandingClassicsCount()`. A call to action with `offer_line: true` shows `OfferClosingLine` (`features/join-prompt`) above its button: the live offer banner line for visitors from `useVisitorOfferLine()`, gone after its end date or when the `offer_banner` flag is off; the home steps show it too. `LandingHero` puts the raspberry line on its own line when the title is a finished sentence (`lib/heroTitle.ts`), and `LandingQuestions` adds FAQ structured data (`faqStructuredDataOf()`). The home page's line above the title is optional (`cms_home_page_problems()`). Tests: `525-landing-fix-1a.test.sql`, `lib/classicsCount.test.ts`, `lib/heroTitle.test.ts`.
- **One look per page (LANDING-FIX-1b; Robert, 14 Dec 2026):** `LandingHero` picks the hero by its product picture (`lib/heroLook.ts` `heroLookOf()`): `EditorHero` (for the product picture `editor`, pink, the try-it editor `LandingWriteSketch` filling two thirds; Write used it until S1-E11-93), `ReaderHero` (Read, sky, `FirstChapterPaper` with a Night switch that sets `data-theme="night"` on the paper only), `TintedHero` (Together yellow; Classes Isabelline with the class space in a laptop frame) and the older `OpenHero` for contests and campaigns; all share `HeroText` (title, intro, the hero's `facts`, buttons, note). `LandingPageView` hands the hero its "partner" (`heroPartnerOf()`: the page's `try_editor` or `first_chapter` block) and leaves it out of the list. `LandingBlockView` draws the signature blocks through `SignatureBlockView` (`ThreeWaysBlock`, the home shelves `TrendingShelf`/`CompletedShelf`, `NoticeboardBlock`, `TimelineBlock` and `FactsTableBlock`); their line-by-line fields are read by `lib/signatureLines.ts` and checked by `landing_signature_problems()` → `landing_lines_problem()`. Tests: `529-landing-fix-1b.test.sql`, `lib/heroLook.test.ts`, `lib/signatureLines.test.ts`, `components/SignatureBlocks.test.tsx`, `components/LandingPageView.test.tsx`, `e2e/landing-cta-pages.spec.ts`.

### Pictures and featured stories (CONTESTS-13a2a)

- **Pictures:** a Hero or Text block may hold one picture. `BlockPictureField` → `useLandingPictureUpload()` → `uploadLandingPicture()` puts it in the private `landing-pictures` bucket (only owner and admins may upload, `landing_picture_upload_allowed()`), then `register_landing_picture()` starts the usual picture check. A landing picture skips the moderator step once the check passes, because staff upload it (`picture_needs_person()`, G12a), and `landing_picture_problems()` refuses to publish until it is cleared and has alt text in both languages. The editor polls `admin_landing_picture_states()` every 15 seconds while a picture isn't ready.
- **Featured stories:** a `featured` block picks 1 to 12 stories by address or one approved tag. `landing_featured_cards()` reads them through `listed_stories()` (moderation, restriction, class-only, blocks and the reader's rating) and then keeps only ratings for the youngest group the page is for (`landing_youngest_ratings()`, 13 to 15 when there is no Who can enter block). `FeaturedStoriesBlock` draws them as a `Shelf`.
- **The public read:** `landing_page()` now also returns `pictures` (only visible ones, `landing_page_pictures()`) and `featured` (cards per block id); `fetchPublicLandingPage()` returns them as `extras`.
- **Tests:** `supabase/tests/database/262-landing-pictures-featured.test.sql`, `e2e/landing-pictures-featured.spec.ts`.

### Remind me (CONTESTS-13a2b)

- **The block:** a `remind_me` block (heading and optional intro) needs a Key dates block on the page, one per page (`landing_page_problems()`). `landing_page()` returns `reminder` ({opens_on, is_open, is_set} for this reader, `landing_reminder_json()`), so `usePublicLandingPage()` keeps its cache per signed-in person.
- **How one tap travels:** `RemindMeBlock` → `useLandingReminder()` → `setLandingReminder()` → `set_landing_reminder(slug, wanted)`, which asks a visitor to log in (hint `sign_in`), refuses once entries are open (`already_open`) and adds or removes the reader's one row in `landing_page_reminders` (RLS: a reader reads their own; nobody writes directly).
- **The job:** `send_landing_reminders()` runs every hour (pg_cron `send-landing-reminders`). On the day entries open (Romanian time) it calls `notify()` once per reminder with the kind `landing_entries_open` and marks it sent; no email (the kind has no email default). `notification_json()` adds `landing_page` (address and both titles), and `landingEntriesOpenText()` names the page in the reader's language and links to `/c/<slug>`.
- **Tests:** `supabase/tests/database/263-landing-remind-me.test.sql`, `e2e/landing-remind-me.spec.ts`.

### Link previews and links to landing pages (CONTESTS-13a2c)

- **Shared links:** `functions/c/[[path]].ts` on Cloudflare (and `server/pages-functions-plugin.ts` locally) hands `/c/<name>` to `handleLandingLink()` in `server/landing-preview.ts`, which reads the public `landing_page()` and writes the hero's title and introduction (Romanian at a Romanian address, English anywhere else), the Open Graph and Twitter tags and the theme's picture from `public/link-previews/` into index.html. Since SEO-FIX-1 (Search Console, 4 Dec 2026) it also sets `<html lang>`, writes the hero's words into the app's root as real text, and names the page's own address with its place as canonical; the older `/c/<name>` points to `/ro/en/c/<name>` (`landingCanonicalOf()`). A page with nothing live gets noindex; if the database can't be reached the page goes out unchanged.
- **Links from the CMS:** `cms_link_problems()` accepts `/c/<name>` in a notice, a help page or an answer while that landing page exists and isn't archived.
- **Tests:** `server/landing-preview.test.ts`, `supabase/tests/database/264-landing-page-links.test.sql`, `e2e/landing-link-preview.spec.ts`.
- **How long a page waits for the database (S1-E1-05):** `server/page-read.ts`. The page server reads each page's title and first words from the database before the page goes out. One page waits 6 seconds in total for all those reads: the Pages Function starts the time with `pageReadLimit()` and hands it on in the database settings (`giveUp`), and every head file reads through `readForPage()`. When the time is up, the read throws and the handler sends `standInPage()`: the app's page with the standard title, `Cache-Control: no-store`, never noindex (a space's page keeps its noindex, because a private space must not be listed) and never the title of a story whose rules weren't read. The sitemap, robots.txt and llms.txt read through `readForCrawlerFile()` (20 seconds), and the sitemap then answers 503. Tests: `server/page-read.test.ts`, which also fails when a page file reads without the limit.
- **Search and share tags for the home page and help pages (S1-E11-37, SEO-1b):** `functions/index.ts` ("/") and `functions/help/[[path]].ts` share `server/website-head-function.ts`, which hands the request to `handleWebsitePage()` in `server/website-head.ts` (locally, `server/pages-functions-plugin.ts` does the same). It reads the public `website_content()` for the visitor's country and writes the title, description, canonical link, page language and Open Graph and Twitter tags into index.html. The help centre itself (`/help`, `/ro/help`, `help_home`) has no CMS words: `server/help-home-head.ts` takes its heading and introduction from the ro and en locale files (SEO-FIX-1, after Google reported it as a duplicate with no canonical). Staff's search fields (`search` in `homePageContentSchema` and `helpPageContentSchema`, edited in `SearchFieldsBox`, checked by `cms_search_problems()`) win; empty ones fall back to the page's own words. The `<title>` is marked `data-page-head`, and `useServerHeadReset` in `AppLayout` puts the site's name back on the next screen. Tests: `server/website-head.test.ts`, `src/app/shell/useServerHeadReset.test.tsx`, `supabase/tests/database/366-page-search-fields.test.sql`, `e2e/website-head.spec.ts`.
- **Search titles of 50 to 60 characters (SEO-FIX-4; Bing Webmaster Tools, 14 Dec 2026):** every public page's `<title>` is built by one rule, `fitSearchTitle()` in `src/lib/searchTitle.ts`: the page's own title first, then the words for its kind of page from `src/locales/<language>/seo.json` (`titleExtras`: help, guides, Read, Together) while the whole stays within 60 characters, then the site's name (always after a title shorter than 50). The server uses it in `documentTitleOf()` (`server/website-head.ts`, so the home page, help and guides), `server/app-page-head.ts` (Read and Together), and `server/landing-preview.ts` (a story or chapter has its own rule since FOOTER-SEO-1 part 3, `src/lib/workCredit.ts`); the screens use the same rule through `<SearchTitle>` (`src/components/ui/SearchTitle.tsx`) and `useSearchTitle()`, and Staff › Website › Search and sharing shows it (`searchPageReport.ts`). The home page's tab is staff's search title or, when empty, its headline (never the site's name alone); migration `…_seo_fix_4_home_search_title.sql` fills the English and Romanian search titles where staff left them empty. The home page's first HTML also carries the four tabs of "Everything a story needs", the facts line and the "Before you join" questions with their answers (`homeQuestionsOf()`), so search engines read more than the hero; tokens only the live page fills (`{{classicsCount}}`) are left out (`withoutTokens()`). Tests: `src/lib/searchTitle.test.ts`, `server/website-head.test.ts`, `supabase/tests/database/526-seo-fix-4-home-search-title.test.sql`, `e2e/home.spec.ts`, `e2e/website-head.spec.ts`.
- **Category, tag, legal, contact and profile pages for search engines (SEO-FIX-5; Robert, 14 Dec 2026: made automatically, so new categories and tags get them by themselves):** `server/list-page-head.ts` (Cloudflare: `functions/discover/c/[slug].ts`, `functions/discover/t/[tag].ts`) asks `story_list_search_head()` (migration `…_seo_fix_5_list_pages_in_search.sql`) for a category's or approved tag's listed story count, staff's line and newest 12 listed stories, and writes the title (`titleExtras.category` / `tag`, with `titleExtrasShort` for long category names), a description (staff's line, or `listPages` in `searchPages.json` with the newest titles) and the heading, description and story links into the first HTML. A tag page with fewer than `tag_page_story_minimum()` (5; 1 since SAVED-1) listed stories, a category with none, or an unknown list says noindex. `server/legal-head.ts` (`functions/legal/[document].ts`) writes a legal document's newest live text as plain paragraphs, English at `/legal/<document>` and Romanian at `/ro/legal/<document>` (S1-E14-10), with the brand values filled in and no drafting notes, between Cloudflare's `email_off` marks so the contact email is readable without JavaScript (S1-E14-20), and forwards `/legal/cookies` to section 7 of the privacy notice; `server/app-page-head.ts` now also covers `/contact` (`functions/contact.ts`); `profileTitle()` in `server/profile-head.ts` adds the profile words. `sitemap_entries()` gains step 12 (tag pages with at least 5 listed stories, addresses encoded by `url_path_segment()` like `encodeURIComponent()`) and step 13 (every legal document with a live version). The screens use the same titles (`StoryListPage`, `LegalCentrePage`, `ContactPage`, `WriterProfilePage`). Tests: `server/list-page-head.test.ts`, `server/legal-head.test.ts`, `server/app-page-head.test.ts`, `supabase/tests/database/527-seo-fix-5-list-pages-in-search.test.sql`.
- **Genre pages for search engines (SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added later, made by template from the database, no AI):** `/discover/g/<genre>` is the popular list with its genre fixed by the path (`listFromParams()`, `genrePageAddress()` in `src/features/discovery/lib/listAddresses.ts`; `useGenreTitle()` and `useListChange()` in `src/features/discovery/hooks/useGenrePage.ts` name it from the `genres` table and keep the genre in the path when filters change). On Cloudflare `functions/discover/g/[genre].ts` runs `server/list-page-head.ts`, which asks `story_list_search_head('genre', slug)` (migration `…_seo_fix_6_genre_pages.sql`) for the genre's Romanian name and listed stories; the title uses `titleExtras.genre` and the description `listPages.genre`. Only genres for every age get a head; fewer than `tag_page_story_minimum()` (5; 1 since SAVED-1) listed stories says noindex. `sitemap_entries()` gains step 14 (genre pages with at least that many listed stories). Tests: `server/list-page-head.test.ts`, `supabase/tests/database/528-seo-fix-6-genre-pages.test.sql`.
- **Search and share tags for Discover and the forums' list (SEO-FIX-2):** `functions/discover/index.ts` ("/discover" only) and the first step of `functions/forums/[[path]].ts` ("/forums" only) hand the request to `handleAppPage()` in `server/app-page-head.ts` (locally, `server/pages-functions-plugin.ts`). It reads no database: the title, description and heading are the Romanian interface text the screens show (`discovery:discover.title` and `intro`, `forums:title` and `intro`), the canonical link is the page's own address, and the heading and introduction go into the app's root as real text. It reuses the tag writers in `server/website-head.ts`. Tests: `server/app-page-head.test.ts`.
- **A classic chapter's text in the first HTML (SEO-FIX-2):** for a chapter search engines may list (a classic's, read whole, not hidden in any country; `isIndexable()`), `handleSharedLink()` in `server/link-preview.ts` asks `fetchChapterBody()` in `server/chapter-text-html.ts` for the text through the public `get_chapter()` (the visitor's read; it writes nothing) and puts an `<article>` with the heading and one paragraph per block into the app's root, before the story statement. A writer's chapter, a teaser, an 18+ or app-only chapter and a shared passage never get it; if the read fails, the page goes out without it. Tests: `server/chapter-text-html.test.ts`.
- **IndexNow for Bing and the other IndexNow engines (INDEXNOW-1):** `.github/workflows/indexnow.yml` runs `scripts/indexnow-submit.ts` every hour (and by hand, with "Send every address" for a full run). It reads the live sitemap, keeps the addresses changed in the last two days that no earlier run sent with the same day (a sent log kept in the Actions cache), checks that the live `/indexnow-key.txt` matches `public/indexnow-key.txt`, and posts them to api.indexnow.org in batches of 10,000. When the sitemap names no file, the run stops and leaves the sent log as it was (S1-E1-23). It sends only what the sitemap lists, reads no database and needs no secret. Tests: `scripts/indexnow-submit.test.ts`.
- **The page's own words in the first HTML (GROWTH-1, SEO review 26 Nov 2026):** `handleWebsitePage()` also writes the home page's headline, introduction, points and reasons, or a help page's title and body, into `<div id="root">` as plain `<main>`, `<h1>` and `<p>` text (`visibleWordsOf()`, `visibleWordsHtml()`). Bing and most AI crawlers never run JavaScript, so they read real words instead of an empty page; React replaces them with the same words when it starts, as the story page's footer does (CALM-9s).
- **Classics and chapters in search (GROWTH-2, Robert, 26 Nov 2026):** `get_chapter()` sends a signed-out visitor a public-domain classic's chapter whole (a story with `classic_author_id`), and a writer's chapter as the teaser. `isIndexable()` in `server/link-preview.ts` lets search engines list a classic's chapters, except shared passages and 16+ or 18+ chapters, and `sitemap_entries()` lists the same chapters. A writer's chapters say noindex and stay out of the sitemap (GROWTH-4): only the story's page is listed. Tests: `supabase/tests/database/415-classics-open-to-search.test.sql`, `server/link-preview.test.ts`.
- **Adult profiles, reading lists and categories in search (GROWTH-3, Robert, 26 Nov 2026):** `functions/u/[[path]].ts` runs `server/profile-head.ts` for `/u/<handle>` (and its stories and bookshelves pages): it asks `profile_search_head()` for the name, the bio when its owner shows it to everyone, and whether search engines may index it, which only an adult's open profile may (`profile_is_searchable()`); everything else, an under-18's profile first, says noindex. `sitemap_entries()` adds those profiles (with a listed story or a public reading list), adults' public reading lists with a listed story, and each category's See all page. `openSignedOut.ts` opens `/u/` and `/library/lists/` to signed-out visitors. Tests: `supabase/tests/database/416-profiles-lists-categories-in-search.test.sql`, `server/profile-head.test.ts`.
- **Together, public spaces and AI crawlers in search (GROWTH-4, Robert, 26 Nov 2026, 19:45 to 19:48 UTC):** `forum_thread()` sends a visitor who isn't logged in the opening post and 2 replies, never a later post, and answers `more_for_members`, which `ThreadPage` shows as `ThreadMembersOnlyNote` ("Get in to read the rest"). `sitemap_entries()` lists every live thread in the staff forums and in a fully public space, and each such space's page; `space_is_searchable()` says which spaces count (open, for 16 and over, live), so classes, members' spaces and spaces for under-16s stay out. `functions/forums/[[path]].ts` and `functions/spaces/[[path]].ts` run `server/space-head.ts`, which adds noindex to every other space's pages through `space_search_head()`. `server/sitemap.ts` writes robots.txt with a group for AI search crawlers (`aiCrawlerNames`): since GEO-1 everything search engines read except writers' chapters (`aiCrawlerClosedPaths`; adult profiles open since GEO-1b), with the chapters of each classic the sitemap lists opened again (`sitemap_classic_slugs()`, SITEMAP-1); a second group (`aiTrainingCrawlerNames`, LEGAL-1, narrowed by GEO-1) lets crawlers that only collect AI training data read the classics' chapters and, since GEO-1b, a story's front page but never its chapters, and is the first to lose its classic lines if the file nears `ROBOTS_LONGEST_BYTES`. `openSignedOut.ts` opens `/forums`, `/spaces` and a space's own page to visitors. Tests: `supabase/tests/database/417-open-threads-and-spaces-in-search.test.sql`, `server/space-head.test.ts`, `server/sitemap.test.ts`.
- **Sitemap, robots and the home page's extras (S1-E11-38, SEO-1c; paged in SITEMAP-1, 28 Nov 2026):** `functions/sitemap.xml.ts`, `functions/sitemaps/[page].ts` and `functions/robots.txt.ts` → `server/sitemap.ts`. `sitemap_entries()` decides what search engines may list, but walking the whole site on each request timed out once the classics were loaded, so pg_cron copies it every hour into `sitemap_rows` (`refresh_sitemap_rows()`, job `refresh-sitemap-rows`). `/sitemap.xml` is a sitemap index from `sitemap_files()`, pointing to `/sitemaps/<n>.xml`, each `sitemap_page_size()` (10,000) addresses from `sitemap_file(n)`; each answers one JSON value, so PostgREST's 1,000-row limit never cuts it. Locally the copy is built before the seed loads, so run `select public.refresh_sitemap_rows();` to see the seeded stories at once. robots.txt reads `sitemap_classic_slugs()` and still answers without the database. It stays under 500,000 bytes, because Google ignores what comes after 500 KiB (S1-E11-56): the rules that close pages come first, a classic is named by the six characters its address ends in (`classicLine()`), and when the classics' lines don't fit, the training crawlers lose them first, then the AI search crawlers keep as many as fit. Tests: `supabase/tests/database/429-paged-sitemap.test.sql`. Both use the request's own origin. On the home page, `homeExtraTags()` in `server/website-head.ts` adds the Organization and WebSite data and the verification codes from the public settings `search_verification_google` and `search_verification_bing`. The large share picture `public/link-previews/share.png` comes from `scripts/make-share-picture.ts`. Landing pages' search fields (`search` in `landingContentSchema`) are edited in `LandingSearchFields`, checked by `landing_search_problems()` and read by `server/landing-preview.ts`. Tests: `server/sitemap.test.ts`, `supabase/tests/database/367-sitemap-and-verification.test.sql`.
- **Search and sharing (S1-E11-39, SEO-1d):** Staff › Website › Search and sharing (`/staff/website/search`) is `SearchSharingTab` and `SearchPagePreview` in `src/features/website/components/staff/`. `useSearchPages` → `api/staff/searchPages.ts` → `admin_search_pages()` (the live version of every public page, for staff with the website area) → `lib/searchPageReport.ts`, which builds each page's words and warnings with `src/lib/searchWords.ts`. The server handlers (`server/website-head.ts`, `server/landing-preview.ts`) use the same `searchWords.ts`, so the screen and the real tags agree. Tests: `src/lib/searchWords.test.ts`, `src/features/website/lib/searchPageReport.test.ts`, `supabase/tests/database/368-search-and-sharing.test.sql`, `e2e/search-sharing.spec.ts`.
- **Page titles and descriptions (SEO-META-1; Robert, 15 Dec 2026):** the top of Staff › Website › Search and sharing is `PageSearchWordsSection` (with `PageSearchWordsRow`, `PageSearchWordsForm`, `AddPageAddress`): a Meta title and Meta description in English and Romanian for every public page without an editor of its own (Read, Together, Help centre, Contact us, Join, Log in, the legal pages, and any genre, tag or category page added by its address). Counters show the best lengths (title 50 to 60, description 150 to 160) through `CountedField`'s `aim`. `usePageSearchWords` → `api/staff/pageSearchWords.ts` → `admin_page_search_overrides()` and `admin_set_page_search_override()` (owner and admin, audit action `website.page_search_set`) → `page_search_overrides`. Addresses are saved in one form (`pageSearchAddressOf()` and `takesPageSearchWords()` in `src/lib/pageSearchAddress.ts`, mirrored by `page_search_address_problem()`). The first HTML gets the words from `withPageSearchOverride()` in `server/page-search-override.ts`, which each Pages Function for those addresses (and `server/pages-functions-plugin.ts` locally) wraps around its head handler: it reads `page_search_override()` at the same time, then writes the words in the page's language over `<title>`, the description and the og:/twitter: tags; an empty field, a slow database or a failure keeps the automatic words. The app's own `<title>` follows through `useSearchTitle()` → `usePageSearchOverride()` (`public_page_search_overrides()`, read once a page load). `{{productName}}` in the words becomes the site's name. Tests: `src/lib/pageSearchAddress.test.ts`, `server/page-search-override.test.ts`, `src/features/website/lib/pageSearchCatalogue.test.ts`, `supabase/tests/database/530-seo-meta-1-page-search-overrides.test.sql`. Prefilled fields (SEO-META-1b; Robert, 15 Dec 2026): once a row is open, `PageSearchWordsLanguage` → `useAutomaticPageSearchWords` → `api/staff/automaticPageSearchWords.ts` asks this site for the page's own first HTML (help pages as `/ro/<language>/help`) and reads its `<title>` and description when `<html lang>` matches; a field with no saved words opens with them, and `wordsToStore()` sends an untouched automatic text empty so the page keeps following it (test: `api/staff/automaticPageSearchWords.test.ts`).

## Contests (S1-E11-15; CONTESTS-13b1)

A contest belongs to one landing page of type contest (S1-E11-14): the page tells visitors about it, the contest row holds what the database needs to take entries. Owner and admins run them from Staff › Contests; writers enter from a story's settings.

- **Where it starts (staff):** `/staff/contests` is `StaffContestsPage` (`src/features/contests/`). `NewContestForm` → `useStaffContests().create()` → `admin_create_contest(landing_slug)`, which refuses a page that isn't a contest page or already has one. `/staff/contests/:contestId` is `ContestEditorPage`: `ContestForm` → `admin_save_contest(id, details)` (names, entry window, results day, age groups, markets, languages, what counts, word limit, prize, who delivers it, judges and the rules help page). `ContestOpenPanel` shows `admin_contest_problems()` and calls `admin_open_contest()`.
- **What opening needs:** `contest_problems()` = `contest_detail_problems()` (every detail filled in, dates in order) plus `contest_landing_problems()` (the page is live, its Rules block links to `/help/<key>`, and that help page is published in Romanian and English for every contest market). An open contest can still be saved, but never into a state with problems (hint `breaks_open_contest`).
- **Where it starts (writers):** `StoryContestCard` in `StorySettingsPage` → `useStoryContests(slug)` → `contest_entry_options(story_slug)`, the open contests taking entries today with this story's problems (`contest_story_problems()`: not readable, class only, language, rating, word limit) and the writer's entry, if any. Enter → `enter_contest()`; Withdraw → `withdraw_contest_entry()`, only while entries are open.
- **Rules in the database:** entries open from `entries_open_on` to `entries_close_on`, both days included, in Romanian time (`contest_takes_entries_today()`); the writer's age group and country must be among the contest's (`contest_writer_fits()`); when 13 to 15 is one of the groups, only Everyone stories may enter; one valid entry per writer per contest (partial unique index `contest_entries_one_per_writer`).
- **Tables:** `contests` (staff read only, `contests_select_staff`) and `contest_entries` (the writer reads their own, staff read all; written only through the functions). `contest_entries` is in `data_export_tables()` and `account_deletion_rules()`.
- **Tests:** `supabase/tests/database/265-contests.test.sql`, `e2e/contests.spec.ts`.

### Entries and disqualifying (CONTESTS-13b2a)

- **The list:** once a contest is open, `ContestEditorPage` shows `ContestEntriesSection` → `useContestEntries()` → `fetchContestEntries()` → `admin_contest_entries(id)`: each entry by pen name and age group only (never the user ID or year of birth), with the story, rating, published words, date and status.
- **How one click travels:** Disqualify → `DisqualifyForm` (a reason is required) → `disqualifyContestEntry()` → `admin_disqualify_contest_entry(entry, reason)`, which issues a statement of reasons (`issue_statement_of_reasons()`, action `contest_disqualified`, ground key `contest_rules`), notifies the writer, sets `contest_entries.statement_id` and writes the audit log.
- **The appeal:** the writer appeals from My reports and decisions like any decision (S1-E10-07). `decider_of_statement()` names the admin who disqualified, and `undo_decision_for_appeal()` makes the entry valid again when a moderator overturns it. A disqualified entry still holds the writer's one place, so `contest_entry_options()` returns it and `StoryContestCard` links to the decision.
- **Tests:** `supabase/tests/database/266-contest-entries-disqualify.test.sql`, `e2e/contests.spec.ts`.

### A deleted story doesn't count (S1-E11-91)

- `contest_entry_counts(entry)` is true while the entry is valid and its story is not deleted. Placing, publishing, prizes, certificates, the results and the entry counts all ask it. Nothing is written on the entry, so `restore_my_story()` makes it count again, with its placing. `admin_contest_entries()` gives such an entry the status `story_deleted`, so the staff row says "Story deleted" and offers no action.
- **Tests:** `supabase/tests/database/645-contest-deleted-story.test.sql`, `e2e/contests.spec.ts`.

### Original work only (GAPS-14)

- `contest_story_problems()` lists `fan_fiction` for a story labelled fan fiction (`stories.is_fan_fiction`), so `enter_contest()` refuses it with that hint and `StoryContestCard` says why beforehand (Robert, 7 Nov 2026: no contests unless original). A story relabelled after it was entered keeps its entry; `admin_contest_entries()` returns `is_fan_fiction` and `ContestEntriesSection` shows a "Fan fiction" pill on the row, so staff decide whether to disqualify it.
- **Tests:** `supabase/tests/database/341-contest-fan-fiction.test.sql`, `e2e/contests.spec.ts`.

### Judging, results and prizes (CONTESTS-13b2b)

- **Judging:** once entries close (`contest_entries_have_closed()`), the Placing column (`PlacingControl` in `EntryJudging.tsx`) → `useContestEntries().judge({ kind: 'placing' })` → `admin_set_contest_placing()` stores `contest_entries.award` (winner or finalist). Only owner and admins choose; there is no public vote.
- **Publishing:** `ContestResultsPanel` → `admin_publish_contest_results()` (needs a winner) sets `contests.results_published_at`. `landing_page()` then returns `results` from `contest_results_json()`: pen names only, winners first, a story link only when `listed_stories()` lets the visitor see it. `LandingPageView` shows them with `ContestResultsBlock`.
- **Prizes:** `PrizeControl` → `admin_mark_contest_prize_sent(entry, parent_consent_on_file)`, which refuses a winner under 16 (or of unknown age) until staff confirm a parent's or guardian's consent is on file. Only the date and that confirmation are stored, never the delivery details.
- **Tests:** `supabase/tests/database/267-contest-results.test.sql`, `e2e/contests.spec.ts`.

### Contest certificates (CONTESTS-13b2c)

- **Issuing:** once the results are published, "Issue certificates" in `ContestResultsPanel` → `useContestEntries().judge({ kind: 'certificates' })` → `admin_issue_contest_certificates()`. Every valid entry gets one row in `certificates` with `contest_id` set (winner, finalist or participant) through `write_contest_certificate()`; running it again only changes a certificate whose placing changed. Each writer gets a `certificate_issued` notification pointing at the contest's landing page (`certificateIssuedWhat()` in `notificationText.ts`).
- **The writer:** `my_certificates()` adds `is_contest` and `contest_name` (both languages). `CertificateSheet` prints the contest's name in the sheet's language, our signature only and a contest sentence; `CertificatePage` shows `CertificateNamePanel`, as for every certificate (no real name is stored, CERT-1). The check page (`verify_certificate()`) works as for any certificate.
- **Tests:** `supabase/tests/database/268-contest-certificates.test.sql`, `e2e/contests.spec.ts`, `src/features/certificates/api/certificates.test.ts`.

## Tags: approval and names in each language (CMS-1e)

A tag is one idea with a name in each language (Fantasy, Fantezie). A name nobody used before waits for the moderation team; readers see approved tags only.

- **Where it starts (writers):** the tag box, `TagInput` (`src/features/writing/components/`), reads `useTagCatalogue()` (`src/features/tags/`). A name typed in another language becomes the interface language's name, the recommended tags sit under the box (`TagSuggestions`), and a tag staff haven't approved says "(waiting for approval)". Saving calls `create_story()` or `update_my_story()` → `set_story_tags()`, which finds each name's tag in any language with `tag_for_name()` or makes a new waiting tag.
- **Where it starts (readers):** `get_story_page()` sends approved tags only; `StoryTagChips` shows each in the reader's language and links to the tag page, where `list_holds_story()` finds the tag by any of its names.
- **Where it starts (staff):** `/staff/tags` (`TagsAdminPage`), for owner, admin and moderator. Approve or Save the names → `admin_name_tag()` (a name in every interface language, none taken by another tag; logged `tag.approved` or `tag.named`). Reject → `admin_reject_tag()` (the tag leaves every story, each writer gets a `tag_rejected` notification, logged `tag.rejected` with the reason). `/staff/tags/missing` lists approved tags without a name in a newly opened language.
- **Safety for each language (S1-E18-04):** the refused name words are in `content/username-word-lists/<language>.txt`, one file per language of the site (`npx tsx scripts/build-word-list-migration.ts --languages sv` writes the migration for one of them), and the comment nudge phrases in `comment_nudge_words`. Every list counts for everyone, whatever language they read in. `admin_set_language_status()` calls `require_language_safety()` before a language opens: both word lists, the help numbers of its `languages.reader_countries` and report texts that staff checked (`admin_check_report_texts()`). Staff › Settings lists what is missing (`LanguageOpeningNeeds`, `language_opening_checks()`).
- **A report keeps the text as it was (S1-E10-40; switched off):** a new case (`cases_keep_text`), a new report (`report_item()`, `reports_keep_text`) or a public notice (`public_notices_keep_text`) calls `keep_case_text()`, which asks `case_item_words()` for the item's words, one branch for each `reportable_type`, and adds a row to `case_kept_texts` when they differ from what the case holds already. A copy that fails never stops the report. Nobody reads the table: the case page asks `admin_case_kept_text()`, the evidence pack and Translate use the same rows. When the text changed since, the moderator picks the words the decision is about; `admin_decide_case()` checks them (`require_quote_of_kept_text()`) and the statement of reasons shows them with their day, on the site and in the email about a ban. A private message and words that are illegal to repeat are described, never quoted. A new user-content type adds its branch to `case_item_words()` and `case_item_is_deleted()`; test `703` fails without it. The switch `keep_reported_text` goes on only once the Privacy notice and the Terms say so in every language. They do since Terms 1.3 and Privacy notice 1.5 (test `712`).
- **Translating a case (S1-E18-04, part 2; switched off):** `CasePage` → `CaseTranslationPanel` → `useCaseTranslation()` → POST `/api/translate-case` (`functions/api/translate-case.ts` → `server/translate-case.ts`). As the moderator, it reads the texts with `admin_case_texts_to_translate()` (logged as a sensitive read, no usernames), sends each one to the service (`server/case-translator.ts`, Workers AI) in a call of its own, into English, adds a warning when the translation may leave something out (`server/translation-gaps.ts`), and marks the case with `admin_mark_case_translated()`. Nothing is stored. After that `admin_decide_case()` answers `false` to the first "Ban": the account is suspended, the case stays open and `BanHoldNotice` says who can confirm. The statement's `machine_translated` adds a sentence to the page and to the ban email. While the switch `case_translation` is off the button is hidden and the database refuses. Tests: `supabase/tests/database/667-case-translation.test.sql`, `server/translate-case.test.ts`, `CaseTranslationPanel.test.tsx`.
- **The texts of a new language (S1-E18-05, Swedish first):** the interface and the emails are in `src/locales/sv/`, with one line in `server/email-texts.ts` and one in `completeLanguages` (`scripts/check-other-languages.ts`), so a missing text fails `npm run i18n:check`. Everything the database holds comes in two migrations: names of genres, moods, tags and forums, help numbers, Help pages, questions, the home page and the offer line in the first, and the five legal pages in the second (`scripts/build-legal-migration.ts --languages sv`, from `content/legal/sv/`; each row takes the version and time of the English one). The words of the pages at /c/ go beside the English ones in `landing_page_versions` (S1-E18-21): for Swedish in `20270205101454`, for later languages at the end of the first migration. `content/legal/after-the-invited-test.json` holds the hidden lines in that language too. A forum without a name in the reader's language shows the English one (`forum_name_in()`). The language stays closed until an admin opens it (S1-E18-04). `supabase/tests/database/668-swedish-content.test.sql` fails when a page, name or number is missing. Norwegian is the same: `src/locales/nb/`, `content/legal/nb/` and `669-norwegian-content.test.sql` (S1-E18-06). Danish is the same: `src/locales/da/`, `content/legal/da/` and `670-danish-content.test.sql` (S1-E18-07). German is the same: `src/locales/de/`, `content/legal/de/` and `673-german-content.test.sql` (S1-E18-08). French is the same: `src/locales/fr/`, `content/legal/fr/` and `674-french-content.test.sql` (S1-E18-09). Spanish is the same: `src/locales/es/`, `content/legal/es/` and `675-spanish-content.test.sql` (S1-E18-10). Italian is the same: `src/locales/it/`, `content/legal/it/` and `676-italian-content.test.sql` (S1-E18-11). Portuguese is the same: `src/locales/pt/`, `content/legal/pt/` and `677-portuguese-content.test.sql` (S1-E18-12).
- **Reading a case in Firefox (S1-E18-22):** staff translate the case page with desktop Firefox, on their own computer. The site can't see that, so they press "I read this in Firefox" (`CaseTranslationPanel` → `useCaseTranslation()` → `admin_mark_case_read_in_firefox()`). It stores only the time, in `cases.translated_at`, the same column as the Translate button, so the second yes for a ban and the sentence in the notice follow by themselves. The button shows while the setting `reports_read_in_firefox` is on, also on a case about a child.
- **Opening a language (S1-E18-22):** staff press Open on Staff › Settings › Markets and languages, or a release does it: `…_s1_e18_22_swedish_norwegian_danish_open.sql` and `…_five_more_languages_open.sql` run the same checks (a moderator who reads it or `reports_can_be_translated()`, `names_missing_in()`, `require_language_safety()`), open each language that passes, write the audit log as "system" and rebuild the sitemap. A language that lacks something stays closed, and the release log names what. The browser tests start with English and Romanian only (`e2e/support/global-setup.ts`), because most of them are about something else; `e2e/languages-open.spec.ts` opens the released languages. A new forum asks for a name in every open language (`formLanguages()`).
- **Names in every language (S1-E18-16):** `/staff/tags/languages` (`NamesByLanguage`) lists what a language lacks: tags, genres and moods (`admin_names_to_write()`). Staff type the names, or download the list as CSV and load it filled in (`lib/namesListCsv.ts`) → `admin_save_names()`, which saves each name it can and says why another was refused (logged `tag.names_loaded`). `admin_set_language_status()` refuses to open an interface language while a name is missing. A genre's and a mood's names sit in `genres.names` and `moods.names` (`{"en": …, "ro": …, "sv": …}`); `nameInLanguage()` (`src/lib/namesByLanguage.ts`) picks the reader's, else the English one. When a tag used by more than 100 stories gets a name, its stories wait in `story_search_waiting` and `refresh_waiting_story_search()` updates their search words every minute.
- **Unknown authors in every language (S1-E18-29):** a classic without a known author holds an English
  description in its author's place ("Hindu scripture"). `src/lib/classicAuthorName.ts` puts it in the
  page's language as the database's answer comes in, with the words in
  `src/locales/<language>/authorNames.json`; `src/app/useNamesInNewLanguage.ts` asks again when the
  reader switches language. A new kind of description needs a key there and in every language's file.
  In the apps `ui/stories/ClassicAuthorName.kt` does the same with the same words; a new kind needs a
  line in its list too.
- **Link previews in every language (S1-E18-35):** an app such as WhatsApp fetches a preview once for
  the whole chat and never says who reads it, so the share buttons name the sharer's language in the
  link: `linkInLanguage()` (`src/lib/linkLanguage.ts`) adds `?lang=sv`, and nothing in English. On the
  server `previewLanguageFor()` (`server/preview-language.ts`) picks the language: the link's, else
  the shared story's or space's own, else English, and only an open one. `link-preview.ts`,
  `profile-head.ts`, `series-head.ts`, `space-head.ts` and `join-head.ts` word the title, the
  description and the first HTML in it, with the texts in `server/page-texts.ts`. A writer's title and
  text stay as written, the canonical address stays plain (og:url keeps the language, because Facebook
  reads the preview from there), and whoever opens the link reads the site
  in their own language. A printed card and a forum post carry the plain link. Tests:
  `server/preview-language.test.ts`, `src/lib/linkLanguage.test.ts`,
  `e2e/translated-link-previews.spec.ts`.
- **Tests:** `supabase/tests/database/175-tags.test.sql`, `e2e/tags.spec.ts`, `src/features/tags/lib/tagCatalogue.test.ts`.

### Rank badges on the cover (CMS-1g)

Under a story's cover the story page shows where it stands in its tags ("#3 in Owls"), and the writer may pick which tags those badges show.

- **Readers:** `StoryPage` → `RankBadges` → `useTagRanks()` → `story_tag_ranks()`. For each approved tag it calls `story_rank_in_tag()`, which ranks the story inside `listed_stories('tag', …)` by the tag page's popular order (`story_scores`, then the newer story, then the address). `listed_stories()` holds only the stories this reader may see, so ranks follow the reader's age, blocks and moderation. A story with no score, or a tag with fewer than `rank_badge_min_stories` (5) stories, shows no rank. The hero shows the 3 best ranks, or the writer's picks, as links in one line under the numbers, with the category place after them (bundle 2, board B01).
- **Writers:** Story settings → `RankBadgePicker` (one chip per approved tag with its rank) → `useSaveRankBadgePick()` → `set_rank_badge_tags()`, which saves up to 3 tag IDs in `stories.rank_badge_tag_ids` (null means automatic). It saves on its own, apart from the form's Save button.
- **Tests:** `supabase/tests/database/176-tag-rank-badges.test.sql`, `e2e/tag-rank-badges.spec.ts`, `src/features/tags/lib/rankPick.test.ts`.

## Search (S1-E5-04)

One search field finds stories, writers and tags, in Romanian and English, with or without diacritics.

- **Where it starts:** the top bar's `HeaderSearch` (from 1024 px) or the tab bar's Search button open `/search`, where `SearchForm` (`src/features/search/`) → `SearchPage` → `SearchResults`. Stories come from `useStoryList()` with the list kind `search` and the filters in the address (`lib/searchFilters.ts`), so `browse_stories('search', term)` → `listed_stories()` → `list_holds_story()` → `story_matches_search()`. That keeps the age rating, blocks, moderation and drafts in one place, the same as every other list.
- **How a story matches:** `story_search_text()` folds the title, blurb, the writer's username and pen name, a classic's author and every language's name of its approved tags (lower case, no marks, ş and ţ corrected, as `normalise_tag()`). `story_matches_search()` takes a Romanian or English word match (`search_query()`, stemmed, so "povestea" finds "Povești") or a plain "contains" match for a word typed in part. `story_search_rank()` puts title matches first; the See all page (`/search/stories`, the shared `StoryListPage`) sorts by `relevance` ("Best match"), a sort only search accepts.
- **Stored search rows (QA-2):** `story_search_text()` is no longer worked out for every story on every search. Each story's folded text and word index live in `story_search_documents` (one row per story, GIN indexes for words and for "contains"), kept up to date by triggers on `stories`, `profiles`, `story_tags`, `tags`, `tag_names` and `classic_authors` (`refresh_story_search_document()`). Only staff read the table directly; members search through `browse_stories()`. `rebuild_story_search_documents()` rebuilds every row and is safe to run again.
- **How fast the lists are (QA-2):** `scripts/volume/run-volume-check.sh` copies the local schema into a scratch database, seeds 50,000 accounts and 20,000 stories (`seed-volume.sql`) and times Discover, See all pages, search, the story page, a chapter and notifications against their budgets (`time-read-paths.sql`). Run it after any change to `listed_stories()`, `browse_stories()` or `story_card_json()`.
- **How the results show (user story 1.8, board A08):** tabs with their counts, Stories, Writers, Together and Spaces, as the 36 px chips (`ChoiceChips`, NEWLOOK-4c); the open tab is `?in=` in the address. The Stories tab (`SearchStoriesTab`) has Sort by, Status, Language, Rating and Length as radio groups (`SearchFilterFields`, `SearchRangeFilters`, each group a `FilterRadios`) in a 280 px left column from 1024 px with the one advert under them, the same sort as a drop-down beside the results' heading (`SortSelect`) (a "Filter and sort · 1" sheet below), applied at once by rewriting the address in place, and one `StoryResultRow` per story with "Show more results"; a search's cards also carry the story's public reads (`browse_stories()` adds `story_list_row_extras()`), which the row shows beside the genre and chapters, under a title in the heading type with the searched words marked (`MarkedText`, sharing the Atlas's `highlightMatches()`), with a bold state line ("Completed today", "Ongoing", "Updated last week", `Intl.RelativeTimeFormat`). Writers are `WriterResultRow` with Follow; Together is `ForumSearchResultRow` from `useForumSearch()`; Spaces is `SpaceResultRow` from `useFoundSpaces()` → `fetchFoundSpaces()` → `search_spaces()`, which keeps the Spaces page's rule for who sees which card (`space_card_visible()`). Rating and Length are `?rating=` and `?length=` in the address and `story_rating` and `story_length` in `browse_stories()`, which keeps only the stories that fit (one rating; under 10 readable chapters or 10 and more), before the list is counted and paged; a rating above the reader's age is already left out by `listed_stories()`.
- **Before a search (user story 1.7, board A07):** Recent searches (this device only), then `TrendingTags` → `useTrendingTags()` → `fetchTrendingTags()` → `trending_tags()`, the approved tags read most in the last seven days over the stories the reader may see; Writers to try and the advert on the right.
- **The page before a search (user story 1.7, board A07):** the top bar's `HeaderSearch` is a round link after Write; `/search` itself (board A07 of the new look, NEWLOOK-4c) shows the 56 px field, the scope chips, a wide advert, `RecentSearches` and `TrendingTags` and, from 1200 px, a 400 px side column with Writers to try (`WriterSideBox` over `rising_writers()`) and the side advert. `SearchForm` hides the browser's own × beside our Clear button (S1-E5-30) and does nothing while the member types (S1-E5-28): Search or Enter puts the term in the address with a history entry and keeps the term in `lib/recentSearches.ts`, the last five terms in this browser's localStorage only, never sent to the server (CLAUDE.md rule 12). Under the field, `SearchScopeChips` (Stories, Writers, Together, Spaces; none chosen until picked, and the search then opens on Stories) puts the results tab in the address as `in=` (`paramsForTab`, in place), and `SearchForm` keeps it in `searchAddress(term, scope)`, so the search opens on that tab; once there is a term the results tabs take over.
- **Help search (S1-E5-28, S1-E5-30):** `HelpCentrePage` filters the pages it already has, in the browser, with `lib/helpSearch.ts`: a page is found by its title, its section or a word of its text, title matches first.
- **Language names (S1-E5-29):** the browser names most languages (`src/lib/language-names.ts`). When a filter, a story page or a chapter shows one it can't name, `useRareLanguageNames()` downloads the ISO 639-3 list (`src/lib/world-languages.ts`) once and the page shows the English name ("Beaver"), never the code ("Bea").
- **Writers and tags:** `search_writers()` lists only writers with a story this reader may see, so a search never turns up a minor's account, and never answers a user ID. `search_tags()` finds approved tags by any of their names. Their See all pages are `/search/writers` and `/search/tags` (`SearchGroupPage`).
- **Tests:** `supabase/tests/database/177-search.test.sql`, `e2e/search.spec.ts`, `src/features/search/lib/searchAddresses.test.ts`, `src/features/search/lib/recentSearches.test.ts`, `src/features/discovery/lib/listAddresses.test.ts`.

## The library and the reader's place (S1-E4-03; READ-4a)

- Screen 3.7 is `/library` (`src/features/library/components/LibraryPage.tsx`): "Continue reading" (`my_library()`), the shelves (Reading, Saved, Finished in a segmented control, each `browse_stories('library', <shelf>)` with its See all page at `/library/<shelf>`), the first banner (`library_wide`), the bookshelves, "What you follow" (`my_follows()`, writers beside stories from 900 px), the second banner (`library_lower_wide`, booked in Sponsors › Placements), "Written by you" as one row of covers (`MyStoriesShelf`), the offline reading note and Reading days (board C01). A reader with nothing in the Library yet (`useIsNewLibrary`) gets the short page of board C08: Continue reading with "Find a story", the bookshelves and What you follow, with no banner. A bookshelf's page (`/library/lists/:id`, `ReadingListPage`) is board C02: "3 of 10 books · Only you" over the name, the owner's row of actions (`ReadingListOwnerTools`) and the books with their empty places and Remove (`BookshelfBooks`).
- How a place travels: the reader screen (`ChapterReaderPage`) measures the progress (`useReadingProgress`), `useSavedPlace` saves it 3 seconds after scrolling stops and when the reader leaves → `save_reading_position()` → `reading_positions` (one row per chapter) and `library_entries` (the story joins Reading, and Finished at the end of a completed story). Next time, `my_place_in_chapter()` brings it back and `SavedPlaceOffer` offers "Go back there".
- The story page's "Start reading" / "Continue" / "Read again" (`StoryReadButton`) and "Add to library" / "In library" (`StoryLibraryButton`, which opens the bookshelf sheet with the Library drop-down on top) are in `StoryReadingActions` → `story_library_state()` and `set_library_shelf()` (bundle 2, board B01).
- Both tables are readable by their owner only; nobody else ever sees what someone reads. Tests: `supabase/tests/database/179-library.test.sql`, `e2e/library.spec.ts`.

## Reading settings (S1-E4-02; READ-4b)

- The links above the chapters in Contents (`ContentsWorldLinks`, S1-E21-05 and S1-E21-11): one swiping line under 600 px. `useLinkSideSpace` measures it and `lib/linkSideSpace.ts` chooses the space inside the links, so one is always cut at the edge.
- Contents in the chapter bar (user story 2.2, board B02): `ChapterContentsControl` (the list icon, shown when the story has more than one chapter) opens `ChapterContentsPlace`, the story's published chapters from `get_story_page()` with the current one marked (aria-current and "You are here") and scrolled into the middle of the list, in `ToolPanel` in `ChapterReading`: the panel column right of the text from 1024 px (NEWLOOK-5b, boards B18 and B22), the bottom sheet below. `useReaderTools` keeps Contents, Reading settings and a paragraph's comments to one at a time. Above the list, `ContentsWorldLinks` links to each part of the plan the writer shares (the characters, the map), so a reader opens them from inside a chapter (S1-E21-05).
- On screen 3.5 everyone who reaches the reader gets Aa, "Reading settings", in the chapter bar (`ReadingSettingsControl`). It doesn't hold the settings: `hooks/useReaderTools.ts` keeps whether they are open (closed by default, never at the same time as a paragraph's comments), and `ChapterReading` passes `ReadingSettingsBar` (loaded on the first press) into `ChapterBar`'s slot, so the settings open as a second bar under the progress line at every width (board B04-ReaderSettings, NEWLOOK-5b; it replaced the side-column panel of CALM-5 and BOOKS B04). The bar's groups are in `ReadingSettingsBarGroups.tsx`: Text size (A− and A+, 14 to 28 px), Typeface (Literata, Inter, OpenDyslexic, Atkinson), Paper (White, Sepia, Grey, Black with swatches, `reading_settings.paper`) and Night mode (the site's own night mode, `features/theme/hooks/useNightMode.ts`, the same as the footer's button); More options opens `ReadingSettingsMoreRow`: Line spacing, Line width, Time left (In the bar or On the page, `reading_settings.time_left`, CALM-5), Night by the clock (with `NightHours`), the reading ruler and Use the device's size. The small tracks are `src/components/ui/CompactSegments.tsx` (radio groups in the kit's `.seg` look). Signed out, the settings are kept in the browser instead of the account (`lib/browserReadingSettings.ts`).
- How a change travels: the panel calls `change()` in `useReadingSettings`, which replaces the cached settings at once (so the text changes straight away) and saves the whole set 600 ms later → `save_reading_settings()` → `reading_settings` (one row per reader). Another device reads the row when the chapter opens.
- How the text gets its look: `useReadingLook` joins the settings with the device's own text size (the page's root font size, read once; 20 px at the normal 16, 17 px on phones under 600 px, CALM-5) and puts CSS variables (`--reading-font-size` and so on) on the box around the text; `src/styles/index.css` reads them in `.tmc-chapter-text--reader`. The chosen paper colours the whole reading area under the bars, edge to edge and behind the advert rails, and the text sits in no inner box (V82, Robert, 12 Dec 2026): `ChapterReading`'s row carries `.tmc-reading-area` and the paper's class, and the chapter's own column, `.tmc-reading-page`, has no padding, corner or shadow (bundle G7d; BOOKS B04). Sepia is the story paper (`--story-paper`), White and Grey use `--reading-paper-white` and `--reading-paper-grey` by day, and Black is the story paper with `data-theme="night"`, so it reuses the night tokens and gets the dark paper, with story text in `--story-ink` (#ECE7EF). At night, and with high contrast, every paper follows the site's own colours. The dyslexia-friendly font is OpenDyslexic (`--font-dyslexia`) and the serif is Literata (`--font-story`).
- The row is readable by its owner only. Tests: `supabase/tests/database/180-reading-settings.test.sql`, `src/features/reading/lib/readingStyle.test.ts`, `e2e/reading-settings.spec.ts`.
- Settings › Reading (READSET-1, board J34-SettingsReading): `/settings#reading`, the group after Appearance (`lib/settingsGroups.ts` in the account feature), drawn by `components/settings-page/ReadingSettingsGroup.tsx`. `ChapterLookSettings` shows a preview passage on the chosen paper and Paper, Typeface, Text size and Time left through the same `useReadingSettings` as Aa, so both places change the one `reading_settings` row (Night mode stays in Appearance and Aa). `ReaderLayoutSettings` (from 768 px) sets `side_panel` (WIDE-1): whether panels open in the reader's right-hand column or under the bar; since NEWLOOK-5b the reader has no button for it (board B02 draws none). `ReadingDaysSettings` and `ReadingDaysForm` (in `src/features/reading-habit/components/`) hold the reading streak's target, reminder and "Turn off and delete the minutes", each change saving on its own; `OfflineReadingNote` is a note until the apps. Its words are the `settingsReading` namespace. Test: `e2e/settings-reading.spec.ts`.

## Reading place and comfort (IDEAS-1 part a)

Robert's picks of 31 Oct 2026, ideas 4, 6, 7 and 8 (`/mnt/project-files/feature-ideas/2026-10-31.md`).

- "You are here" (idea 4): on the story page, `StoryChapterList` asks `story_library_state()` (through `useStoryLibraryState`) for the reader's place and puts "You are here, 42%" beside that chapter. It links to `/s/<story>/<chapter>#resume`; `ChapterReaderPage`'s `AboveText` remembers the "#resume" once and `SavedPlaceOffer` (with `goesAtOnce`) scrolls straight to the place and takes the hash off the address.
- Atkinson Hyperlegible (idea 6): a fourth font in the panel. It is self-hosted from `@fontsource/atkinson-hyperlegible` (imported in `src/styles/fonts.css`, so no outside font site), and `lib/readingStyle.ts` maps the new `reading_font` value to it.
- Night by the clock (idea 7): two times the reader picks, kept in `reading_settings` (`night_by_clock`, `night_from`, `night_until`; there is no preset hour). `hooks/useChapterPaper.ts` reads the device's clock once when a chapter opens and asks `lib/nightByClock.ts` whether it falls inside the hours (a span past midnight is fine); inside them the chapter is on Black paper. A paper picked by hand while the clock decides is kept for that chapter only, in a small store the panel and the page share.
- The reading ruler (idea 8): `reading_settings.reading_ruler`. `components/ReadingRuler.tsx` (loaded only when it is on) measures the text's lines from the browser's boxes for the words (`lib/rulerLines.ts`), and draws a tinted band behind the line under the pointer; the Up and Down keys move it a line at a time. It is `aria-hidden`, so screen readers read the chapter as before.
- How a setting travels: the same as the other reading settings: `ReadingSettingsMoreRow` (and `NightHours`) → `change()` → `save_reading_settings()` (now with four more arguments, each with a default, so older calls still work).
- Tests: `supabase/tests/database/215-reading-comfort.test.sql`, `lib/nightByClock.test.ts`, `lib/rulerLines.test.ts`, `e2e/reading-comfort.spec.ts`.

## The private reading streak (IDEAS-1 part b)

Idea IDEA-20261031-13, with Robert's comments of 31 Oct 2026.

- Where it lives: `src/features/reading-habit/` holds the calls (`api/readingHabit.ts`), the hooks and the rules; the Library shows it as "Reading days" (`src/features/library/components/ReadingHabitNote.tsx`, with the last seven days as bars in `ReadingDaysChart.tsx`, READSET-2); the target, the reminder and turning it off live in Settings › Reading (`src/features/reading-habit/components/ReadingDaysSettings.tsx`, READSET-1). `my_reading_habit()` returns the last seven days' minutes as `lastSevenDays` (READSET-2).
- How a minute travels: the chapter reader calls `useReadingMinutes()`. Only while the streak is on, once a minute, if the tab is visible and the reader scrolled, pressed a key or touched in the last two minutes (`lib/activeReading.ts`), it calls `add_reading_minute()` → `reading_minutes` (one row per reader per day, on the reader's own clock; a second minute within 45 seconds is ignored, so two tabs can't count double).
- How the note reads it: `my_reading_habit()` returns the target, the reminder, the days read since Monday and today's minutes. `start_reading_habit()`, `save_reading_habit()` and `stop_reading_habit()` change it; stopping deletes the minutes too.
- The reminder: the pg_cron job `send-reading-reminders` (every five minutes, `send_reading_reminders()`) sends one in-app `reading_reminder` notification a day to a reader short of their target at their chosen time. Never the next day, never by email, and never between 22:00 and 07:00 for anyone under 18 (quiet hours, Q50); the save refuses such a time too.
- Privacy: both tables are readable by their owner only, are in Download my data and are deleted with the account; minutes are kept 14 days (`purge_old_reading_minutes()` in the nightly retention run).
- Tests: `supabase/tests/database/216-reading-streak.test.sql`, `src/features/reading-habit/lib/*.test.ts`, `e2e/reading-streak.spec.ts`.

## Readers to writers (IDEAS-1 part c)

Ideas IDEA-20261031-3, -10 and -11, with Robert's comments of 31 Oct 2026.

- "I finished it": on a story on the reader's Finished shelf, `StoryReadingActions` (`StoryFinishedThanks`, beside the main button) shows `FinishedThanksButton` (`src/features/library/components/`) → `useFinishedThanks()` → `send_finished_thanks()`, which checks the account gate, that the story is visible (so never across a block), not the reader's own and on their Finished shelf, records `finished_thanks` (once per reader per story) and calls `notify()` with the `story_finished` kind and the story's ID. No text from the reader, no email. `story_library_state()` says `thanks_sent`, so the button reads "Sent". The writer's row is worded by `finishedText()` in `src/features/notifications/lib/notificationText.ts` and opens the story.
- Sharing a whole story: the story page builds a `SharedStory` (`reading/lib/sharedStoryOf.ts`, NEWLOOK-5a) (`src/features/sharing/lib/sharedStory.ts`; no user ID) and shows `StoryShareButton` on every public story. It opens the system share sheet on a phone (`lib/systemShare.ts`, shared with the chapter's button) or copies `storyShareLink()` and opens `StoryShareDialog`, whose chat preview copies what `server/link-preview.ts` sends for `/s/<story>`: the cover colour, title, pen name, category and blurb, the same for every rating (S1-E11-36). Nothing is counted. `ShareLinkRow` and `SharePrivacyNote` are shared with the chapter's dialog.
- A writer's card colour: "Colour for quote and picture cards" (`CardColourField` in `StoryStatusSection`) → `update_my_story()` with `card_colour` → `stories.card_colour` (one of the nine palette keys, or null). `share_options()` returns it as `card_colour`; `QuoteCardDialog` and `PictureCardDialog` start in it (`backgroundByKey()` in `lib/quoteCard.ts`) and the reader can still change it with `BackgroundPicker`, which the picture card now has too.
- Tests: `supabase/tests/database/217-readers-to-writers.test.sql`, `src/features/sharing/lib/sharedStory.test.ts`, `src/features/sharing/lib/shareLink.test.ts`, `e2e/readers-to-writers.spec.ts`.

## Lines and stops, for writers (IDEAS-1 part d)

Ideas IDEA-20261031-1 (most-loved lines) and -5 (where readers stop). Totals only, never who.

- Counting a passage share: `PassageLinkButton` and the picture card's Copy and Save pass the shared blocks (`SpotRange`) to `lib/countShare.ts`, which calls `record_passage_share()` instead of `record_chapter_share()`. It counts the chapter share as before (`add_chapter_share()`, same rate limit) and adds one to `paragraph_shares` for each paragraph in the range: a total per chapter, paragraph fingerprint (`paragraph_key_of()`, S1-E6-06) and day. Nothing says who shared. The writer's own shares don't count.
- The writer's panel: `YourWritingPage` → `LinesReadersLoved` ("Lines readers loved", the most-read chapter's two most-loved lines, board D01) → `useChapterInsights()` → `api/insights.ts` → `writer_chapter_insights()`, which answers only the chapter's own writer. It returns `loved_lines` from `writer_loved_lines()` (the five paragraphs with the most shares plus other people's visible paragraph comments, each with its first words from `paragraph_excerpt()`) and `stops` from `writer_reader_stops()` (readers' `reading_positions` on the chapter in tenths, or nothing below five readers). Every count goes through `shown_count()`, so 1 to 4 reads "fewer than 5". Only the loved lines show since board D01; the stops stay in the answer but no screen draws them now.
- Tests: `supabase/tests/database/218-writer-insights.test.sql`, `e2e/writer-dashboard.spec.ts` ("Lines and stops").

## Paragraph links and "Most shared this week" (IDEAS-1 part e)

Ideas IDEA-20261031-2 and -9.

- A notification opens the paragraph: `notification_json()` adds `comment_place` for a comment, a reply or reactions (`comment_paragraph_json()`, S1-E6-06: the paragraph's number today, "earlier" or null). `notificationText()` adds `#paragraph-4` or `#paragraph-earlier` to the chapter's address (`src/lib/paragraph-link.ts`). In the reader, `useParagraphComments` starts with that thread open through `hooks/useLinkedParagraphThread.ts`, which, once the markers are drawn, scrolls the thread's marker to the middle of the screen and focuses it.
- "Most shared this week": the story list `shared` (`list_holds_story()`: shared at least once in the last 7 days) in its own order, the sort `shared` (`story_shares_this_week()`, totals from `chapter_shares`, never who), which `browse_stories()` accepts only on that list. Discover shows it after "New and rising" (`discover_shelves`), with a See all page at `/discover/all/shared`. The reader's age, blocks and moderation apply as on every list (`listed_stories()`).
- Tests: `supabase/tests/database/219-paragraph-links-and-most-shared.test.sql`, `src/lib/paragraph-link.test.ts`, `notificationText.test.ts`, `listAddresses.test.ts`, `e2e/paragraph-links-most-shared.spec.ts`.
- A notification opens the comment itself (E11): a comment on the whole chapter, or a reply, has no paragraph, so `notification_json()` also sends `comment_id` while the comment is up, and `notificationText()` adds `#comment-<id>` (`src/lib/comment-link.ts`). `ChapterComments` then loads the comments at once instead of waiting for the reader to scroll near them; `CommentsSection` calls `hooks/useLinkedComment.ts`, which shows more pages (up to ten) until the comment's `<article id="comment-<id>">` is there, brings it to the middle of the screen and focuses it. Tests: `436-notification-opens-comment.test.sql`, `src/lib/comment-link.test.ts`, `notificationText.test.ts`, `e2e/notification-opens-comment.spec.ts`.

## Library shelves in Download my data (IDEAS-1 part f)

Idea IDEA-20261031-12 (GDPR art. 15 and 20).

- `my_data_export()` adds `library` from `export_library_of()`: each shelf entry with its shelf, the story's title, the writer's name, its address (`/s/<story>`, or null when the reader can no longer open it) and when it was shelved. `tables.library_entries` still has the raw rows.
- In the browser, `makeDataExport()` runs `withLibraryLinks()` (`src/features/data-export/lib/libraryForExport.ts`), which turns each address into a full link with `brand.siteUrl`, and adds `library.csv` (`libraryCsvFile()`: a heading line in the reader's language, one line per story, UTF-8 with a byte-order mark) to the ZIP.
- Tests: `supabase/tests/database/220-library-in-my-data.test.sql`, `runDataExport.test.ts`, `e2e/download-my-data.spec.ts`.

## Reading lists (GAPS-6)

The liquid glass Library board draws "Your lists": lists of stories a reader makes and names. A list is private until its owner makes it public.

- Tables: `reading_lists` (name, owner, `is_public`) and `reading_list_stories` (which stories are in which list). Each has one policy, the owner reading their own rows; every write goes through a function. Migration `…_gaps6_reading_lists.sql`; the enum value `reading_list` is in `…_gaps6_reading_list_enum.sql`.
- One gate, `reading_list_is_visible()`: the owner's own list, or a public one that moderators haven't taken away and whose owner isn't blocked either way. `reading_list()`, the report form and `browse_stories('reading_list', <id>)` all ask it, so a private list looks the same as no list.
- A list's stories are a story list like any other: `listed_stories()` finds them through the list's own rows and then applies every reader rule (rating, blocks, moderation, unlisted and private stories), so a 14-year-old never sees a 16+ story in someone's public list and the count on the row matches the page.
- How a click travels: `LibraryBookshelves` on `/library` (one `BookshelfBand` per bookshelf, NEWLOOK-6) → `useReadingLists` → `my_reading_lists()`. "New bookshelf" (once "New list") → `NewReadingListForm` → `create_reading_list()` → the list's page, `ReadingListPage` at `/library/lists/:listId` → `reading_list()` and `browse_stories()`. On the story page, `AddToReadingList` (inside `StoryReadingActions`) → `story_reading_lists()` and `set_story_in_reading_list()`.
- The owner's tools (`ReadingListOwnerTools`): rename and "Who sees it" (`update_reading_list()`; making a list public needs an active account and a member of 18 or over, so under 18 the choice isn't shown, SHELF-18), "Remove" per story, and "Delete list" with a second click (`delete_reading_list()`; a list an open case holds is only marked deleted).
- Limits: 3 bookshelves per person and 10 books on each on the free plan (CALM-4, Robert, 20 Nov 2026; settings `reading_lists_max` and `reading_list_stories_max`). Since V86 (Robert, 12 Dec 2026; `…_v86_library_no_limits.sql`) `create_reading_list()` and `set_story_in_reading_list()` apply them only when `can_use_premium('library_unlimited')` is false, and every member has Premium until payments exist, so nobody meets them today and no member page writes them (board E44); a member already over either keeps everything. A bookshelf draws its latest 20 covers (`reading_list_json()`, CLAUDE.md rule 20). A name is one line of 1 to 60 characters, used once per person, capitals aside.
- The look (CALM-4): the interface calls them bookshelves ("raft", "rafturi"). On the Library's Shelves tab (board C01, NEWLOOK-6, V86) `BookshelfBand` draws each one as a coloured band: its books (`BookshelfBook`) with a 2 px reading line, then one "Add a story" place (`AddStoryPlace`, a link to Read), with "6 stories" and "Rename shelf" over it, and "Private · Only you see bookshelves" in the header; with none yet, board C08's "No bookshelves yet" with Find a story and Make a bookshelf. "Add to a bookshelf" (board C03) is a panel under the story page's library button (`BookshelfPopover`, a non-modal dialog that Escape, Close × or a press outside closes) with one `BookshelfChoiceRow` per bookshelf (its colour, "4 stories", a + or a pressed tick), "New bookshelf" last and the Library drop-down under them (`story_reading_lists()` sends `book_count`).
- Reportable as `reading_list` (CLAUDE.md rule 6): `<ReportButton>` on a public list someone else opens; branches in `reportable_item_owner()`, `reportable_item_summary()`, `case_item_content()` and `notification_item_json()`. Both tables are in Download my data and go with the account.
- "Notification settings" in "What you follow" (`FollowingSection`) opens `/settings#notifications`.
- Tests: `supabase/tests/database/328-reading-lists.test.sql`, `389-bookshelf-limits.test.sql` (the free plan's limits, premium closed), `515-library-no-limits.test.sql` (V86: no limit while premium is open to all), `src/features/library/lib/readingListAddress.test.ts`, `e2e/reading-lists.spec.ts`.

## Sharing a chapter and the quote card (S1-E4-05, S1-E4-07; READ-4c)

- Where it lives: `src/features/sharing/` (see its README). The reader screen adds `ShareButtonWhenNear` to `ChapterEnd`'s row (it fetches `ShareButton` when the row nears the screen, `src/lib/use-is-near.ts`) and `QuoteShareWatcher` under the chapter (it fetches `QuoteShareBar` on the first selection). With a mouse, `SelectionComment`'s dark bar over the words (boards B12, B14) opens a slot (`src/lib/selectionBarSlot.ts`) and `QuoteShareBar` portals Quote card, the passage link and Discuss into it after "Add a note"; on touch, or with notes off, they stay in the bar at the foot (NEWLOOK-5b); `reading/lib/toSharedChapter.ts` hands them only public things (address, titles, number, pen name).
- How a share travels: Share → on a touch screen with a share menu, `navigator.share()`; otherwise `copyText()` and the lazily loaded `ShareDialog` → `lib/countShare.ts` (fetched after the share) → `record_chapter_share()` → `chapter_shares` (a total per chapter per day, never who) → the hourly `compute_story_scores()` adds `story_share_points()` with the `ranking_weight_shares` setting. The link is `lib/shareLink.ts`: the chapter's address on the brand's website, with no query string.
- How a quote card travels: selecting text in `[data-protected-text]` → `useQuoteSelection` (once per frame) → the bar, if `quote_card_state()` allows it (fetched on the first selection by `QuoteShareWatcher`; signed in, readable, the writer's `stories.quote_cards_enabled` on) → `LoadedQuoteDialog` (fetched on the first press) → `QuoteCardDialog` draws the card on a canvas (`lib/quoteCard.ts`, never stored) → the first Copy image or Save image calls `make_quote_card()`, which records `quote_cards` (one per reader per chapter, Q17) and counts a share. "already_made" opens `QuoteLimitDialog`.
- Send in Messages (GAPS-7): `SendInMessagesLink` in both share dialogs (signed-in readers only) → `/inbox?show=messages&share=<story path>` (`src/lib/storyLinks.ts` accepts only a story, chapter or passage path of this website) → `useSharedLink` keeps the link while the reader picks a chat in the Inbox or starts one with New chat (`SharedLinkNotice` above the Inbox) → `MessageComposer` opens with it (`initialBody`) → it is sent only when the reader presses Send. `ChatMessages` draws story links of this website as router links (`splitStoryLinks()`); every other link stays plain text.
- Quote card backgrounds (GAPS-7): `useCardBackground` decides the card's background from a colour, the story's cover or the reader's own picture. The cover comes with `share_options()` (`cover`: its kind and, for a drawn one, its colours; `lib/coverBackground.ts`), an uploaded one through `story_cover_picture()`. The reader's own picture: `OwnPictureChoice` → `useQuoteCardPicture` → `pictures/api/quoteCardPicture.ts` → the private `quote-card-pictures` bucket → `register_quote_card_picture()` (one per reader; the earlier one is retired) → the picture check, as every upload → `my_quote_card_picture()`; `remove_my_quote_card_picture()` takes it away. `lib/quoteCard.ts` draws a picture blurred under a veil (`paintPicture`). Tests: `supabase/tests/database/329-quote-card-backgrounds.test.sql`.
- The writer's switch: "Quote cards" in `StoryStatusSection` → `update_my_story()` with `quote_cards_enabled`.
- Both actions have hourly limits in the `rate_limits` setting (`chapter_share`, `quote_card`). Tests: `supabase/tests/database/181-share-and-quote-cards.test.sql`, `src/features/sharing/lib/*.test.ts`, `e2e/share.spec.ts`.

## Forum categories, forums and subforums (S1-E8-01; FORUMS-1a)

- Where it lives: `src/features/forums/` (see its README) and `supabase/migrations/…_forums1_a_forum_categories.sql`.
- One table, three levels: `forums` holds categories (no parent, level 0), forums (level 1) and subforums (level 2); the trigger `forums_set_level()` sets the level and refuses a fourth. `forum_names` holds each one's name, description and posting hint per interface language, like tag names: forums are staff content, never locale-file text. F04: the posting hint shows under "First post" on New thread (`forum_posting_rules()` → `useForumPostingRules` → `PostEditor`'s `hint`), and `forums.post_word_limit` (2,000 for First chapters) is kept by the trigger `forum_posts_keep_word_limit` on every post, which refuses a longer one with the hint `body:too_many_words`.
- How the index travels: `/forums` → `ForumsPage` → `useForumIndex()` → `forum_index(language_code)` (anyone, signed out included) → `lib/forumTree.ts` puts pinned categories first in staff order, then the rest by latest activity (Q45). `/forums/:forumSlug` (`ForumPage`) reuses the same read for its breadcrumb and the forums inside it. Since bundle G8a both pages draw the large `page-title` (a utility in `src/styles/index.css`) and the same side column. Part b fills in the counts and the latest post.
- How staff change them: `/staff/forums` (owner and admin, the `settings` area) → `useForumAdmin()` → `admin_list_forums()`, `admin_save_forum()`, `admin_delete_forum()`, each logged in `audit_log`. Refusals come back as field hints ("ro:empty", "parent:too_deep", "slug:taken").
- Together's two shapes and the icons (S1-E20-03, S1-E20-28): `ForumsPage` shows `TogetherStarters` always; until a forum has five threads also `NewestThreads` (`forum_newest_threads()`) and `SmallForumGroups`, afterwards the categories with counts. Each forum and space has `icon` (`is_forum_icon()`, 62 names in `src/lib/forumIcons.ts`; the drawings in `components/icons/phosphor/forum/` come from `npm run icons:draw`, one file each). Staff choose a forum's in `ForumForm`, owners a space's in `SpaceForm` (`IconChoice`). Test `761`.
- Threads never close on their own (S1-E8-01, criterion 3): no job touches forums; test 221 checks `cron.job`.
- Tests: `supabase/tests/database/221-forum-categories.test.sql`, `src/features/forums/lib/*.test.ts`, `e2e/forums.spec.ts`.

## Forum threads and posts (S1-E8-02; FORUMS-1b)

- Where it lives: `src/features/forums/` (`api/forumThreads.ts`, `api/forumWrites.ts`, the thread components) and `supabase/migrations/…_forums1_b_threads_and_posts.sql`.
- Three tables, read only through functions: `forum_threads` (a public `thread_number` for the address, `last_post_at` for the list's order, Q45), `forum_posts` (`post_number` #1, #2… fixed for good, so a permalink never moves) and `forum_post_revisions` (earlier versions of edited posts; only moderators read them).
- How a thread travels: `/forums/:forumSlug` → `ThreadList` → `useThreadList()` → `forum_thread_list()`; `/forums/:forumSlug/:threadNumber?post=7` → `ThreadPage` → `useForumThread()` → `forum_thread()` (reads at least as far as #7, then the page scrolls to and focuses `#post-7`). Both apply blocks and moderation and never answer a user ID.
- How a post is written: `NewThreadPage` (`start_forum_thread()`), `ReplyForm` (`reply_to_forum_thread()`), `PostEditForm` (`edit_forum_post()`), `PostActions` (`delete_forum_post()`). Each goes through `require_forum_writer()` (the account gate and the post limit) and `check_forum_post_text()` (no HTML, no script links: rule 8). Refusals come back as hints ("body:html", "wait_minutes:12") that `lib/forumFailures.ts` turns into words under the right field.
- Safe display: `ForumPostText` draws only bold, italic, links, quotes and lists (react-markdown with `skipHtml`); links get `rel="nofollow ugc noopener"`.
- Reporting: `forum_thread` and `forum_post` are reportable types with their branches in the four shared functions; `ReportButton` sits on the thread and on every post.
- Account deletion and retention: a closed account's posts and threads stay, words included, under "Deleted account" with no link, picture, signature or rank (Q47; PRIVACY-FIX-1): the profile is closed, so `forum_person_json()`, `signature_json()` and `rank_of()` answer nothing, and the search's username filter skips it. `delete_account_forum_posts()` erases the earlier versions and the words of posts already deleted or removed. A post its author deletes loses its words 30 days on (nightly `purge-deleted-forum-posts`). Whatever a case holds is kept.
- Tests: `supabase/tests/database/222-forum-threads-and-posts.test.sql`, `src/features/forums/**/*.test.ts(x)`, `e2e/forum-threads.spec.ts`.

## Forum quotes and the quick reply (S1-E8-03; FORUMS-1c)

- Where it lives: `src/features/forums/hooks/useQuotePicks.ts` (the posts picked to quote), `components/ForumQuoteBlock.tsx` (one quote), `PostActions` ("Quote" and the "Add to quotes" chip), `ReplyForm` (the quick reply box, with the picked quotes above it) and `supabase/migrations/…_forums1_c_quotes.sql`.
- How a quote travels: "Quote" on #2 → `useQuotePicks().quoteOnly()` (that post alone, then focus moves to the reply box `#forum-reply-box`) → `ReplyForm` draws the pick from the posts on the page → "Post reply" → `reply_to_forum_thread(thread_number, body, quoted_posts)` → `forum_quotes_for_reply()` checks each is a live post of this thread the replier can read and puts them in thread order → `forum_posts.quoted_post_ids`.
- How a quote is drawn: `forum_thread()` → `forum_post_json()` → `forum_quote_json()` for each quoted post, as it is now. A reply stores which posts it quotes, never a copy of their words, so a post that is deleted, removed by staff or hidden from the reader by a block shows a marker in every quote instead of its words.
- Tests: `supabase/tests/database/223-forum-quotes.test.sql`, `src/features/forums/api/forumWrites.test.ts`, `e2e/forum-quotes.spec.ts`.

## Read and unread in the forums (S1-E8-04; FORUMS-1d)

- Where it lives: `src/features/forums/api/forumReads.ts`, `hooks/useForumReads.ts`, `components/MarkReadButton.tsx`, `NewForYou.tsx`, and `supabase/migrations/…_forums1_d_read_and_unread.sql`.
- The rule (the phpBB pattern): a post is new to a reader when someone else wrote it, they can read it, it came after `forum_read_since()` (the latest of their account's creation, their "Mark all as read" and the mark on its forum) and its number is after the last one they saw in that thread (`forum_thread_reads`). `forum_first_unread_post()` and `forum_unread_post_count()` apply it; `forum_has_unread()` asks it of every thread in a forum and the forums inside it.
- How a mark travels: the thread page → `useMarkThreadRead()` with the highest post number on screen → `mark_forum_thread_read()` (only moves forward). "Mark as read" / "Mark all as read" → `MarkReadButton` → `mark_forums_read(slug | null)` → one `forum_read_marks` row per forum inside, or one for the board. After a mark, the index, the lists and "New for you" read again.
- Where it shows: `forum_index()`'s `has_unread` (the dot on each forum), `forum_thread_summary_json()`'s `is_unread` and `first_unread_post` (the dot on each thread, and the list's link opens at the first new post), `forum_new_for_you()` (the side card). A visitor gets null: no dots.
- Privacy: both tables are readable only by their owner, in Download my data, and deleted with the account.
- Tests: `supabase/tests/database/224-forum-read-marks.test.sql`, `src/features/forums/api/forumReads.test.ts`, `e2e/forum-read-marks.spec.ts`.

## Sticky and locked threads, and "Don't bump" (S1-E8-05; FORUMS-1e)

- Where it lives: `src/features/forums/api/forumModeration.ts`, `hooks/useForumModeration.ts`, `components/ThreadModeration.tsx`, `LockedThreadNote.tsx`, the Pinned and Locked pills in `ThreadRow`, "Don't bump" in `ReplyForm`, and `supabase/migrations/…_forums1_e_sticky_and_locked.sql`.
- The columns: `forum_threads.is_sticky`, `locked_at`, `locked_by_user_id`, `lock_reason` and `bumped_at`. The forum's list is ordered by `bumped_at`, not `last_post_at`: a reply with "Don't bump" moves `last_post_at` (so "Latest post" and the unread checks stay true) but leaves `bumped_at`.
- How a moderator's change travels: the thread page's `ThreadModeration` (shown only when `forum_thread_header_json()` says `can_moderate`) → `useModerateThread()` → `admin_set_forum_thread_sticky()`, `admin_lock_forum_thread()` or `admin_unlock_forum_thread()` → `forum_thread_for_moderation()` checks `staff_may('moderation', 'act')` and the reason → the change and `log_staff_action()` in the same transaction.
- How a locked thread refuses: `reply_to_forum_thread()` raises hint `thread:locked`; the header's `can_reply` is false, so `ReplyForm` draws `LockedThreadNote` instead of the box. The note names "the moderation team", never the moderator.
- The list: `forum_thread_list()` puts every sticky thread first on the first page only, then pages the rest by `bumped_at`; "Show more threads" passes the last thread's `bumpedAt`.
- Tests: `supabase/tests/database/225-forum-sticky-and-locked.test.sql`, `src/features/forums/api/forumModeration.test.ts`, `e2e/forum-sticky-and-locked.spec.ts`.

## A forum's rules strip, a locked thread's pointer, and Preview (GAPS-9)

- Where it lives: `src/features/forums/components/ThreadRulesStrip.tsx`, `ThreadNextControl.tsx`, `ReplyPreview.tsx`, the "Go to …" link in `LockedThreadNote`, the extra buttons in `ThreadModeration`, `threadNumberFrom()` in `lib/forumAddresses.ts`, and `supabase/migrations/…_gaps9_forum_rules_and_pointers.sql`.
- The columns: `forums.rules_thread_id` (the one thread of a forum that holds its rules) and `forum_threads.continues_in_thread_id` (where a locked thread carries on; a check refuses it on an open thread, and unlocking clears it).
- How the strip travels: a moderator presses "Make rules thread" → `admin_set_forum_rules_thread()` (the same permission, reason and log as pin and lock; it also pins the thread) → `forum_thread_header_json()` answers `rules` on every other thread of that forum → `ThreadPage` draws `ThreadRulesStrip` under the heading: "Pinned", the title as a link, the first post's opening words (`forum_search_snippet()`), and "Locked: read only" when it is locked.
- How the pointer travels: on a locked thread the moderator types the other thread's number or pastes its address (`ThreadNextControl` → `threadNumberFrom()`) → `admin_set_forum_thread_next()` → the header's `lock.next` → `LockedThreadNote` links "Go to …".
- Who sees what: both links come from `forum_thread_pointer_json()`, which answers null unless `forum_thread_is_shown()` says the caller may open that thread, so a strip or a link never tells anyone a hidden thread's title. A moderator pointing at a thread they may not open gets the same "isn't there" as for a number that doesn't exist.
- Preview: "Preview" beside "Post reply" opens `ReplyPreview`, which draws what is in the box with `ForumPostText`, the component a posted reply uses (so raw HTML is never drawn). It is made on the reader's device and sends nothing.
- Tests: `supabase/tests/database/330-forum-rules-and-pointers.test.sql`, `src/features/forums/lib/forumAddresses.test.ts`, `src/features/forums/api/forumModeration.test.ts`, `e2e/forum-rules-and-pointers.spec.ts`.

## A forum thread's view total (GAPS-16d)

- Where it lives: `src/features/forums/hooks/useRecordThreadView.ts` (called by `ThreadPage`), `api/forumViews.ts`, the Views row in `ThreadSidePanel`, and `supabase/migrations/…_gaps16d_thread_views.sql`.
- The table: `forum_thread_views` (thread and total, one row per thread; no user ID). Moderation staff may read it; members see the number only through the thread page.
- How a view travels: the thread loads → `useRecordThreadView()` checks sessionStorage (`forum-counted-threads`, thread numbers only) → `record_forum_thread_view(thread_number)` adds one unless the caller is the starter or may not open the thread → `forum_thread_header_json()` answers `view_count`.
- Tests: `supabase/tests/database/345-thread-views.test.sql`, `src/features/forums/hooks/useRecordThreadView.test.tsx`, `e2e/forum-thread-views.spec.ts`.

## Poem mode (MUST-2)

- Where it lives: `src/features/writing/lib/poemMode.ts` (the `PoemMode` editor extension: Enter, paste, and `keepLineIndents()` on save), the Layout choice on the paper (`components/LayoutChoice.tsx`, LAYOUTS-1, below), `hooks/useChapterLayout.ts` → `setChapterLayout()` in `api/chapters.ts`; the reader's `src/features/reading/lib/poemStanzas.ts` (a rehype plugin `ChapterText` runs when `isPoem` is true) and the `.tmc-poem` styles in `src/styles/index.css`; `supabase/migrations/…_must2_poem_mode.sql`.
- How a poem travels: the writer picks Poem under Layout → `set_chapter_layout()` → `chapters.layout` (and `is_poem`, kept in step) → the editor's storage turns on the poem Enter → each save runs `keepLineIndents()` so leading spaces become non-breaking spaces → `save_chapter_draft()` stores Markdown with hard breaks ("  \n") → `get_chapter()` answers `is_poem` → `ChapterText` draws each paragraph as a `role="group"` stanza and each line as a `span.tmc-poem-line`.
- A new chapter of a Poetry story starts in poem mode (trigger `chapters_start_layout`, LAYOUTS-1).

## Chapter layouts (LAYOUTS-1; Robert, 27 Nov 2026, 17:34 UTC, boards D14 and D15)

- One Layout per chapter, Prose, Play or Poem, so one story can mix them: `chapters.layout`. The story's form sets a new chapter's layout (Poetry a poem, Plays a play; trigger `chapters_start_layout`); `is_poem` stays and follows it (trigger `chapters_keep_layout_in_step`), so readers and exports that read it keep working.
- Where it lives: `supabase/migrations/…_layouts1_chapter_layout.sql` (`set_chapter_layout()`, and `story_chapter_progress()` answers `layout`); `src/features/writing/components/LayoutChoice.tsx` (a SegmentedControl on the paper's "Chapter 16" line, in `EditorPaper`) with `hooks/useChapterLayout.ts`; the chapter list's "Play · Draft" in `src/features/atlas/components/WritingChapterList.tsx`.
- What a play or poem is stored as (shared with the classics loader): the chapter's Markdown subset, one block per paragraph. Play: `## Act`, `### Scene`, a speech `**NAME:** words` (inline directions in italics), a stage direction a whole italic paragraph. Poem: one paragraph a stanza, lines joined by hard breaks, an indent 4 non-breaking spaces a step (up to 4), a poem's title `### Title`. The play editor and reader came in LAYOUTS-2 and 3, the poem's in LAYOUTS-4.
- Tests: `supabase/tests/database/423-chapter-layouts.test.sql`, `e2e/chapter-layouts.spec.ts`, `e2e/poem-mode.spec.ts`, `e2e/poem-layout.spec.ts`.

## Film scripts (S1-E3-25)

- What it adds: the layout `script`, with six kinds of line (scene, action, character, how it is said, dialogue, transition). A new chapter of a story in the Screenplays genre starts in it (trigger `chapters_start_layout`); a story that already writes plays stays a play.
- How it is stored: ordinary Markdown (`src/lib/chapter-script-blocks.ts` says how each kind is written), so switching layouts keeps every word. Names and scenes show in capitals; the text keeps them as typed.
- Where it lives: `src/features/writing/lib/scriptNodes.ts` (the editor block), `lib/scriptDocument.ts` (Markdown ↔ lines), `lib/scriptMode.ts` (Enter, Tab, typing and paste), `hooks/useScriptCaret.ts`, `src/features/reading/lib/filmScript.ts` (the reader's page), the `.tmc-script` styles in `src/styles/index.css`, and `src/lib/word` and `src/lib/pdf` (the Word file is Courier 12 with script margins). The apps show the words as plain text and send editing to the website.
- Tests: `supabase/tests/database/775-film-script-layout.test.sql`, `scriptDocument.test.ts`, `filmScript.test.ts` and the Word and PDF layout tests.

## Song lyrics and audio drama (S1-E3-27, S1-E3-26; boards D34 and D35)

- What they add: no new layout. A song is a poem whose stanzas can have a name ("Verse 1", "Chorus"), and an audio drama is a play that also has lines of sound and music. The genres Song lyrics and Audio drama (migration 101717) start a new chapter in the right layout and show the buttons; a chapter that already has such a line keeps them when the genre changes.
- How they are stored: ordinary Markdown, so the apps, the search and every other layout read the words as before. A part's name is the stanza's first line, `**[Chorus]**`; a sound is a paragraph, `**[Sound]** Wind.`. `src/lib/chapter-bracket-names.ts` reads both, and `src/lib/layout-words.ts` holds the words in ten languages. The buttons write the word in the story's language.
- Where they live: the editor in `src/features/writing/lib/songParts.ts`, `songMode.ts` and `playSounds.ts` (beside `playMode.ts`) with `hooks/useSongCaret.ts`; the reader in `src/features/reading/lib/poemStanzas.ts` and `playScript.ts`; the line over the title in `ChapterReaderHeader.tsx`; the files in `src/lib/word` and `src/lib/pdf`; the styles `.tmc-song-part` and `.tmc-play-sound` in `src/styles/index.css`.
- Tests: `supabase/tests/database/778-songs-and-audio-drama.test.sql`, `songMode.test.ts`, `playSounds.test.ts`, `chapter-bracket-names.test.ts`, `ChapterText.test.tsx`, the Word and PDF layout tests and `e2e/songs-and-audio-drama.spec.ts`.

## Recipe and how-to chapters (COOK-1; plan "Cookbooks and how-to guides", boards K01 to K08)

- What it adds: two more chapter layouts, `recipe` and `how_to`, for Non-fiction stories only and only while the `recipe_templates` flag is on (`set_chapter_layout()` answers `not_allowed` otherwise). The words of the chapter stay in `draft_body` and `published_body` like any chapter; the structured parts (servings, times, ingredients with amounts, steps with timers, tips, allergens and diet (vegetarian, vegan, gluten free) for a recipe; difficulty, times, what it makes, materials, tools, safety notes (required once the writer ticks sharp or power tools, heat or chemicals) and steps with a check for a how-to) live in `chapters.draft_layout_fields` and `chapters.published_layout_fields` (JSON objects).
- How a field travels: the editor (COOK-2) → `save_chapter_layout_fields(chapter_code, fields, expected_version)`, which checks the owner and the version like `save_chapter_draft()`, tidies the JSON through `clean_layout_fields()` (unknown keys dropped, text trimmed and cut to length, numbers kept in range) and answers what `layout_fields_missing()` still lists → on publish, the trigger `chapters_publish_layout_fields` refuses a writer's publish while a required field is empty (hint `layout_fields_missing`) and copies the draft fields to `published_layout_fields` → `get_chapter()` answers `layout_fields` only for a recipe or how-to with published words.
- The same shapes in TypeScript: `src/schemas/layoutFields.ts` (zod schemas, the 14 EU allergens, `missingLayoutFields()` that matches the SQL), for the editor and the reader.
- Tests: `supabase/tests/database/558-cook1-recipe-and-how-to-fields.test.sql`, `src/schemas/layoutFields.test.ts`.

## The recipe editor (COOK-2a; board K04-RecipeEditor)

- What a writer sees: in a Non-fiction story, with the `recipe_templates` flag on, the Layout choice offers Recipe and How-to (`offeredLayouts()` in `api/chapters.ts`). Five names don't fit side by side on a phone or a small laptop, so there they are a drop-down (`LayoutChoice` on the paper below 1024 px, `EditorBarLayouts` in the bar from 1024 to 1439 px; the bar's segments from 1440 px; COOK-QA). The flag is on since COOK-QA. A Recipe chapter's paper holds boxes in place of the text: Serves and times (with the worked-out total), Ingredients (amount, unit from a list or none, ingredient, note; group headings), Steps (each with an optional timer), Tips and The story behind it. Every row moves with Move up and Move down buttons and has Remove. "This recipe" in the right column ticks the 14 EU allergens and the diets. Problems show only after a refused publish: a list at the top and a message beside each part.
- Where it lives: `src/features/writing/hooks/useRecipeFields.ts` (the draft, its problems, `readFields()`, `readMarkdown()`, `checkBeforePublish()`), `lib/recipeDraft.ts` (saved JSON ↔ typed text, `recipeProblems()`, `moveRow()`, `stepsFromText()`), `lib/recipeMarkdown.ts` (the chapter's Markdown written from the fields), `lib/fieldLayoutSwitching.ts` (what switching to and from Recipe or How-to does to the words), `hooks/useFieldLayouts.ts` (the Layout and both field layouts' boxes for the editor page), `api/layoutFields.ts`; components `RecipeFieldsEditor.tsx`, `RecipeFactsEditor.tsx`, `RecipeTimeFields.tsx`, `IngredientRowsEditor.tsx`, `RecipeStepsEditor.tsx`, `RecipeTipsEditor.tsx`, `RecipeRowButtons.tsx`, `RecipeTicksBox.tsx`; amounts and units in `src/lib/recipe-amounts.ts`.
- How a recipe travels: a box changes → `useRecipeFields().update()` → autosave's `markChanged()` → `useAutosave` saves the Markdown written from the fields with `save_chapter_draft()`, then the fields with `save_chapter_layout_fields()` (the new version handed on). So publish, word count, search, the teaser and the Word file keep working on a recipe as on prose. Publish first runs `checkBeforePublish()` (through `isReadyToGoLive()`, in `useChapterPublishing`'s third argument); a refusal closes the Publish dialog and moves focus to the list of what is missing (`hooks/useMissingPartsFocus.ts`, `components/MissingPartsList.tsx`; COOK-QA); the database trigger checks again.
- Switching: Prose, Poem or Play to Recipe turns the paragraphs into steps while the recipe is empty; Recipe back to a written layout loads the recipe's Markdown into the editor, so every word stays. The text editor stays mounted, hidden, while the chapter is a recipe.
- Tests: `src/features/writing/lib/recipeDraft.test.ts`, `lib/recipeMarkdown.test.ts`, `lib/fieldLayoutSwitching.test.ts`, `components/RecipeFieldsEditor.test.tsx`, `src/lib/recipe-amounts.test.ts`.

## The recipe reader (COOK-2b; board K01-RecipeReader)

- What a reader sees: a Recipe chapter shows its fields in place of the text: a facts row (Serves, Prep, Cook, Rest, Total), Ingredients with a servings scaler (minus and plus, "Recipe serves 4" and Reset once changed) and a tick button on every row ("Got it"), numbered Steps with a timer button where the writer set one, then Tips, The story behind it (with the writer's pen name or @username), the "Contains:" allergen and diet line and a fixed food safety notice.
- Where it lives: `src/features/reading/recipe/` (`RecipeChapter.tsx`, the lazy entry, and `RecipeFactsRow.tsx`, `RecipeIngredients.tsx`, `RecipeServingsScaler.tsx`, `RecipeSteps.tsx`, `RecipeStepTimer.tsx`, `RecipeNotes.tsx`; `recipeReading.ts` for reading the fields, amounts at the chosen servings and ticks; hooks `useRecipeTicks.ts`, `useStepTimer.ts`, `useRecipeTimeWords.ts`); texts in the lazy `recipes` namespace (`registerRecipeTranslations.ts`); right-click and copy stay off through `hooks/useCopyProtection.ts`, shared with `ProtectedChapterText`.
- How a recipe reaches the page: `get_chapter()` returns `layout_fields` with the whole text → `chapterFactsFrom()` keeps it as `layoutFields` (unread) → `ReadingPaper`'s `RecipeOrText` loads `RecipeChapter` with `React.lazy` only for `layout === 'recipe'`, so the chapter reader's first download doesn't grow. While it loads, or when the fields can't be read (or hold neither ingredients nor steps), the chapter's Markdown text shows: COOK-2a writes it from the same fields on every save.
- Amounts: `ingredientAmountText()` scales with `scaleQuantity()`, turns 1000 g or more into kg and 1000 ml into l, writes list units in the reader's language and keeps a typed unit as written; "to taste" never changes. Ticks live only in this browser (`localStorage`, key `recipe-ticks:<chapter id>`); nothing is sent. A timer counts down from a clock time, plays one short tone at the end, says "N min done" and never moves on by itself.
- Tests: `src/features/reading/recipe/recipeReading.test.ts`, `recipe/RecipeChapter.test.tsx`.

## The cook view (COOK-4a; board K03-CookView)

- What a reader sees: "Open cook view" beside a Recipe chapter's Steps heading opens one step at a time over the whole page: Exit cook view, the chapter's title and "Arrow keys move between steps." (plus "The screen stays on." when the browser keeps it on), then "Step 5 of 7", progress dots, the step in big type, the step's timer as the big main button, and large Previous and Next step buttons. ← and → move, Space starts or pauses the step's timer, Escape leaves. No ads or comments show: it is a native modal `<dialog>` over everything.
- Where it lives: `src/features/reading/recipe/CookView.tsx` (inside the recipe's lazy chunk), `CookStepPanel.tsx` (the step with its buttons, also on `/c/cookbooks`, S1-E11-99), `CookTimers.tsx`, `cookViewMemory.ts` (step and open state on this device for 12 hours, `recipeStepId()`), `useScreenWakeLock.ts` (Screen Wake Lock API, asked again when the tab shows); `RecipeStepTimer.tsx` takes a `place` (`step`, `cookCurrent`, `cookOther`).
- Timers: every step's timer stays mounted while the chapter is open, so a timer started on one step keeps running on the next ("Step 1: Pause, 3:12 left") and after Exit cook view; none moves on by itself.
- Coming back: Exit cook view and Escape scroll the chapter to the same step (`recipe-step-N`); a view left open less than 12 hours ago opens again on load on the same step. Board K03's "For this step" line is left out: steps don't name their ingredients yet.
- Tests: `src/features/reading/recipe/CookView.test.tsx` (with `cookViewMemory`).

## Photos in a recipe or a how-to guide (S1-E3-14, COOK-4g)

- What it adds: "Photo of the dish" (or "Photo of the finished piece") at the top of the editor's boxes and "Add picture" in every step. Readers meet the first photo above everything else and a step's photo under its step; the cook view shows it with the step. Photos are optional.
- Where a photo is stored: twice, on purpose. The fields hold `picture: { id, alt }`, which only says where the photo goes. The chapter's Markdown, written from the same fields on every save, holds the ordinary picture line `![alt](picture:<id>)`, and that line is what `get_chapter()`, the storage read rules, the picture check and the moderation pages already read. So a recipe's photo gets the same protection as a picture in the text, with no rule of its own.
- Database: `supabase/migrations/20270205101348_s1_e3_14_recipe_and_guide_pictures.sql`: `layout_picture()` checks one photo's ID and alt text, `layout_picture_ids()` lists a chapter's photos, and `clean_layout_fields()` keeps `picture` on the recipe, the guide and their steps. A step may hold only a photo while it is a draft; its words are still required to publish.
- Editor: `src/features/writing/components/LayoutPhotoSection.tsx` (the top photo) and `LayoutPictureField.tsx` (one photo: the button, or the card), `ChapterPictureCard.tsx` (picture, state, alt text, Replace and Remove, shared with the text editor's `ChapterPictureNodeView`), `hooks/useChapterForNewPicture.ts` (the chapter a new photo belongs to, or null while `picture_uploads` is off), `lib/layoutPictureMarkdown.ts` (the picture lines in the Markdown). `PictureInsertDialog` uploads and hands the new picture back through `onAdded`.
- Reader: `src/features/reading/recipe/LayoutPictureView.tsx` draws `ChapterPicture` with the state and signed address `get_chapter()` sends in `pictures`; `CookView.tsx` shows a photo only once it is visible.
- Switching layouts keeps every photo: recipe to prose turns it into a picture in the text, and a paragraph that is only a picture becomes the photo of the step above it.
- Tests: `supabase/tests/database/606-recipe-and-guide-pictures.test.sql`, `components/LayoutPictureField.test.tsx`, `lib/recipeMarkdown.test.ts`, `lib/fieldLayoutSwitching.test.ts`, `recipe/RecipeChapter.test.tsx`, `recipe/CookView.test.tsx` and "photos of the dish and of a step reach readers in their places" in `e2e/cookbooks.spec.ts`.

## Printing a recipe (COOK-4b; board K07-PrintRecipe)

- What a reader gets: Print beside Open cook view (or the browser's own Print) puts one recipe on one A4 page: the book and recipe number, the title, the facts in one line, Ingredients on the left at the servings chosen in the scaler, Steps on the right with their times, The story behind it, the allergen and diet line, and a foot with the writer's @username, the web address and the food safety line. No bars, ads, comments or ticks reach the paper.
- Where it lives: `src/features/reading/recipe/RecipePrintSheet.tsx` (drawn into `<body>` through a portal only between the browser's `beforeprint` and `afterprint`, with `flushSync`, so the recipe is never in the page twice), `useRecipeFacts.ts` (the facts in words, shared with `RecipeFactsRow`), and the `.recipe-print-sheet` print styles in `src/styles/index.css`.
- Tests: `src/features/reading/recipe/RecipeChapter.test.tsx` ("prints only the recipe sheet").

## A cookbook's contents (COOK-4c; board K05-Cookbook)

- What a reader gets: on the story page of a book with Recipe chapters, the chapter list becomes "Recipes" with how many there are, two filters (Vegetarian, Under 30 min) and a table: number, recipe (a link), total time and diet marks in words. A book of how-to guides says "Steps" and shows the difficulty instead. Ten rows show, then "Show N more". The owner keeps the ordinary list with drafts and scheduled chapters.
- Where it lives: `supabase/migrations/20270205101259_cook4c_cookbook_contents.sql` (`layout_fields_summary()` works out total minutes and diet or difficulty; `story_page_chapters()` now sends each chapter's `layout` and `layout_summary`), `src/features/reading/lib/layoutSummary.ts` (reads that JSON safely), `lib/cookbookContents.ts` (when the contents show and what the filters keep: a vegan recipe counts as vegetarian, a recipe with no ticks or no times never shows under a filter) and `recipe/CookbookContents.tsx` (a lazy chunk, texts in the `recipes` namespace).
- Tests: `supabase/tests/database/559-cook4c-cookbook-contents.test.sql`, `lib/cookbookContents.test.ts`, `lib/layoutSummary.test.ts`, `recipe/CookbookContents.test.tsx`.

## Printing a whole cookbook (COOK-4d; boards K05-Cookbook hero and K07b)

- What a reader gets: a book of recipes says "Start cooking" in its hero and opens its first published recipe (a reader with a place still gets "Continue chapter 3"). Signed-in readers of a recipe or how-to book get "Print the book" under Add to library: it says "Preparing 26 pages" while it reads the book, then the browser prints a title page (title, @username, "24 recipes · 26 pages"), Contents (title, total time, page) and one recipe or how-to a page. Only published chapters print; amounts print at the servings each recipe is written for.
- Where it lives: `supabase/migrations/20270205101300_cook4d_cookbook_print.sql` (`cookbook_print()`: null for visitors, app-only stories and the mature gate, the same rules as `get_chapter()`), `src/features/reading/api/cookbookPrint.ts` (reads each chapter's fields through `readRecipeFields`/`readHowToFields`), and in `recipe/` (lazy, texts in `recipes.book.*`): `CookbookReadButton.tsx`, `PrintBookButton.tsx`, `BookPrintSheet.tsx`, `RecipeSheet.tsx` (the one-recipe page, shared with `RecipePrintSheet`), `HowToSheet.tsx` and `bookPages.ts`. `StoryHeroActions` loads the two buttons lazily; `StoryReadButton` takes `startWords`.
- How it prints: the book goes into `<body>` through a portal only after the data arrives; an effect calls `window.print()` and `afterprint` takes it out again. The print styles `.recipe-print-book` in `src/styles/index.css` hide every other child of `<body>` with `display: none` (so a long story page adds no blank paper) and start each `.recipe-print-page` on a new page.
- Tests: `supabase/tests/database/560-cook4d-cookbook-print.test.sql`, `api/cookbookPrint.test.ts`, `recipe/PrintBookButton.test.tsx`, `components/StoryHeroActions.test.tsx`.

## The Cookbooks and guides shelf (COOK-4e; boards K06 and K06b)

- What a reader gets: on Read, between the earlier rows and the genre rows, a "Cookbooks and guides" row of books with a published recipe or how-to chapter (newest first, at most 20, View to `/discover/all/cookbooks`), shown only once 5 or more are out. Each card says "Cookbook" (a recipe inside) or "How-to" (only how-tos). Under it, four doors (Cookery, Crafts and making, Home and garden, Food and drink) open those genre pages with "N books"; a door with none is left out. On those four genre pages, chips (Recipes, How-to, Vegetarian, Under 30 min) narrow the list to books with a matching chapter; they live in the address (`?cook=recipes,quick`) beside the usual filters and sort.
- Where it lives: `supabase/migrations/20270205101301_cook4e_cookbook_shelf.sql` (`story_has_cookbook_chapter()` with the chip words, the `cookbooks` list kind in `is_story_list_kind()` and `list_holds_story()`, `story_cookbook_kind()` in `story_list_row_extras()`, and `cookbook_genre_counts()`, which counts `listed_stories()` so every reader rule holds), `src/features/discovery/components/CookbookShelf.tsx` (row and doors, on `DiscoverPage`'s "categories" word), `hooks/useCookbookDoors.ts` → `api/cookbookDoors.ts`, `components/CookbookChipRow.tsx` and `lib/cookbookChips.ts` (reading and writing the chips, and `cookbookListOf()`, which turns a genre page with chips into the cookbooks list with the genre kept), `src/components/icons/CookbookDoorIcon.tsx`. The chip code stays out of the first load (`lib/listAddresses.ts` and `api/storyLists.ts` only know the list's name), so it reads `?cook=` in `StoryListPage` and writes it in `useListChange()`.
- Tests: `supabase/tests/database/561-cook4e-cookbook-shelf.test.sql`, `lib/cookbookChips.test.ts`, `components/CookbookShelf.test.tsx`.

## Search by ingredient (COOK-4f)

- What a reader gets: search finds a cookbook by what it cooks with and a guide by what it is made with. "plums", "recipes with plums" or "rețete cu prune" find a book whose published recipe lists plums; "jigsaw" finds a guide that lists one among its tools. Each recipe's or guide's title (the dish or project name) counts too.
- Where it lives: `supabase/migrations/20270205101302_cook4f_ingredient_search.sql`. `story_layout_search_text()` writes, for each published recipe and how-to chapter that staff haven't hidden or removed, its title, ingredient and material names (never a group heading), tools and the kind words ("recipe", "rețetă", "how-to", "ghid"); `story_search_text()` adds it to what a story is found by, so `refresh_story_search_document()` keeps it in `story_search_documents` with every other word. Two triggers rebuild a book's row: `story_search_on_layout_chapter_change` on `chapters` (published, updated, unpublished, deleted, layout or title changed) and `story_search_on_layout_moderation` on `moderated_items` (hidden, removed or restored). Only published fields count, never a draft; unlisted, private and too-old books stay out because `browse_stories()` lists only what the reader may see.
- The title prompt: an empty recipe title says "Dish name" and a how-to's "Project name" (`src/features/writing/lib/chapterTitlePrompt.ts`, in `EditorPaper`), because the title is what search and the contents show (Review finding 2).
- Tests: `supabase/tests/database/562-cook4f-ingredient-search.test.sql`, `src/features/writing/lib/chapterTitlePrompt.test.ts`.

## The how-to editor (COOK-3a; board K02-HowToChapter)

- What a writer sees: in a Non-fiction story with `recipe_templates` on, Layout offers How-to beside Recipe. A How-to chapter's paper holds boxes in place of the text, in the order readers meet them: Difficulty and time (Easy, Some practice or Hard; hours and minutes; Makes), Materials (amount, a typed unit, material, note), Tools, Safety notes (always before the steps), Steps (each with an optional check line) and The story behind it. "This guide" in the right column holds the switch "Sharp or power tools, heat or chemicals", which makes Safety notes required. Problems show only after a refused publish.
- Where it lives: `src/features/writing/hooks/useHowToFields.ts`, `lib/howToDraft.ts` (saved JSON ↔ typed text, `howToProblems()`, `totalMinutesOf()`), `lib/howToMarkdown.ts` (the chapter's Markdown written from the fields); components `HowToFieldsEditor.tsx`, `HowToFactsEditor.tsx`, `MaterialRowsEditor.tsx`, `ToolRowsEditor.tsx`, `HowToSafetyEditor.tsx`, `HowToStepsEditor.tsx`, `HowToSettingsBox.tsx`; rows reuse `RecipeRowButtons.tsx`.
- How a guide travels: exactly as a recipe. `useFieldLayouts()` keeps both field layouts' states and `active()` picks the chapter's current one for the autosave (`readMarkdown()`, `readFields()`); publish runs `isReadyToGoLive()` (`useChapterPublishing`'s third argument), and the database trigger checks again.
- Switching: into How-to, the paragraphs become steps while the guide is empty; out of it, the guide's Markdown goes into the editor; Recipe to How-to does both, so the recipe's words reach the guide's steps.
- Tests: `src/features/writing/lib/howToDraft.test.ts` (with the Markdown), `components/HowToFieldsEditor.test.tsx`, `lib/fieldLayoutSwitching.test.ts`; both editors, both readers, the cook view and the contents in a browser at every width: `e2e/cookbooks.spec.ts` (COOK-QA), and what is live: `supabase/tests/database/578-cookqa-recipe-templates-on.test.sql`.

## The how-to reader (COOK-3b; board K02-HowToChapter)

- What a reader sees: a How-to chapter shows its fields in place of the text: a facts row (Difficulty, Time, Makes), Materials and Tools side by side from 768 px with a tick button on every row ("Got it"), Safety notes with a shield, always before the steps, numbered Steps with a tick ("Done: step N") and the writer's check line under a step, then The story behind it with the writer's pen name or @username. One "Clear ticks" empties all three lists.
- Where it lives: `src/features/reading/recipe/` beside the recipe reader (`HowToChapter.tsx`, the lazy entry, and `HowToFactsRow.tsx`, `HowToLists.tsx`, `HowToSafetyNotes.tsx`, `HowToSteps.tsx`, `TickButton.tsx`; `howToReading.ts` for reading the fields and writing amounts); texts in the same lazy `recipes` namespace (`howTo.*`); copy protection through `useCopyProtection`.
- How a guide reaches the page: as a recipe. `ReadingPaper`'s `RecipeOrText` picks the lazy view from `FIELD_VIEWS` by `layout` (`recipe` or `how_to`), so each loads its own chunk and the chapter reader's first download doesn't grow. While it loads, or when the fields can't be read (or hold neither materials nor steps), the chapter's Markdown text shows.
- Ticks live only in this browser (`localStorage`, keys `recipe-ticks:<chapter id>:materials`, `:tools` and `:steps`, through `useRecipeTicks(chapterId, list)`); nothing is sent. Guides don't scale, so amounts show as typed.
- Tests: `src/features/reading/recipe/HowToChapter.test.tsx` (with `howToReading`).

## The play editor (LAYOUTS-2; board D14-EditorPlay)

- What a writer sees in a play: the bar "Formatting, play layout" (Bold, Italic, Act or scene, Character, Line, Direction, fn, Undo), names in a 148 px column beside their lines (above them on phones), directions in italics at the line's edge, a tag at the right margin saying what Enter does, names suggested under a name from the story's cast, and the Characters panel in the right column (in the plan's sheet below 1024 px); on phones the cast rides above the bar as chips.
- Where it lives: `src/features/writing/lib/playNodes.ts` (the editor blocks `playSpeech` = `playName` + `playLine`, and `playDirection`), `lib/playDocument.ts` (stored Markdown ↔ play blocks, paste rules, counts, suggestions), `lib/playCommands.ts` (change a block's type, start the next speech, put a name in), `lib/playMode.ts` (Enter, Tab, "(", "NAME:", Up and Down, Escape, paste, the caret's mark); `hooks/usePlayCaret.ts`, `hooks/usePlayCast.ts` → `api/playCast.ts`; `components/PlayCastPanel.tsx`, `PlayCastForm.tsx`, `PlayNameSuggestions.tsx`, `PlayBlockTag.tsx`, `PlayNameBar.tsx`; the `.tmc-play` styles in `src/styles/index.css`; `src/schemas/playCast.ts`.
- How a speech travels: the writer types a name, Enter, then the line → `useChapterEditor().readBody()` → `editorDocumentToMarkdown()` writes `**Mara:** words` (`playBlockToParagraph()`) → `save_chapter_draft()`; on load `documentForLayout()` reads it back into play blocks with `toPlayDocument()`. Switching a play to prose or a poem turns the blocks back into paragraphs; the stored text is the same.
- The cast: `stories.play_cast` (a JSON list of `{name, note}`), changed only by `set_story_cast(story_slug, cast_list)`, which checks the owner and the shape (`play_cast_problem()`: at most 60, names 1 to 40 characters and never twice, notes up to 80). Readers see it at the start of a play and behind the bar's Characters button (LAYOUTS-3); it is not Story Atlas's private `story_characters`.
- Tests: `supabase/tests/database/428-play-cast.test.sql`, `src/features/writing/lib/playDocument.test.ts`, `lib/playMode.test.ts`, `e2e/play-editor.spec.ts`.

## The play reader (LAYOUTS-3; board B16-ReaderPlay)

- What it does: a chapter whose layout is 'play' reads like a printed script: each speaker's name in a column at the left of its line from 600 px (above the line on phones), stage directions in italics lined up with the lines, the direction that opens a scene centred; " · Play" in the eyebrow; the story's cast in a Characters box under the byline and in a panel from the people button in the chapter bar.
- How it travels: `get_chapter()` answers `layout` and, for a play only, `play_cast` (migration `…_layouts3_play_reader.sql`) → `api/chapter.ts` (`layout`, `playCast` via `readStoredCast()`) → `ChapterText` with `isPlay` runs the rehype plugin `src/features/reading/lib/playScript.ts` (it changes only classes and children, so block numbers, shared spots and paragraph comments still match) → the `.tmc-play` styles, shared with the editor. The cast: `components/PlayCastBox.tsx` (in `ChapterReaderHeader`), `ChapterCharactersControl.tsx` (the bar button) and `ChapterCharactersPlace.tsx` (the panel, opened through `useReaderTools`' one-panel-at-a-time state), both drawing `PlayCastList.tsx`.
- Tests: `supabase/tests/database/429-play-reader.test.sql`, `src/features/reading/components/ChapterText.test.tsx`, `e2e/play-reader.spec.ts`.
- Tests: `supabase/tests/database/350-poem-mode.test.sql`, `src/features/writing/lib/poemMode.test.ts`, `src/features/reading/components/ChapterText.test.tsx`, `e2e/poem-mode.spec.ts`.

## The poem editor and reader (LAYOUTS-4; boards D15-EditorPoem and B17-ReaderPoem)

- What it does: in a poem the bar is "Formatting, poem layout" (Bold, Italic, Poem title, Indent, Outdent, Stanza break, Align left, Centre, Link, fn, Undo; fewer on phones). Tab indents the line with the caret one step (four spaces, up to four steps) and Shift+Tab takes one back; Escape, then Tab, leaves the text. "This poem" beside the paper (in the plan's sheet below 1024 px) holds Alignment, Left or Centre, the count "11 lines · 3 stanzas · 84 words" and the keys; the paper's foot counts lines and stanzas too, and a faint dashed line marks each stanza gap while writing. Readers see " · Poem" in the eyebrow, a long line hanging under its own indent (1.4 em plus 1.5 em a step, 1.2 em on phones; NEWLOOK-5b), every fifth line numbered in the margin (board B17), a narrower column, a centred poem centred with its indents left out, and poem titles in Literata 600 22/30.
- Where it lives: `src/features/writing/lib/poemCommands.ts` (`currentPoemLine()`, `indentPoemLine()`, `breakPoemStanza()`, `poemCounts()`), the Tab, Shift+Tab and Escape keys in `lib/poemMode.ts`, the poem buttons in `components/EditorToolbar.tsx`, `components/PoemPanel.tsx`, `hooks/usePoemAlignment.ts` → `setChapterPoemAlignment()` in `api/chapters.ts`; the reader's `applyLineIndent()` in `src/features/reading/lib/poemStanzas.ts` (the `tmc-poem-indent-1` to `-4` classes), `ChapterText`'s `isCentredPoem`, the eyebrow in `ChapterReaderHeader.tsx`; the `.tmc-poem` styles in `src/styles/index.css`; `supabase/migrations/…_layouts4_poem_layout.sql`.
- How the alignment travels: Centre in "This poem" or the bar → `usePoemAlignment()` shows it at once → `set_chapter_poem_alignment()` (the owner's own live chapter only) → `chapters.poem_alignment` → `get_chapter()` answers `poem_alignment` → `api/chapter.ts` (`isCentredPoem`) → `ChapterText` adds `tmc-poem--centre` and `poemStanzas` drops the indents.
- Later (board note): line numbers for readers and in the editor, and stanza numbers.
- Tests: `supabase/tests/database/430-poem-alignment.test.sql`, `src/features/writing/lib/poemCommands.test.ts`, `src/features/reading/components/ChapterText.test.tsx`, `e2e/poem-layout.spec.ts`.

## Plays and poems in the Word and PDF files (LAYOUTS-5)

- What it does: Download my data, Download my stories and staff copies lay a play or a poem out as the reader draws it. A play: acts as centred Heading 2 in capitals, scenes as centred Heading 3, each speech the name in bold capitals in a 1.5 inch column then the line (wrapped lines hang under the line), directions in italics indented to the lines (the one that opens a scene centred), and the cast under "Characters" before the first play chapter. A poem: every line its own paragraph with a half inch a step and a hanging wrap, a stanza kept on one page where it fits with a line's gap after it, a centred poem centred without indents, poem titles as Heading 3. The PDF does the same, except that a long line wraps to its own indent (pdfmake can't hang it).
- Where it lives: `src/lib/chapter-layout-blocks.ts` (`poemLinesOf()`, `playBlockOf()`: the pieces read from the Markdown, the same forms the reader's `playScript.ts` and `poemStanzas.ts` read), `src/lib/word/layoutsToWord.ts` and `src/lib/pdf/layoutsToPdf.ts` (`layoutBlockToWord()`, `layoutBlockToPdf()`, `castToWord()`, `castToPdf()`), the inline runs both use in `src/lib/word/inlineToWord.ts` and `src/lib/pdf/inlineToPdf.ts`, and `WordChapter.layout` and `WordStory.playCast` in `src/lib/word/wordTypes.ts`, filled by `src/features/data-export/lib/storiesForWord.ts` from `chapters.layout`, `chapters.poem_alignment` and `stories.play_cast`.
- How a chapter travels: the data file's chapter row → `chapterForWord()` reads its layout → `storyToWord()` / `storyToPdf()` → `chapterTextToWord()` / `chapterTextToPdf()` try `layoutBlockToWord()` / `layoutBlockToPdf()` on each piece and fall back to the prose rules for pictures, cards, lists and quotes.
- Not yet: the EPUB keeps a play's bold names and italic directions and a poem's line breaks, but not the columns, indents or centring.
- Tests: `src/lib/chapter-layout-blocks.test.ts`, `src/lib/word/layoutsToWord.test.ts`, `src/lib/pdf/layoutsToPdf.test.ts`, `src/features/data-export/lib/storiesForWord.test.ts`.

## Due dates for class assignments (MUST-1d; a date and a time since CALM-7d)

- Where it lives: `src/features/spaces/components/ClassDueDateField.tsx` (inside `ClassRepliesPanel`), `ClassThreadRow.tsx` (the due moment on a homework's row of the class page, BOOKS-8), `api/classAssignments.ts`, `saveThreadDueDate()` in `api/classThreadReplies.ts`, `lib/assignmentDue.ts` (`dueMomentText()`, `dueFieldsOf()`, `dueAtOf()`), the forums' `ThreadHeader` ("Due …" pill) and the notifications' `lib/assignmentDueText.ts`; `supabase/migrations/…_must1d_assignment_due_dates.sql` and `…_calm7d2_assignment_due_time.sql`.
- How a due date travels: the teacher picks a date and a time on their own clock in `DateTimeField` → `dueAtOf()` turns them into a moment → Save date → `set_forum_thread_due_date()` checks `space_may_act(…, 'members')`, the class lock and that the moment hasn't passed → `forum_threads.due_at` → `forum_thread_header_json()` answers `due_at` for the thread page (each member reads it on their own clock through `dueMomentText()`), and `class_space_assignments()` lists it on the class space page with `has_replied` for the reader.
- The reminder: pg_cron job `send-assignment-reminders` runs `send_assignment_reminders()` at five past every hour; outside each student's quiet hours (their own clock, S1-E7-04) it writes one `assignment_reminders` row and one `assignment_due` notification per student who hasn't replied to an assignment due in the next 24 hours, and forgets rows 30 days after their due moment.
- Late marks: `class_thread_replies()` answers `due_at` and each reply's `is_late` (first live post after the due moment); only the teacher's panel reads it.
- Tests: `supabase/tests/database/349-assignment-due-dates.test.sql`, `285-class-thread-replies.test.sql`, `src/features/spaces/lib/assignmentDue.test.ts`, `src/features/spaces/api/classThreadReplies.test.ts`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/assignment-due-dates.spec.ts`.

## The rules walkthrough before an under-18's first post (MUST-1c)

- Where it lives: `src/features/safety/hooks/useRulesWalkthrough.ts` (`useRulesWalkthrough` for the comment box through `useCommentComposer`, `useRulesBeforeSubmit` for the forum reply and new thread forms), `components/RulesWalkthrough.tsx`, `api/rulesWalkthrough.ts`, and `supabase/migrations/…_must1c_rules_walkthrough.sql`.
- How a first post travels: Post → `shouldHold()` → `needs_rules_walkthrough()` said yes (under 18, able to post, `profiles.rules_walkthrough_seen_at` empty) and the cards loaded → the cards open under the box and the send waits → Skip or Done → `finish_rules_walkthrough()` records it and the focus goes back to the box → the next Post goes on to the kind-words nudge and the personal details note as usual.
- The cards: help pages whose keys start `rules-walkthrough-`, read with `useWebsiteContent('help_page', …, { enabled })` only for someone who needs them, so staff edit them in Website › Help.
- Tests: `src/features/safety/components/RulesWalkthrough.test.tsx`, `supabase/tests/database/348-rules-walkthrough.test.sql`, `e2e/rules-walkthrough.spec.ts`.

## A heads-up before sharing personal details (MUST-1b)

- Where it lives: `src/features/privacy/lib/personalDetails.ts` (the patterns, pure and unit-tested), `hooks/usePersonalDetailsCheck.ts` (`usePersonalDetailsCheck` for the comment box, `usePersonalDetailsGate` for the forum reply and new thread forms, the message box and the bio), `components/PersonalDetailsNote.tsx` and the switch `components/PersonalDetailsSwitch.tsx` in Settings › Privacy; `supabase/migrations/…_must1b_personal_details_check.sql`.
- How a send travels: Post → the box asks the gate → `findPersonalDetails()` in the browser → if something looks like contact details, the note asks "Post anyway?" and the send waits → "Post anyway" sends the words as typed, "Change it" goes back to the box. Nothing about the check leaves the browser.
- The setting: `profiles.checks_personal_details` (null until an adult chooses); `checks_personal_details_of()` makes it always on under 18; `my_privacy_settings()` answers it and `set_checks_personal_details()` saves it.
- Tests: `src/features/privacy/lib/personalDetails.test.ts`, `supabase/tests/database/347-personal-details-check.test.sql`, `e2e/personal-details-heads-up.spec.ts`.

## Who can comment on a story (MUST-1a)

- Where it lives: `CommentAudienceField` in `src/features/writing/components/StoryStatusSection.tsx` (story settings), `CommentEntry` in `src/features/comments/components/CommentsSection.tsx` and `ThreadFoot` in `ParagraphThread.tsx`, and `supabase/migrations/…_must1a_comment_audience.sql`.
- The data: `stories.comments_enabled` (Nobody when off) and `stories.comment_audience` (`everyone` or `followers`). `update_my_story()` saves both; `create_story()` starts a writer aged 13 to 17 at `followers`.
- The check: `comment_audience_allows(story, caller)` is true on Everyone, for the writer, and for a follower (`follows_users`). `require_comment_allowed()` refuses anyone else (42501, hint `followers_only`, shown by `commentErrorFrom()`), and `chapter_comments()` and `paragraph_comments()` answer `audience_allows_me` so the page shows the line instead of the box.
- Tests: `supabase/tests/database/346-comment-audience.test.sql`, `src/features/comments/api/comments.test.ts`, `e2e/comment-audience.spec.ts`, `e2e/story-settings.spec.ts`.

## Pausing new comments for a while (CALM-8)

- Where it lives: `CommentPauseField` in `src/features/writing/components/` (the "Pause new comments" switch, `StorySwitch`, and "For how long", `SegmentedControl`), drawn by `StoryStatusSection` straight under Who can comment and left out when it is Nobody, with its rules in `src/features/writing/lib/commentPause.ts`; `CommentsPausedLine` in `src/features/comments/components/` (drawn by `CommentEntry` in `CommentsSection.tsx` and `ThreadFoot` in `ParagraphThread.tsx`) with `hooks/useResumeComments.ts` for "Resume now"; `runningPauseEnd()` in `src/lib/comment-pause.ts`; `supabase/migrations/…_calm8_comments_resumed_kind.sql` and `…_calm8_pause_comments.sql`.
- The data: `stories.comments_paused_until`, null when no pause runs. `update_my_story()` takes `comments_pause` (`24h`, `3d`, `7d` or `off`; left out, the pause stays as it is) and works out the end on the database's clock (`comment_pause_end()`, `comment_pause_after_changes()`); setting Who can comment to Nobody ends it. The edition triggers (`stories_edition_rules`, `stories_editions_follow_first`) carry it like `comments_enabled` and `comment_audience`, so one pause covers every language of a story. Download my data copies whole story rows (`export_tables_of()`), so it carries the column; the Word story export holds only the chapters' words.
- The check: while the end is ahead, `require_comment_allowed()` refuses every new comment and reply, the writer's own included (55000, hint `paused_until:<end>`, shown by `commentErrorFrom()`). `chapter_comments()`, `paragraph_comments()` and `paragraph_comment_counts()` add `comments_paused_until` and `can_resume_comments` (true for the writer) through `comment_pause_json()`, so the page shows the paused line instead of the box, hides Reply, and gives a paragraph without comments no marker button. Likes, reactions, reports and moderation carry on.
- How "Resume now" travels: the text button → `useResumeComments()` → `end_my_comment_pause(story_slug)` (the caller's own story only, in every language) → `onResumed` tells `CommentEntry` (or `ThreadFoot`) → every comment list of the story is read again (`storyCommentsQueryKey()`) → the comment box comes back where the line was and takes the focus (`focusOnMount` on `CommentComposer`), so a keyboard or screen reader user isn't left on a button that has gone.
- The story page: `get_story_page()` answers `comments_paused_until` while a pause runs, and `StorySideColumn` writes the Comments row as "Paused until Saturday 21 November, 18:40" instead of "On".
- The end is written in the viewer's own local time (CALM-8b): `src/lib/local-time.ts` formats it with the browser's time zone, so a reader in New York and one in Bucharest each see their own clock. Tests pin a zone with `src/test/viewerTimeZone.ts`.
- Every other time of day follows the same rule (Robert, 20 Nov 2026, 18:19 UTC): `formatLocalDateTime()`, `localTimeToInstant()`, `defaultScheduleFields()` and `localFieldsFor()` in `src/lib/local-time.ts` show and read times on the viewer's clock (scheduled chapters, the compliance log, staff screens). Dates shown without a time follow too (18:36 UTC): `formatLocalDate()` and `formatLocalShortDate()` show a stored moment as the day it was on the viewer's clock, and `formatCalendarDate()` and `formatCalendarShortDate()` show a stored calendar day (an SQL `date`) exactly as stored, with no zone shift. `src/lib/romania-time.ts` keeps only Romania's calendar for the day rules ("today" for show-from dates, deadlines and lock days) and the shared format helpers.
- How a pause ends by itself: the pg_cron job `end-comment-pauses` runs `end_comment_pauses()` every 5 minutes. It clears each ended pause and leaves the writer one `comments_resumed` notification (`src/features/notifications/lib/commentsResumedText.ts`), in the app only: `email_delivery_for()` answers no delivery for this kind, and there is no push. Until the job runs, every screen compares the end with the time now.
- Tests: `supabase/tests/database/387-pause-comments.test.sql`; `src/features/writing/components/CommentPauseField.test.tsx`, `src/features/writing/components/StoryStatusSection.test.tsx`, `src/features/writing/lib/commentPause.test.ts`, `src/lib/comment-pause.test.ts`, `src/features/comments/components/CommentsPausedLine.test.tsx`, `src/features/comments/components/CommentItem.test.tsx`, `src/features/comments/components/CommentsSection.test.tsx`, `src/features/comments/hooks/useResumeComments.test.tsx`, `src/features/comments/api/commentPause.test.ts`, `src/features/reading/components/ParagraphCommentMarker.test.tsx`, `src/features/reading/components/StorySideColumn.test.tsx`, `e2e/comment-pause.spec.ts`.

## Votes on forum posts (GAPS-16c)

- Where it lives: `src/features/forums/components/PostVotes.tsx` (at the start of `PostActions`), the "How votes work" box in `ThreadSidePanel`, `hooks/usePostVote.ts`, `api/forumVotes.ts`, and `supabase/migrations/…_gaps16c_forum_post_votes.sql`.
- The table: `forum_post_votes` (member, post, up or down, and whether a downvote counts; one row per member per post). The voter reads their own row, moderation staff read every row, nobody writes to it directly.
- How a vote travels: the Upvote chip or "Downvote privately" → `usePostVote()` → `vote_forum_post(post_id, 'up' | 'down' | null)` → `forum_post_vote_target()` checks the post is live in a thread the member may open and isn't theirs → the account gate and an open thread for a new vote → one row upserted → a downvote may call `open_forum_post_downvote_case()`, which opens a lowest-tier `downvotes` case at the same threshold comments use.
- What the page gets: `forum_post_json()` answers `votes` = `{up, mine, can_vote}` from `forum_post_votes_json()`. There is never a downvote count (Q22).
- Tests: `supabase/tests/database/344-forum-post-votes.test.sql`, `e2e/forum-post-votes.spec.ts`.

## Formatting buttons on forum posts (GAPS-16b)

- Where it lives: `src/features/forums/components/PostFormatToolbar.tsx` (drawn by `PostEditor`, so the reply box, the new-thread box and the edit box all have it), `hooks/usePostFormatting.ts` and `lib/postFormatting.ts`; the link, quote and list icons are in `src/components/icons/ActionIcon.tsx`.
- How a press travels: a button (or Ctrl+B, Ctrl+I in the box) → `usePostFormatting().format()` reads the box's text and selection → `applyPostFormat()` works out the new text and what to select (pure, unit-tested) → the form gets the new text through `onChange` → after the box redraws, a layout effect focuses it and selects the words, so typing goes on.
- Nothing new reaches the server: the buttons only type the Markdown a writer could type (`**`, `*`, `[words](https://)`, `> `, `- `), which `check_forum_post_text()` and `ForumPostText` already handle.
- Tests: `src/features/forums/lib/postFormatting.test.ts`, `e2e/forum-formatting.spec.ts`.

## Following a forum thread (GAPS-16a)

- Where it lives: `src/features/forums/components/ThreadFollowButton.tsx` (in `ThreadSidePanel`), `hooks/useThreadFollow.ts`, `api/forumFollows.ts`, `src/features/notifications/lib/forumReplyText.ts`, and `supabase/migrations/…_gaps16a_forum_reply_kind.sql` and `…_gaps16a_thread_follows.sql`.
- The table: `forum_thread_follows` (member and thread, one row each; the member reads only their own rows, nobody writes to it directly). `notifications.forum_thread_id` says which thread a `forum_reply` row is about.
- How a follow travels: "Follow thread" → `useThreadFollow()` → `follow_forum_thread(thread_number, wanted)`, which checks the member may open the thread (`forum_thread_is_shown()`) before following; unfollowing always works → `forum_thread_header_json()` answers `is_following` and the button turns to "Following".
- How a reply reaches followers: the trigger `forum_posts_follow_on_insert` runs `forum_thread_follow_on_post()` after every new post. Post #1 follows the thread for its starter. A reply calls `notify()` for every other follower with the group key `forum_reply:<thread>` and a 24-hour window, so a day's replies share one row that names the newest people. `notify()` skips blocks either way.
- Who sees the row: `notification_is_shown()` drops it once the reader can no longer open the thread (deleted, hidden or removed by moderators, a space they left, a starter they block), and `notification_json()` answers `forum_thread` (number, forum and title) only while they can. `forumReplyText()` writes "ana and 3 others replied in …" with "Open the thread".
- Tests: `supabase/tests/database/343-thread-follows.test.sql`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/forum-thread-follows.spec.ts`.

## A space hides and moves replies, and Share on a space (GAPS-10)

- Where it lives: `src/features/forums/api/spacePostModeration.ts`, `hooks/useSpacePostModeration.ts`, `components/PostSpaceModeration.tsx` (the "Moderate" tools under a reply, drawn by `ForumPostCard`); `src/features/spaces/components/SpaceShareButton.tsx`, `SpaceShareDialog.tsx` and `lib/spaceShareLink.ts`; and `supabase/migrations/…_gaps10_space_post_moderation.sql`.
- The columns: `moderated_items.space_id` (set when a space's moderators, not our team, hid the item) and `forum_posts.moved_from_thread_id` (the thread a moved reply first came from). No new table or policy.
- How a hide travels: "Moderate" → a reason → "Hide post" → `useModerateSpacePost()` → `space_hide_forum_post()` → `space_post_for_moderation()` checks the caller (the space's owner, a moderator with the threads power, or our team; never a suspended account; a moderator never on the owner's posts; never a thread's first post) → a `moderated_items` row with `space_id` → every forum read already respects it (`forum_post_state_for_caller()`), except that the reply's writer and the space's moderators still get it as `hidden` with `hidden_by: 'space'` → the space's log (`post_hidden`). "Show again" is `space_show_forum_post()`.
- Our team wins: `moderate_item()` ends a space's hide before it writes the team's decision, and the space can't show again or move a reply the team hid or removed (hint `post:by_team`), nor touch replies in a thread the team hid.
- How a move travels: the moderator types another thread's number or pastes its address (`threadNumberFrom()`) → `space_move_forum_post()` → the reply takes the next number in the other thread of the same space (numbers are never reused), is marked `was_moved`, and stops being the old thread's answer → the moderator lands on it there. A quote of a moved reply links to where it is now (`forum_quote_json()` answers `thread_number` and `forum_slug`).
- Share: "Share" in `SpaceHeaderCard` opens `SpaceShareDialog` (the sharing feature's `SharingModal` and `ShareLinkRow`): the space page's own address with nothing added, "Copy link", a QR code drawn in the browser (`lib/qrModules.ts`) and the device's share menu where there is one. The dialog is drawn through a portal at the end of `<body>`, because the banner it is pressed from recolours every text token. A class space has no Share.
- Tests: `supabase/tests/database/331-space-post-moderation.test.sql`, `src/features/forums/api/spacePostModeration.test.ts`, `src/features/spaces/lib/spaceShareLink.test.ts`, `e2e/space-post-moderation.spec.ts`.

## Forum search (S1-E8-10; FORUMS-1f)

- Where it lives: `src/features/forums/api/forumSearch.ts`, `hooks/useForumSearch.ts`, `lib/forumSearchAddress.ts`, `components/ForumSearchForm.tsx` (on the forum index and the results page), `ForumSearchPage.tsx` and `ForumSearchResultRow.tsx`, and `supabase/migrations/…_forums1_f_forum_search.sql`. Architecture 1.7.3 calls it `search_posts()`; it is `search_forum_posts()`.
- How a search travels: the field → `/forums/search?q=…&forum=…&author=…` (the router's static path wins over `/forums/:forumSlug`, and the `forums_slug_not_reserved` constraint keeps any forum from taking "search" or "new") → `useForumSearch()` → `search_forum_posts()` → each live post the reader may read (`forum_post_state_for_caller()`, `forum_thread_is_shown()`: deleted, hidden, removed and blocked people drop out) matched on `forum_post_search_text()` with the story search's `search_fold()`, `search_query()` and `search_like_pattern()` → thread titles first, then by closeness, 20 at a time.
- The forum filter takes a category, forum or subforum and searches everything inside it (`forum_and_children()`); the author filter takes a username with or without "@". Spaces come with S1-E8-06.
- Tests: `supabase/tests/database/226-forum-search.test.sql`, `src/features/forums/api/forumSearch.test.ts`, `lib/forumSearchAddress.test.ts`, `e2e/forum-search.spec.ts`.

## Sharing a passage or a picture (S1-E4-11; WRITE-5e)

- Blocks: a chapter's stored Markdown is cut into blocks at blank lines, counted from 1, by `src/lib/chapter-blocks.ts` and by the SQL `chapter_blocks()` the same way. `ChapterText` runs `reading/lib/numberBlocks.ts` as a rehype step, which marks each top-level part with `data-block` and `data-block-end` and highlights a shared passage.
- How a passage link travels: a selection in the chapter text → `QuoteShareBar` (as for quote cards) → `PassageLinkButton` reads the blocks from the selection's parts (`selectedBlocks()` in `lib/quoteSelection.ts`) → copies `/s/<story>/<chapter>/p<first>-<last>` (`passageShareLink()`, at most five blocks, no sharer ID) → counts a share.
- How a picture card travels: `ChapterText` draws the reader's `pictureShare` component (the lazily loaded `PictureShareButton`) under each visible picture → it asks `share_options()` (the writer's `picture_sharing_enabled` and the rating) → `PictureCardDialog` fetches the picture as a file (`usePictureBitmap`), draws the card (`lib/pictureCard.ts`, the quote card's footer) and copies or saves it.
- Opening a spot link: the router's `/s/:storySlug/:chapterCode/:spot` → `ChapterReaderPage` reads the spot with `parseSpot()` → `ChapterText` highlights it → `SharedPassageNotice` scrolls to it and moves focus there.
- The preview: `server/link-preview.ts` reads the spot from the address and asks `get_shared_passage()` (`server/shared-passage.ts`) for the passage, which takes the blurb's place in `og:description`. The database refuses 16+ and 18+, a wrong range, text while the passage switch is off and a picture unless its switch is on and its check passed.
- The writer's switches: "Quote cards and passage links" (`quote_cards_enabled`) and "Sharing pictures" (`picture_sharing_enabled`) in `StoryStatusSection` → `update_my_story()`.
- Tests: `supabase/tests/database/188-share-passages-and-pictures.test.sql`, `src/lib/chapter-blocks.test.ts`, `server/shared-passage.test.ts`, `e2e/share-passages.spec.ts`.

## Cookieless analytics and the event catalogue (S1-E15-01, S1-E15-03; READ-4f)

A screen that wants to count something calls `trackEvent('<object_action>', {…})` from `src/lib/analytics/track.ts`:

```
screen or hook → trackEvent(name, properties)   only names and properties in src/lib/analytics/catalogue.ts
   → off (no VITE_ANALYTICS_* variables), or the browser says Do Not Track: nothing leaves
   → otherwise one fetch without cookies to Plausible or Umami (Q49 OPEN), reported against the site root
```

No script, no cookie, no page views, no personal data (ADR 0007). `docs/analytics-events.md` lists every event with where it fires; `catalogue.test.ts` fails the build when the document and the code disagree. To add an event: a line in `catalogue.ts`, a row in the document, then the call.

Tests: `src/lib/analytics/track.test.ts`, `src/lib/analytics/catalogue.test.ts`.

## Epic S1-E11 at a glance (checked by S1-E11-QA)

What the Admin epic has in place so far. The epic report, `docs/epic-reports/S1-E11.md`, lists what works, the open Must stories, the known gaps and the stubs still on.

| Kind | Where | Story |
| --- | --- | --- |
| Screens | `/staff` (the shell and home), `/staff/audit-log`, `/staff/invites`, `/staff/roles` (`src/features/staff/`), `/staff/settings` (`src/features/settings/`), `/staff/website` and its tabs (`src/features/website/`, `src/features/interface-text/`, `src/features/branding/`) | 11-01, 11-17, 2-07a, 11-03, 11-05, 11-06, 11-10, 11-12, 11-18, 11-19, 11-11 |
| Hooks | `useMyStaffAccess`, `useAuditLog`, `useInviteLinks`, `useStaffRoles` | each story |
| Tables | `audit_log` (append-only), `invites`, `staff_roles`, `staff_permissions`, `staff_role_areas`, the settings `staff_session_hours` and `staff_fresh_sign_in_minutes` | 1-02, 2-01, 2-07a, 11-01, 11-17 |
| Functions | `is_staff_session()` (12 hours), `staff_signed_in_recently()`, `my_staff_areas()`, `log_sensitive_read()`, `admin_search_audit_log()`, `admin_export_audit_log()`, `admin_create_invite()`, `admin_revoke_invite()`, `admin_list_invites()`, `use_platform_invite()` | each story |
| Tests | `supabase/tests/database/040`, `041`, `095` and `260` (the epic, rounds one and two), `e2e/epic-s1-e11.spec.ts`, `e2e/epic-s1-e11-round-2.spec.ts` and each story's spec | each story, S1-E11-QA |

**One main journey through the whole epic:** the admin opens `/staff/invites` → `admin_create_invite()` returns the code once and logs `invite.created` → an adult opens `/join/<code>` → the sign-up trigger calls `use_platform_invite()`, which takes the last place and logs `invite.used_up` on behalf of the maker → the owner opens `/staff/audit-log` → `admin_search_audit_log()` finds both rows. `e2e/epic-s1-e11.spec.ts` walks it. Round two (ADMIN-2) walks a support ticket through the rest of the area: `admin_convert_ticket_to_report()` opens a case on a story → the moderator finds it in `/staff/moderation`, then the story in `/staff/stories` (`admin_search_stories()`) and restricts it (`admin_set_story_visibility()`, a statement of reasons to the writer) → `admin_open_ticket_data_request()` starts a data request on the same ticket. `e2e/epic-s1-e11-round-2.spec.ts` and `260` walk it.

## No doodles (NO-DOODLES)

The app draws no doodles, stickers or hand-drawn icons anywhere (Robert, 7 Nov 2026 for the member screens, bundle G4; 9 Nov 2026 for everything left, bundle NO-DOODLES). Icons are line SVGs in `src/components/icons/`: `ActionIcon` for buttons and notes, `NavIcon` for the header and tab bar. The old doodle files, the /design doodle gallery, the doodle colour tokens and the seasonal doodle schedule (S1-E11-11) were deleted; the old boards in `design/` keep their doodles as a record only.

- **Guards:** `src/test/noDoodles.test.ts` fails on a doodle marker, token or import in `src/` and on the word in any locale file; `e2e/support/noDoodles.ts` (`expectNoDoodles`) fails a screen spec when the browser draws one; `supabase/tests/database/316-no-doodles.test.sql` checks the doodle column, table and cover name stay gone.
- **Covers:** the patterned cover once called "Doodles" is "Sparkles" (`sparkles` in `coverDesigns.ts` and `stories.cover_design`; ro "Sclipiri"). The drawing is the same.

## Comments on a paragraph (S1-E6-06; WRITE-5f)

- Start at `src/features/reading/components/ChapterReading.tsx` and `hooks/useReaderTools.ts`: `useParagraphCommentCounts` asks `paragraph_comment_counts()` for the count beside each paragraph and puts it in `ParagraphCommentsContext`.
- `ChapterText` draws each top-level paragraph in a `.tmc-paragraph-row` with the addon the reader passes in, `ParagraphCommentMarker`. Its block number is the same one the share links use (`src/lib/chapter-blocks.ts` and `chapter_blocks()` in SQL).
- Pressing a marker fetches `src/features/comments/components/ParagraphThread.tsx` (through `LazyParagraphThread`), which reads `paragraph_comments()` and posts with `post_paragraph_comment()`. Replies, reactions, downvotes and the Report button are the ordinary comment pieces. Where it opens (CALM-5, NEWLOOK-5b): from 1024 px in the panel column "Reading tools" (`ReaderSideColumn`), at the top of the column, which sticks under the chapter bar (board B03; it replaces CALM-9's box level with its paragraph), through a portal when `hooks/useIsWideReader.ts` says the window is wide, taking focus when the reader opened it (not when a `#paragraph-4` link did); below 1024 px in the bottom sheet, `ReaderSheet`, a modal `<dialog>`. Its head is the paragraph's opening words and Close, with no title or count. The marker sits in the right margin from 1024 px (Robert, 24 Nov 2026; CALM-5 had the left), next to where its comments open, and at the paragraph's top right corner below that, and the open paragraph is tinted (`.tmc-paragraph-row--open`).
- How a comment stays on its paragraph: it stores the paragraph's number and a fingerprint of its words (`paragraph_key_of()`). `paragraph_now()` finds the paragraph with the same fingerprint nearest that number in the chapter as published now; none means "an earlier version" (`EarlierVersionComments`).
- The thread is drawn outside the protected text (in the panel column or the sheet); `data-paragraph-thread` still tells the copy protection and the "Share quote" bar to leave it alone.

## Comments on chosen words (READER-SELECT; boards B12 to B14)

- A reader can comment on any words they select, in poems and prose (Robert, 24 Nov 2026). In the database it is a paragraph comment that also keeps the words: `comments.quote_text`, `quote_start_offset`, and where the words end (`quote_end_block`, `quote_end_key`, `quote_end_offset`). It belongs to the paragraph where the selection starts, so that paragraph's count includes it; a selection may cross paragraphs and holds at most 1,000 characters.
- Posting: `post_passage_comment()` runs the same checks as `post_paragraph_comment()` and then checks the words are in those paragraphs, comparing words only (`quote_words()`: Markdown marks, punctuation and line breaks don't count). Refusals: hint `quote_too_long` or `quote_not_found` (23514).
- Reading: `comment_json()` adds `quote` to every comment (null on a whole-paragraph one), and `paragraph_comment_counts()` adds `parts`, one per set of words still in the chapter with its count, for the underlines. `quote_still_there()` drops a part once the writer changes its words; its comments stay in the paragraph's list (or the earlier-version list) with their words shown. A reply takes its comment's words through `take_parent_paragraph()`.
- Comments made before this have no words, so they stay comments on the whole paragraph. Tests: `supabase/tests/database/405-comment-on-chosen-words.test.sql`.
- On the page (READER-SELECT-2; boards B12, B13 and B14, option A): `ChapterReading` mounts `CommentSelectionWatcher` (src/features/reading/components/), which fetches `SelectionComment` on the first selection in the chapter text and `PartHighlights` once the chapter has parts. `SelectionComment` reads the selection with `chosenWordsOf()` (`lib/textParts.ts`) and shows the Comment pill 8 px above the words 150 ms after the mouse lets go, or the bar at the foot on a touch screen; over 1,000 characters it turns grey and reads "Select less to comment". Pressing it calls `openPanel(block, quote)`, so the stanza's panel opens at the words with "Commenting on …" and "Whole stanza instead".
- `PartHighlights` underlines each part with the CSS Custom Highlight API (`::highlight(tmc-part)` in src/styles/index.css), so the writer's words are never wrapped in new elements; a click on underlined words opens the panel at that part's group, and pointing tints the group and the words both ways (`hoverKey`). `PartButtons` gives each part a button for keyboards and screen readers ("4 comments on: …"). In the panel, `ParagraphThreadGroups` shows the whole-stanza comments first, then one group per part (`groupStanzaComments()` in src/features/comments/lib/commentParts.ts); Choose lines (`LinePicker`) ticks whole lines or sentences without a mouse. Tests: `e2e/reader-select.spec.ts`, `commentParts.test.ts`, `textParts.test.ts`.

## Story Atlas: a story's plan (S1-E17-01 to S1-E17-06; ATLAS-a)

- One story, two sides: New story (`create_story()`) also makes the story's plan, through the trigger `stories_make_plan`. "Plan" on each card in Your writing and "Plan this story" in the chapter editor lead to `/plan/s/:storySlug`; `/plan` (`AtlasHomePage`) puts the writer's plans as `PlanCard`s on three coloured `PlanShelf`s by the writer's own writing status (In progress, Finished, On hold; `src/features/atlas/lib/planGroups.ts`), the newest edit first in each (`useMyStoryPlans` reads `my_story_plans()`; the titles, genres and covers come from `useMyStories`; board E20, user stories bundle 6, story 6.1, NEWLOOK-8a; a card's meter and facts come from `src/features/atlas/lib/planRowFacts.ts`).
- Start at `src/features/atlas/components/StoryAtlasPage.tsx`: `useStoryPlan` reads `story_plan()` and hands out the savers. Every Atlas page is wrapped in `AtlasFrame` (redrawn in NEWLOOK-8a from board E21): the Isabelline ground with `AtlasTopBar` across the top (the breadcrumb Writing › Story Atlas › the story, the search box, then the quiet buttons Download, Story page and Write), then a left column (`StorySwitcher`, the side menu `AtlasSectionNav` from 1024 px or a sideways line below, and on every page but At a glance the yellow `AtlasWordsCard`), the white paper (`AtlasPaper`) with the page itself, and on At a glance a right column (`aside`, beside the paper from 1440 px, under it below). The side menu shows how many each section holds through `useAtlasSectionCounts` → `api/sectionCounts.ts` → `atlas_section_counts()` (`…_newlook_8a_atlas_section_counts.sql`, test `484`). The adds are on the pages that do them: New character heads Characters, Add a relationship heads Relationships, and `FirstStepsCard` on At a glance links both for the first 3 visits on a device (`lib/addHintVisits.ts`, user story 6.2). New story lives on the Story Atlas list, not in the bar.
- `AtlasPageHeading` gives every Atlas page its h1, the private note and an optional action at the right. `AtAGlance` (board E21, user story 6.2) puts on the paper the hero card (`StorySummary`: cover, the writer's handle, title, logline and a `MetaLine` of status, kind (`useStoryKindName`), rating and route, beside `WordsProgress` and `ChaptersAtAGlance`), then `StoryDetailsSection` (one two-column form: title, genre, rating as `PlanSegmentField`, writing status, word target, route, logline, series), `LinkedProjectSection`, `CharacterFieldsSection` and Delete; `GlanceAside` holds `FirstStepsCard`, `CastAtAGlance` (each character a link with `CharacterFace`: the picture once it passed the check, else a circle of initials, user story 6.3) and `RecentChaptersList`, each a boxed `AtlasFlatSection`. Every field is a `PlanTextField`, `PlanSelectField`, `PlanSegmentField` or `WordTargetField`, each saving by itself through `useAutosaveField` (a short pause, or on leaving the field) with a `SaveNote` under it. The plan's own fields go to `update_story_plan()`; the title, genre and audience go to `update_my_story()`, so Story settings shows the same values.
- Delete is the writer section's own `DeleteStoryControl`; purging the story deletes its plan too.
- The text is in `src/locales/*/atlas.json`, registered when Story Atlas first renders (`registerAtlasTranslations.ts`).

## Story Atlas: characters (S1-E17-08 to S1-E17-13; ATLAS-b)

- `AtlasSectionNav` (the side menu or sideways line in `AtlasFrame`) switches between At a glance and Characters (`/plan/s/:storySlug/characters/:characterId?`).
- Start at `src/features/atlas/components/CharactersPage.tsx`: `useStoryCast` reads `story_cast()` and hands out every changer. New character sits under the page heading (`AtlasPageHeading`'s `action`). `CastList` shows the filter (`SearchInput` with its label shown), the count and the characters under their role's small heading (a 40 px `CharacterFace`, the name as a link stretched over the row, the character's line), filtered through `lib/castGroups.ts`; with no character open it sits beside a dashed "Choose a character to open their sheet" box, and beside an open sheet it keeps a 220 px column from 1024 px (300 px from 1280 px), hidden below where a Characters link leads back (boards E22 and E23, NEWLOOK-8a); `CharacterSheet` (keyed by the character, so switching saves what was waiting) is one column: `CharacterSheetHeader` (the 104 px `CharacterFace` beside the name, a `MetaLine` of role, point of view and first appearance, and `CharacterPictureSection`), then four `SheetGroupSection`s (Basics with `CharacterIdentityFields`), the writer's own groups, `CustomValuesSection` ("Character fields"), the relationships, `CharacterWhereSection` ("Where they are": `CharacterAppearancesSection` and `CharacterMentionsList` as lines of links), What readers see and `DeleteCharacterSection`. Add a relationship (the section's button, or First steps' link through `?add=relationship`) opens `AddRelationshipDialog`, the shared `Sheet` centred from 600 px (story 6.5, board E24). Every group is a `SheetSection`: open, flat under a fine line with a small heading (board E23). Every field saves through `update_story_character()`.
- A writer's own details in their place (GAPS-1): `SheetGroupSection` shows the details placed under its group (`OwnDetailBoxes`) and `AddDetailForm`; `OwnDetailGroupSection` is one of the writer's own groups (`lib/ownDetailGroups.ts` works the groups out from the details) with Rename; `AddDetailGroupForm` starts a group. They call `hooks/useDetailChangers.ts` → `api/characterDetails.ts` → `add_character_detail()` and `rename_character_detail_group()`, which write `story_character_fields.sheet_group` and `own_group`; `story_cast()` returns both. `CharacterSheetHeader` counts the point-of-view chapters from `character_appearances()`. `useDetailFormSave` gives the three small forms one save at a time (a double click saves once) and their messages; one name sits once in a place and group names don't mind capitals (`add_character_detail()`, break test of 10 Nov 2026).
- Acts on the Storyline board (GAPS-2a): `AddActForm` (beside the board's hint, in `StorylinePage`) and `EditActForm` (under each act's name, in `BoardColumnSection`) call `useStoryline`'s `addAct`, `renameAct` and `deleteAct` → `api/storyline.ts` → `add_plan_act()`, `rename_plan_act()` and `delete_plan_act()` (`…_gaps2a_plan_acts.sql`), which write `story_plan_acts`. Deleting an act clears it from its chapters' plans through the foreign key; no chapter moves in the book. Tests: `323-plan-acts.test.sql` and `e2e/atlas-storyline.spec.ts`. Both run one change at a time (`useOneAtATime`), and `checkedAnswer()` throws an `AtlasChangeError` carrying the database's hint, so a form can say "another act has that name" or "100 acts at most" (`actFailureKey`; break test of 10 Nov 2026).
- A writer's own marketing details (GAPS-2b): `MarketingDetails` (in `MarketingFields`, under the launch notes) lists one `MarketingDetailItem` per detail and holds "Add detail"; they call `useStoryMarketing`'s `addDetail`, `saveDetail` and `deleteDetail` → `api/marketing.ts` → `add_marketing_detail()`, `update_marketing_detail()` and `delete_marketing_detail()` (`…_gaps2b_marketing_details.sql`), which write the list `story_marketing.own_details`; `story_marketing()` returns it and `story_search_texts()` searches it (a result's ref is `detail-<id>`, the box's place on the page). `BackCoverPreview` signs the cover with the name `MarketingPage` reads from `useMyNames`. Tests: `324-marketing-details.test.sql` and `e2e/atlas-ideas-marketing.spec.ts`. The forms run one change at a time (`useOneAtATime`); a name another detail has is refused by the database and a fixed note's name by `useFixedNoteNames`, both in plain words (`marketingDetailFailureKey`; break test of 10 Nov 2026).
- A picture: `uploadAtlasPicture()` in `src/features/pictures/api/pictureUploads.ts` prepares, uploads, registers and checks it; `set_character_picture()` puts it on the sheet. `CharacterFace` shows it once it passed (`lib/characterPicture.ts`), and the initials until then (story 6.3; the readers' character page too since story 6.18).
- On the at-a-glance page, `CastAtAGlance` lists the five characters edited last with "Open characters (N)", and `CharacterFieldsSection` adds, removes and brings back the writer's own fields.

## Story Atlas: connections (S1-E17-14 to S1-E17-16; ATLAS-c)

- Start at `src/features/atlas/components/ConnectionsPage.tsx` (`/plan/s/:storySlug/connections`, the Relationships page, the third item in `AtlasSectionNav`). It reads the same `story_cast()` as the Characters page, whose answer now carries `relationships`.
- One click: "Add relationship" in `AddRelationshipForm` → `useRelationshipChangers().relate` → `addRelationship()` in `api/characters.ts` → `add_character_relationship()` → a row in `story_character_relationships` (read back only by the writer, `story_character_relationships_select_own`) → the cast is refreshed and every view redraws.
- Change (S1-E17-41): `RelationshipList` opens `ChangeRelationshipDialog`, the same form filled in by `lib/relationshipDraft.ts` → `useRelationshipChangers().change` → `changeRelationship()` → `change_character_relationship()`, which changes the type, direction, labels and note and nothing else; its Undo is the same call with the old values.
- `RelationshipMap` (S1-E17-39) draws the cast as faces: `hooks/useCastLayout.ts` measures the box, `lib/castMap.ts` makes the faces and one line for each two people, and `lib/makeCastLayout.ts` asks a background worker (`castLayoutWorker.ts` → `lib/castLayout.ts`) for places where no lines cross; fixed seeds make the same cast the same map. At rest the lines are grey. Pointing at a name, picking it or picking a kind (`hooks/useCastFocus.ts`, `lib/castFocus.ts`) shows its lines in the colour the writer picked for the category and in the category's dash (`lib/relationshipCategories.ts`, swatches `--atlas-swatch-*` in `src/styles/tokens.css`, each 3:1 on the card by itself). Category colours (CALM-9, board E25): `CategoryColoursFold` under the chips saves a pick through `hooks/useRelationshipColour.ts` → `setRelationshipColour()` → `set_relationship_colour()` into `story_plans.relationship_colours`, which `story_cast()` returns; `LineSample` shows the line on the chips and the card, `CategoryDot` the colour on the list; a picked person's `CastCard` links to the sheet, and `RelationshipList` under "Relationships" is the same data for screen readers.
- `FamilyTreeView` builds the generations with `lib/familyTree.ts` for the character picked in "Whose tree" (any character; it opens on the protagonist) and names the characters left off; `FamilyTreeDrawing` lays them out with `lib/familyTreeLayout.ts` as a real tree (CALM-9, board E26: partners side by side, children hanging from the middle of their line, siblings under one dashed bracket), rings the chosen character and, on a narrow screen, scrolls to them with "Swipe sideways" shown once; `FamilyTreeGenerations` repeats the tree in words under it (user story 6.7).
- On each sheet, `CharacterRelationshipsSection` lists the character's relationships both ways and adds new ones.
- The form (G10b): `RelationshipKindPicker` (one Relationship drop-down of every kind, Custom last; story 6.5), `CousinPickers` for "Cousin of", `RelationshipOwnWords` for "Other" (the label and the optional reverse label), and `RelationshipClashPanel` (the yellow box under the one-line note, with Save anyway and Go back; board E24) when `lib/relationshipClash.ts` finds a clash among the relationships already loaded. On a sheet the first character is read-only (`FixedCharacter` in `RelationshipPickers`). `useRelationshipWords` writes the sentences: which cousin through `lib/cousinWords.ts`, and an "Other" one with a reverse label from the side of the sheet it is on.
- The map and tree (G10b2; redrawn by user story 6.6, board E25): `ConnectionsPage` switches between Map and Family tree (`?view=map|tree`; the old `?view=list` opens the map) and its heading's "Add a relationship", the page's one main button over both views, opens `AddRelationshipDialog` (board E24; NEWLOOK-8b, boards E25 and E26), at once with `?add=1` from At a glance's "First steps". `ConnectionsMapView` holds the map and the list under it, which always names every relationship. The map takes the full width of its box and grows downward: nothing scrolls sideways, and there is no drag or zoom. The places writers saved before 25 November 2026 (`map_x`, `map_y`) stay in the database and are not drawn; `FamilyTreeView` adds Whose tree, siblings, cousins and the key line (`lib/familyTree.ts`, `lib/familyTreeLayout.ts`).
- Family words and adding to the tree (GAPS-3): `story_characters.gender` (she, he, they or empty) is saved by `update_story_character()` from the Gender drop-down in `CharacterIdentityFields`; `lib/familyWords.ts` picks the sentence (mother, son, brother, or the neutral word) for `useRelationshipWords` and the Word file (`data-export/lib/planForWord.ts`). On the tree, "Add a relationship" opens the same `AddRelationshipDialog` as a sheet, with both characters to pick (user story 6.7, board E26; it replaced GAPS-3's own tree form), and `useRelationshipChangers().relate` saves it; `FamilyTreeLines` draws the tree's lines.
- Story world and Storyline (G10c1; the story world redrawn by user story 6.8, board E27): `BibleContents` draws each section as a label, a "+" and a quiet list, with Manage sections at the foot; `BibleEntryView` reads like a page, with no card: the title, Edit and the "…" `EntryMoreMenu` (Delete entry, asked once in a dialog), the tags as one meta line, the text in Literata and `CrossLinkLine` ("Links: …"). On a phone an open entry hides the list and shows Sections to go back. The timeline (story 6.10, board E29): `TimelineRow` is the one plain row between hairlines that both `TimelineChapterItem` and `TimelineEventItem` draw (a 96 px date column over "sort 2026.76", then "Event" or "Chapter" in words, the title and a meta line). An event's "…" More menu holds Edit (its fields in place, with Done) and Delete, which deletes at once and offers "Removed. Undo" in the shared note for 8 seconds; Undo adds it back through `addEvent`. Beside the list, `AddEventForm` (Title and Sort value required, said beside the field through `useMissingField`) and `UndatedChapters` ("Chapters 2, 3 and 13", with Show them). `RowMoreMenu` is the one "…" menu button that `BoardCardMenu`, `EntryMoreMenu` and the timeline's events share.
- The Narrator as a point of view (G10c2): `chapter_plans.pov_is_narrator` (migration `20270205100020`), saved through `update_chapter_plan()`. `lib/pointOfView.ts` turns the plan's one "Point of view" list into the two saved values and back; `lib/povLanes.ts` (`laneTellers`, `isToldBy`) gives POV lanes its columns, the Narrator last. Since NEWLOOK-8b (board E30) `PovLanesView` draws each voice's share as bars with the numbers beside them (`PovShareBars`, `tellerShares`), then one lane per voice across the chapters in book order with the acts over the top (`PovLanesTable`, `actRuns`), a filled square with the chapter number where the voice tells it and the words "tells it" for a screen reader, in a table that scrolls sideways in its own box; a line under it names the longest run in one voice (`longestVoiceRun`) and who tells only one chapter.

## Story Atlas: the bible (S1-E17-17 and S1-E17-18; ATLAS-d)

- On screen it is **Story world** (renamed by Robert on 2 Nov 2026, ADMIN-2a2); the code, tables and functions still say "bible". The old `/bible` addresses redirect through `OldBibleAddressRedirect`.
- Start at `src/features/atlas/components/BiblePage.tsx` (`/plan/s/:storySlug/world` and `…/world/:entryId`, the fourth item in `AtlasSectionNav`). `useStoryBible` reads `story_bible()`: the sections in order and every entry.
- Every new story plan gets the seven default sections from `make_bible_sections()` (called by `make_story_plan()`); a default section with an empty name shows its translated default name (`hooks/useBibleSectionName.ts`).
- One click: "New entry" under the heading (or "+" beside a section in `BibleContents`) → `useStoryBible().createEntry` → `create_bible_entry()` → a row in `story_bible_entries` → the page opens it with `?edit`, where `BibleEntryEditor`'s fields save by themselves through `update_bible_entry()`.
- Reading mode is `BibleEntryView` with `BibleMarkdown` (no raw HTML, safe links only, `rel="nofollow ugc noopener"`). `BibleSectionsManager` renames, moves (drag or Up and Down) and deletes sections; `delete_bible_section()` refuses one that still has entries.

## Story Atlas: chapter planning and the writing view (S1-E17-23 to S1-E17-26; ATLAS-e)

- The writing view is the chapter editor (`src/features/writing/components/ChapterEditorPage.tsx`) with four pieces from `src/features/atlas/components/`: `WritingChapterList` (left on a laptop, last on a phone), `ChapterPlanPanel` (under the aside), `ChapterWordsLine` (under the text) and `FocusModeToggle` (hides the list and the plan).
- Every chapter has a private `chapter_plans` row, made by the `chapters_make_chapter_plan` trigger. Readers never read it: it sits in its own table, read only by the writer (`chapter_plans_select_own`).
- One click: picking a point of view in `ChapterPlanBasics` → `useChapterPlan().saveFields` → `saveChapterPlanChange()` in `api/chapterPlans.ts` → `update_chapter_plan()` → the plan and the chapter list are read again, so a new word target shows in both.
- Scenes (`ChapterScenesSection`, `ChapterSceneRow`) go through `add_chapter_scene()`, `update_chapter_scene()`, `move_chapter_scene()` and `delete_chapter_scene()`. Characters present are `PresentCharacterChips` → `set_chapter_character_present()`.
- On each character sheet, `CharacterAppearancesSection` reads `character_appearances()`: the chapters the character is the point of view of or present in.

## Story Atlas: the storyline (S1-E17-19 to S1-E17-22; ATLAS-f)

- `/plan/s/:storySlug/storyline` is `StorylinePage`: a view switch (`SegmentedControl`: Board, Timeline, Point-of-view lanes, with the view's hint and action under it, G10c1; story 6.9, board E28) remembered on the device by `lib/storylineView.ts`, then `ChapterBoard`, `TimelineView` (with `TimelineSide`, Add an event and the undated chapters, in `AtlasFrame`'s right-hand column, board E29) or `PovLanesView`. One reading, `story_storyline()` through `useStoryline`, feeds all three.
- The board's columns and moves are plain functions in `lib/boardColumns.ts` (one column per act, then "No act"; `orderAfterMove()` works out the book's new order). One click: "Earlier" in a `BoardCard`'s "…" menu (`BoardCardMenu`, CALM-9 board E28) → `useBoardMoves().move` → `placeChapterOnBoard()` in `api/storyline.ts` → `place_chapter_on_board()`. When published chapters would change order the database answers `needs_confirmation` and nothing moves until the writer says "Move it" in `BoardMoveDialog`, as Manage chapters asks (S1-E3-04).
- Dragging a card (CALM-9, board E28) is dnd-kit, set up in `hooks/useBoardDrag.ts`: a mouse drag starts after 4 px, a touch after holding a quarter of a second. Each card and column is a drop zone ("card:<code>", "column:<act>"); `lib/boardDrag.ts` turns the zone under the pointer into a place and the number the card would get, which the dashed gap shows ("Becomes chapter 4") and a polite live region says. The lifted copy is `BoardCardFace` in a `DragOverlay`; the drop calls the same `move` as the menu. Since story 6.9 the columns are tinted boxes side by side in one named region that scrolls sideways when they don't fit (phones and tablets included), each card ends "Published" or "Draft", and an act's pen button opens `EditActForm`.
- Keyboard pick-up on the board (NEWLOOK-8b, board E28): each card's grip is `BoardCardGrip`, a button that `useCardPickUpKeys()` in `hooks/useBoardPickUp.ts` turns into a pick-up switch (Space or Enter picks up and puts down, the arrows call the same moves as the "…" menu, Escape puts down). `ChapterBoard` holds which card is up in `BoardPickUpContext`, keeps focus on the moved card's grip and says each step in `BoardLiveWords`.
- Chapter numbers in the plan count only chapters of the type "chapter" (`chapterNumbers()`, used by the board, the timeline, the lanes and the writing view's list through `useChapterLabels`).
- Timeline events live in `story_events` (`add_story_event()`, `update_story_event()`, `delete_story_event()`); `lib/timeline.ts` sorts them with dated chapters and lists the undated ones apart.

## Story Atlas: questions and ideas, and marketing (S1-E17-27 to S1-E17-29; ATLAS-g)

- `/plan/s/:storySlug/ideas` is `IdeasPage` (redrawn as board E31 in user stories bundle 6, story 6.12): "Jot it down" (`IdeaQuickAdd`: a kind and one line; Enter or Add sends it and the box clears; an empty line says "Write something first." through `useMissingField`) and "Notes", `IdeaItem` rows (kind, "about" the first [[link]], a More menu with Edit and Delete) filtered Open, Done or Both by `lib/ideaFilters.ts`, Both showing the open notes and then a Done list; `IdeasSide` (NEWLOOK-8b) adds the By kind counts and "Where notes show". One click: ticking Done → `useStoryIdeas().save(id, { is_done: true })` → `saveStoryIdeaChange()` in `api/ideas.ts` → `update_story_idea()`, which records the day it was done the first time and keeps it. Delete in the More menu → `remove()` → `delete_story_idea()`, which hands the removed row back; the shared note's Undo gives it to `putBack()` → `restore_story_idea()`, which inserts it again with the same id (the timeline's events do the same through `restore_story_event()`).
- `/plan/s/:storySlug/marketing` is `MarketingPage` (redrawn as board E32 in user stories bundle 6, story 6.13, and NEWLOOK-8b): `MarketingFields` (The pitch and Getting it out) on the paper, and `BackCoverPreview` (the plum card; "Download PNG" draws it with `lib/backCoverPng.ts`) and `StoryQrCard` (a white box with radio buttons) in AtlasFrame's side column. "Use on the story page" (`UseBlurbOnStoryPage`) → `copyBlurbToStoryPage()` in `api/marketing.ts` → `update_my_story()` with the blurb alone. `StoryQrCard` (G10c3): `lib/storyQr.ts` picks where the code points and writes the SVG, `lib/downloadQr.ts` saves it as SVG or PNG, all in the browser. The logline and publishing route are written on At a glance and the genre and audience in the story's settings, so the page only reads the title and logline (`useStoryPlan`) for the back cover; the blurb, comparable titles, hooks, query pitch and launch notes save through `useStoryMarketing` → `update_story_marketing()`, whose row is made on the first save.

## Story Atlas: search and [[Name]] cross-links (S1-E17-30, S1-E17-31 and S1-E17-12; ATLAS-h)

- The search box sits in `AtlasTopBar` on every Story Atlas page (`AtlasSearchBox`). One click: Enter → `/plan/s/:storySlug/search?q=…` (`AtlasSearchPage`) → `useStorySearch` → `searchStory()` in `api/search.ts` → `search_story()`, which reads every searchable item (relationships too since the 8b database part, opening the Relationships page) through `story_search_texts()` and answers each match with a snippet (cut by `search_snippet_source()` from the text after the item's title when the match is there too) and a chapter's number. `lib/searchGroups.ts` groups them by type, `HighlightedSnippet` marks the match (bold on the honey tint, matching as `atlas_fold()` does), and `lib/itemAddress.ts` says where each result opens. On the search page the top bar's box holds the query and is the only search field, and the right column `AtlasSearchParts` ("Search in") narrows the results by part through `resultsInParts()` (board E34, NEWLOOK-8b). Since board E34 (user stories bundle 6, story 6.15) the groups stand one under another with rows between hairlines, and one announced line under the bar says the count, "too short" or "nothing found".
- `[[Name]]` links: `lib/crossLinks.ts` finds and resolves them against `story_link_targets()` (through `useLinkTargets`, ignoring capitals). Reading views draw them with `CrossLink` (`CrossLinkText` for plain text, `BibleMarkdown` for entries); editing fields show `CrossLinkChips`. Components find the open story with `useOpenStorySlug`.
- "Mentioned in" on a character sheet is `CharacterMentionsList` → `character_mentions()`.

## Story Atlas for readers (S1-E17-32 to S1-E17-35; ATLAS-i)

- The writer's switches: `/plan/s/:storySlug/readers` (`ReaderViewPage`, the Readers tab) turns areas on with `PublicAreaSwitches`; each character, relationship, section, entry and event has `ItemVisibilityControls` ("Keep private" and, for characters, relationships, entries and events, "Readers see it from" a chapter; relationships since user stories bundle 6, story 6.14, through `story_character_relationships.show_from_chapter_id`), and a sheet has `SheetPartsControls`. One click: tick → `usePlanVisibility` → `api/readerView.ts` → `set_story_public_areas()` / `set_plan_item_privacy()` / `set_plan_item_show_from()` / `set_character_public_parts()` → the plan tables' new columns. The same page lists every character with what readers see of it (`ReaderCharactersList` → `ReaderCharacterRow`, whose line comes from `lib/readerSummary.ts`; G10c4). Redrawn as board E33 in story 6.14 and the new look (NEWLOOK-8b): `AtlasPageHeading` with "Preview as a reader" as the page's main link at its right, "Areas readers see" as switch rows and "Characters" with the first five and a small "Show N more", each an `AtlasSection` without the rule above; the right column `ReaderStoryPageSide` ("On the story page") lists a card per area that is on, counted from `useStoryCast` and `useAtlasSectionCounts`.
- What readers see: the story page shows `StoryWorldLinks` (reading feature) when an area is on; `/s/:storySlug/atlas/:areaPath(/:itemId)` (one character's or one world entry's page, GAPS-4) is `PublicPlanPage` → `usePublicPlan` → `api/publicPlan.ts` → `get_public_story_plan()`, which applies the story's own read rules (a readable chapter, the rating, blocks, moderation), leaves out private items and holds back anything whose chapter the reader hasn't reached (`reading_positions`). `PublicPlanView` draws the area with `PublicCast`, `PublicCharacter`, `PublicConnections` (the writer's map and tree, with `addressOf`), `PublicWorld` (the sections, each entry a link), `PublicWorldEntry` (one entry with "More from the world", chosen by `lib/worldEntries.ts`; GAPS-4) and `PublicTimeline`.
- "Preview as a reader": `/plan/s/:storySlug/preview(/…)` (`PlanPreviewPage`) → `preview_story_plan()`, the same answer with each chapter guard shown by `PlanGuardPill`. Readers' pages and the preview share `PublicPlanHero` (the breadcrumb, "The story's world" and the lead "<story> by <pen name>, shared by the writer"; `public_plan_json()` answers the cover and the writer's name since GAPS-4, and since board E35 (user stories bundle 6, story 6.16) the writer's username too, so "inkwolf" links to `/u/:handle`; null for a classic) and the right column `PublicPlanStoryCard` (NEWLOOK-8b: the cover, the title, "<pen name> · <rating> · <N> chapters" from `useStoryPage`, and the reader's place from `useStoryLibraryState` with Keep reading, else Start reading). Under the head, `PublicPlanNav` is a row of chip links and `PublicCast` the count line and two columns of cards: a 72 px face, the name, the role and one line (the summary, else the occupation). One world entry (`PublicWorldEntry`, board E36, story 6.17) reads like a page in the story's font at 18/30 (`BibleMarkdown isReaderPage`), its section in the line under the title (S1-E20-21), without the writer's tags, with "More from the world" under it as rows that are links, each with a chevron. One character (`PublicCharacter`, board E37, story 6.18) is the 104 px face with "Back to characters", the name and a meta line (role in bold, age, pronouns) beside it, then each opened part of the sheet (`PublicSheetSection`: Basics as label-and-value rows between hairlines, longer parts as paragraphs) and "Connections" (`PublicCharacterConnections`: one row a sentence linking to the other character, its category in bold at the row's end).
- `[[Name]]` links on reader pages resolve only to public items: `ReaderLinksContext` (`hooks/useCrossLinks.ts`) gives `CrossLink` the public targets from `lib/publicPlanAreas.ts`.
- Reporting: every public item is `atlas_item` in `reportable_type`, so `ReportButton` works on characters, relationships, custom sections, entries and events, and moderators hide or remove them one by one (`is_moderated_away('atlas_item', id)`).

## Spaces people create (S1-E8-06; FORUMS-2a)

- Where it lives: `src/features/spaces/` (`api/spaces.ts`, `hooks/useSpaces.ts`, `hooks/useSpaceNameCheck.ts`, `lib/spaceLook.ts`, `lib/spaceFailures.ts` and the pages in `components/`), and `supabase/migrations/…_forums2_a_spaces.sql`. Tables: `spaces` and `space_members`.
- The one idea to know: every space owns one hidden forum (`forums.space_id`, address `space-<space>`), so its threads and posts are ordinary forum threads and posts. Quoting, read marks, sticky and locked, search and reporting all work in a space with no new code. `forum_index()`, `admin_list_forums()` and the public forum policies leave space forums out; `ForumPage` moves `/forums/space-<name>` to `/spaces/<name>`.
- How a click travels: "Join space" (`SpaceJoinActions`) → `useMembership().join()` → `join_space()` → a `space_members` row, `active` for an open space and `pending` where the owner approves → the owner's `SpaceRequestsCard` → `decide_space_join_request()`.
- Who may read, join and post is decided in SQL, once: `space_may_read()`, `space_may_join()`, `space_may_post()` (from `age_band()`: under 16, or 16 and over). Posting is checked by the `refuse_space_writer` trigger on `forum_threads` and `forum_posts`, so no forum write function needed to change; its hints (`space:join`, `space:pending`, `space:age`) become plain words in `forumWriteErrorFrom()`.
- `space_json()` leaves the age group out for anyone outside it, so an adult never learns a space is for under-16s.
- The page (board F08, NEWLOOK-9b): "New thread" lives in the header row (`SpaceJoinActions`), so the space's `ThreadList` hides its own start link; "Joined" opens `SpaceLeaveDialog` (Stay, Leave) before `leave_space()`.
- Tests: `supabase/tests/database/227-spaces.test.sql`, `src/features/spaces/api/spaces.test.ts`, `e2e/spaces.spec.ts`.

## Space moderators (S1-E8-07; FORUMS-2b)

- Where it lives: `src/features/spaces/api/spaceModeration.ts`, `hooks/useSpaceModeration.ts`, `lib/spacePowers.ts`, `lib/spaceLogText.ts`, the Moderators card on the settings page (`SpaceModeratorsCard`, `SpaceModeratorRow`, `SpaceAddModerator`, `SpacePowerChoices`), `SpaceMembersPage` (`/spaces/<name>/members`) and `SpaceLogPage` (`/spaces/<name>/log`); `supabase/migrations/…_forums2_b_space_moderators.sql`. New table: `space_moderation_log`.
- Bundle BOOKS-7 (boards F10 to F12): every page that runs a space starts with `SpaceToolsLayout` (since NEWLOOK-9b the settings layout: a side column with the breadcrumb, title, meta line, `SpaceListPreview` and `SpaceSectionNav` (Threads, Settings, Members, Moderation log, each shown only to whoever may use it; bundle 8's class pages can reuse it). Making a moderator is now an invitation: `set_space_moderator()` invites, the member answers on the space's page (`SpaceModeratorInviteNote` → `answer_space_moderator_invite()`). The members page (`SpaceMembersList`, `SpaceMemberRow`, `hooks/useSpaceMemberChanges.ts`) adds Find a member, a ••• list (`SpaceMemberMore`) with Remove, Block and Make a moderator, and `SpaceBlockedList` with Unblock (`block_space_member()`, `unblock_space_member()`, `space_blocked_members()`, in `api/spaceBlocks.ts` and `hooks/useSpaceBlocks.ts`). The log is a table (`SpaceLogTable`, `SpaceLogLine`) with a Who drop-down (`SpaceLogWhoSelect`; `space_log(slug, skip, who)`).
- The one idea to know: a moderator is a `space_members` row with role `moderator` and a list of `powers` (`posts`, `members`, `settings`; `mail` later). One SQL function answers "may the caller do this here?": `space_may_act(space, power)`. It is true for the owner, a moderator holding the power and our moderation staff (`staff_may('moderation', 'act')`), so staff override any space (criterion 3).
- How a click travels: "Make moderator" → `useSetSpaceModerator()` → `set_space_moderator()` (owner or staff only) → the row's role and powers → `log_space_action()` writes `space_moderation_log` (and `audit_log` when staff acted).
- Pin and lock reuse the forums' `admin_*` functions: `forum_thread_for_moderation()` lets in someone with the posts power in the thread's space, and `log_thread_moderation()` writes the space's log instead of the audit log for a space thread.
- The log is read by the owner and staff only (`space_log()` and the table's policy); staff show as "the moderation team", never by name.
- Tests: `supabase/tests/database/228-space-moderators.test.sql`, `src/features/spaces/api/spaceModeration.test.ts`, `e2e/space-moderators.spec.ts`.

## Space banners, join notifications and search by space (S1-E8-06, S1-E8-10; FORUMS-2c)

- Where it lives: `src/features/spaces/api/spaceBanner.ts`, `hooks/useSpaceBanner.ts`, `SpaceBannerBand` (the header's band) and `SpaceBannerPictureCard` (settings); `uploadSpaceBanner()` in `src/features/pictures/api/pictureUploads.ts`; the two notification kinds in `src/features/notifications/lib/notificationText.ts`; `spaceFilterOptions()` in `src/features/forums/lib/forumSearchAddress.ts`; `supabase/migrations/…_forums2_c_space_banners_and_notifications.sql`.
- Banner pictures follow the Story Atlas pattern: a private `space-banners` bucket with one folder per space ID, `register_space_banner()` (pending its check), then `set_space_banner_picture()` (the settings power; logged in the space's log). `space_json()` sends `banner_picture` as `picture_state_json()`, and the band draws the picture only once it passed (rule 19); until then everyone sees the colour.
- How a click travels: "Choose a banner picture" → `useSpaceBannerChange().upload` → Storage upload → `register_space_banner()` → `/api/picture-check` → `set_space_banner_picture()` → the old file, if any, is deleted (`space_banners_delete_own` keeps one moderators still need).
- Join notifications need no change to the join functions: the `space_members_notify` trigger calls `notify()` when a `pending` row is added (to the owner and moderators with the members power, one row per space per day) and when it becomes `active` (to the person, with no actor). `notifications.space_id` carries the space, and `notification_json()` shows `{slug, name}` while the reader may see it.
- The forum search filter lists spaces as "Space: <name>" with their hidden forum's slug; `search_forum_posts()` already filters by it. `forums_refuse_space_forum_change` keeps staff's forum tools off a space's forum.
- Tests: `supabase/tests/database/229-space-banners-and-notifications.test.sql`, `src/features/notifications/lib/notificationText.test.ts`, `src/features/forums/lib/forumSearchAddress.test.ts`, `e2e/space-banners-and-notifications.spec.ts`.

## Space logos and banner colours (S1-E8-06; G8b)

- Where it lives: `src/features/spaces/api/spaceLogo.ts`, `hooks/useSpaceLogo.ts`, `SpaceLogo` (header and cards) and `SpaceLogoCard` (settings); `uploadSpaceLogo()` in `src/features/pictures/api/pictureUploads.ts`; the colours in `src/features/spaces/lib/spaceLook.ts`; `supabase/migrations/…_g8b_space_logo_enums.sql` and `…_g8b_space_logo_and_banners.sql`.
- A logo is a picture of kind `space_logo` in the same `space-banners` bucket and space folder as the banner picture, so the bucket's storage policies cover it unchanged. `register_space_logo()` records it as pending its check; `set_space_logo_picture()` (the settings power) chooses it or takes it off, logged as `logo_picture_changed`. `space_json()` sends it as `logo_picture`; `SpaceLogo` draws it only once it passed (rule 19), and a space without one shows no picture at all (no initials badge).
- How a click travels: "Choose a logo" → `useSpaceLogoChange().upload` → Storage upload → `register_space_logo()` → `/api/picture-check` → `set_space_logo_picture()` → the old file, if any, is deleted.
- Banner colours: fourteen (`space_banner`), eight deep and six pastel; `spaces_banner_is_offered` keeps spaces off the retired `night` and `gold`. The header shows the banner as a 7 to 1 strip with the name, description and buttons under it on the card (CALM-9, board F08); `bannerTextColour()` still picks the text on the colour swatches in the new-space form, where a guide (`SpaceBannerGuide`) shows the 7 to 1 shape and the middle box that cards and phones keep. Together shows spaces as rows with a 40 px tile (`SpaceTile` small, board F01, NEWLOOK-9b) and the /spaces list as cards with a 64 px tile (`SpaceTile`, board F06). Create a space (board F07) uses the shared settings layout: `SettingsColumns` puts a 260 px side column (`NewSpaceSide`: title, `SettingsAnchorMenu`, the list-row preview drawn from what is typed) beside `SpaceForm`'s `SettingsBox` boxes.
- Tests: `supabase/tests/database/315-space-logos-and-banners.test.sql`, `src/features/spaces/lib/spaceLook.test.ts` (text contrast on every colour), `e2e/space-banners-and-notifications.spec.ts`.

## Private class spaces and invite codes (S1-E8-11; CLASSES-a)

- Where it lives: `src/features/spaces/api/classSpaces.ts`, `hooks/useClassSpaces.ts`, `ClassInviteCard` (with `ClassInviteFields` and `NewClassInviteCode`) on the settings page, `JoinClassPage` at `/class` (the code form, which checks the code first) and `/class/<code>` (the invite, `ClassInvitePanel` with `ClassInviteTitle`, BOOKS-8); since NEWLOOK-10 both draw on the lilac joining page, `src/components/ui/JoinBand.tsx` with `JoinNotes` and `joinBandStyles.ts` (boards G01, G02, G17), which `/verify` uses too; `supabase/migrations/…_classes_a_enums.sql` and `…_classes_a_class_spaces.sql`. No new table: `spaces.kind` (`open` or `class`) and `invites.space_id`.
- The one idea to know: a class space is an ordinary space with `kind = 'class'`, so threads, posts, moderators and the log all work as before. The same access functions decide everything: `space_may_read()` lets in only staff, the owner and fully active members; `space_card_visible()` hides the card from everyone outside; `space_may_join()` refuses "Join" (only a code gets you in). `spaces_class_is_private` keeps it members-only even against a direct update.
- Starting one: `create_class_space()`, for adults with the Teacher badge only (`profiles.teacher_badge_since`). Part b puts it on the new space form: a teacher with the badge sees "What kind of space?" and picks Class space (`NewSpacePage` → `NewClassSpaceForm` → `useStartClass`, which also saves the school with `set_class_school()`; BOOKS-8b, board G07).
- Invite codes live in the shared `invites` table (purpose `class_space`), stored as a hash only, so the teacher sees the code once. `make_class_invite()` ends the old code and makes a new one; `end_class_invite()` stops it; `class_invite()` says how many places are used, never the code. Each is in the space's log.
- How a click travels: the student opens `/class/<code>` → `class_invite_preview()` (anyone; only the class's name, and only for a working code) → "Join the class" → `join_class_space()` → a `space_members` row and one place used → the class, or "You're in" while the account still waits (a parent's consent, for example).
- Tests: `supabase/tests/database/232-class-spaces.test.sql`, `src/features/spaces/api/classSpaces.test.ts`, `e2e/class-spaces.spec.ts`.

### The end of the school year, the waiting list and typing a code (CLASSES-b)

- Where it lives: `src/features/spaces/api/classTools.ts`, `hooks/useClassTools.ts`, `ClassLockCard` and `ClassWaitingCard` on the settings page, `ClassAboutCard` beside a class's threads, `ClassCodeForm` on `/class`; `supabase/migrations/…_classes_b_class_tools.sql`.
- The lock: `spaces.locks_at`, set by `create_class_space()` to the next 1 July 00:00, Romanian time (`next_class_lock_at()`). Once that time passes, `space_is_locked()` is true and `space_may_post()` says no to everyone, so nobody starts a thread, replies or edits a post (`forum_posts_refuse_locked_edit`), the code stops working and nobody new joins. Members still read. Nothing runs on a timer: the time itself is the switch.
- `set_class_lock()` (the settings power) changes the date, locks now (a time in the past) or unlocks (no time); each is in the space's log. Since CALM-7d the form is the shared `DateTimeField`: the teacher picks a date and a time on their own clock (the note names their time zone), `lockTimeOf()` turns it into a moment, and members read the lock as a date and a time on their own clock (`lockMomentText()`).
- `class_waiting_members()` (the members power) lists members who joined but can't read yet, with the reason from `account_state()` (age check, a parent's consent, account), never an age.
- Typing a code: "Join a class" on the Forums page's Spaces card and on the Spaces page opens `/class`, where `ClassCodeForm` sends the student on to `/class/<code>`.
- Tests: `supabase/tests/database/233-class-tools.test.sql`, `src/features/spaces/api/classTools.test.ts`, `e2e/class-tools.spec.ts`.

### Stories shared only with a class (CLASSES-c)

- Where it lives: `src/features/spaces/api/classStories.ts`, `hooks/useClassStories.ts`, `StoryClassCard` ("Who can read it" in Story settings), `ClassSharedStories` beside a class's threads and `ShareClassStory` under its name (BOOKS-8) and `ClassStoriesPage` at `/spaces/<slug>/stories`, where the writer's own story has `ClassStoryMakePublic` (BOOKS-8, board G04); `supabase/migrations/…_classes_c_class_stories.sql`.
- The data: `stories.class_only` and `stories.class_space_id`. If the class is deleted the link empties but `class_only` stays true, so the story never turns public by accident.
- One gate, `story_class_allows()`, sits inside the shared reading helpers (`chapter_is_readable()`, `story_has_readable_chapter()`, `reader_visible_story()`, the cover picture), so every page and chapter read obeys it: only the writer, the class's fully active members and the moderation team read a class-only story. Public lists and profiles leave it out entirely, even for classmates; a new chapter only tells followers who are in the class.
- `set_story_class()` takes only the writer's own story (`my_live_story_id()`), so a teacher can never make a student's story public. `my_class_choices()` offers only classes the writer is in and that aren't locked. `class_space_stories()` is the class page's list.
- No ad or banner shows on class stories or class spaces (Robert, 2 Nov 2026); banners are still stubbed, so bundle 14 builds that rule into `pick_banner()`.
- Tests: `supabase/tests/database/234-class-stories.test.sql`, `src/features/spaces/api/classStories.test.ts`, `e2e/class-stories.spec.ts`.

### The staff pilot set-up and archiving a class (CLASSES-d)

- Where it lives: `src/features/staff/api/staffClassSpaces.ts`, `hooks/useStaffClassSpaces.ts` and `components/schools/` (`ClassSpacesPage` at `/staff/schools/classes`, `NewClassSpaceForm`, `StaffClassCard`, `StaffClassActions`, `StaffClassSchoolForm`, `SchoolsTabs`); `ClassArchiveCard` in a class's settings; `supabase/migrations/…_classes_d_pilot_setup.sql`.
- `insert_class_space()` is the one place a class row is made, shared by the teacher's `create_class_space()` and the staff's `admin_create_class_space()` (Schools access, a named teacher with the badge, the school's name; audit log). The teacher owns it from the start, so every teacher tool works the same.
- `spaces.school_name` prints on class certificates (part e). `admin_set_class_school()` corrects it, logged.
- Staff make the class's code with the teacher's own `make_class_invite()` (platform moderators act in any space) and see it once in the same `NewClassInviteCode` panel, with Print.
- `archive_class_space()` (the settings power, or staff) sets `spaces.archived_at` and locks the class now. `set_class_lock()` then refuses (`space:archived`), so nobody unlocks it again; members still read it. Part e counts the 30 days before printed names go from `archived_at`.
- Tests: `supabase/tests/database/235-class-pilot-setup.test.sql`, `src/features/staff/api/staffClassSpaces.test.ts`, `e2e/class-pilot-setup.spec.ts`.

### Writing certificates (CLASSES-e; S1-E8-12)

- Where it lives: `src/features/certificates/` (`api/certificates.ts` and `api/classCertificates.ts`, `hooks/useCertificates.ts` and `hooks/useClassCertificates.ts`, `lib/certificateDate.ts` and `lib/pickedResults.ts`; the components `MyCertificatesPage` at `/certificates`, `CertificatePage` at `/certificates/:certificateId` with `CertificateNamePanel` and `CertificateSheet`, `VerifyCertificatePage` at `/verify`, `ClassCertificatesPage` at `/spaces/:spaceSlug/certificates` with `ClassResultsForm`, and `ClassCertificatesCard` in a class's settings); `StaffCertificatesPage` and `StaffCertificateCard` in `src/features/staff/components/schools/` (Staff › Schools › Certificates); `supabase/migrations/…_classes_e_enums.sql` and `…_classes_e_certificates.sql`.
- How a click travels: the teacher picks a result per student and presses "Approve and sign" → `useIssueClassCertificates().issue` → `issue_class_certificates()` (the settings power, and only the class's own teacher signs; `signed_at` is the electronic signature, the proposal for OPEN Q71) → one `certificates` row per student with a fresh code from `new_certificate_code()`, a `certificate_issued` notification and a line in the class's log.
- Names (CERT-1, canvas V55; Robert, 11 Dec 2026, 14:11 UTC): no real name is stored. `certificate_shown_name()` gives the pen name, or '@' plus the username without one; `my_certificates()`, `class_certificates()` and `verify_certificate()` all use it. The teacher's `ClassCertificateExport` card (board G14) takes a real name per @username in React state only and prints the sheets through `window.print()` (`CertificateSheet`'s `awardedName`); the names never reach the server. `certificates.printed_name`, `set_certificate_printed_name()`, `certificate_name_deleted_on()` and `purge_class_certificate_names()` were dropped in `…101043_cert1_pen_names_only.sql`.
- Archiving: `archive_class_space()` now also sends the teacher a `class_archived` notification, which `email_delivery_for()` always emails (`server/notification-emails.ts`, `notificationEmails.classArchived`).
- The PDF: `CertificateSheet` is real text in the certificate's own language (`i18n.getFixedT`), with `lang` set; the print styles in `src/styles/index.css` print only the sheet as an A4 page, and the browser's "Save as PDF" keeps it as tagged text (proposal while the PDF tool is OPEN, Q49).
- The check: `verify_certificate(code)` for anyone answers valid, revoked, retired (deleted with its account: the code alone is kept in `retired_certificate_codes` by a trigger) or unknown. Since BOOKS-8c (board G17, user story 8.17; migration `20270205100810_books_b8c_certificate_pages.sql`) it also answers the class, the teacher, `is_contest` and `revoked_at`, and still never a pupil's name: story S1-E8-12 criterion 6 wins over the board's "given to" short name until Robert decides (docs/board-fixes.md, G17). `VerifyCertificatePage` → `useCertificateCheck()` → here; `CertificateCheckAnswer` draws the answer. Staff revoke through `admin_revoke_certificate()` (Schools access, audit log).
- The sheet (bundle G16, board G16): the seal, the kicker "A story well told", the name, `CertificateSentence` ("was a finalist in <programme> with <class>, <month year>", shared with `CertificateLookPreview` so the teacher previews the same words), the two signatures side by side and the issued line with the code; `certificateMonth()` in `lib/certificateDate.ts` writes the month.
- The pages (BOOKS-8c, boards G14 to G16): `MyCertificatesPage` lists rows with a 56 px tile in the certificate's colour, one meta line and the code at the right, with "How certificates work" beside them (NEWLOOK-10); `CertificatePage` puts the sheet beside `CertificateNamePanel` ("Name and language": the printed name as text with Change the pen name, the language as a segmented pair, Print); `ClassCertificatesPage` shows the class's section tabs and the form beside `CertificateLookPreview` (`CertificateFormColumns`), with `CertificateEntryRows` for a competition's results and `CertificateLookPicker` (colours, the pattern drop-down, `CertificateSealChoices`).
- Tests: `supabase/tests/database/236-certificates.test.sql`, `417-certificate-pages.test.sql`, `src/features/certificates/api/certificates.test.ts`, `src/features/certificates/lib/certificateLib.test.ts`, `server/notification-emails.test.ts`, `e2e/certificates.spec.ts`.

### Class points (CLASS-POINTS part 1; S1-E8-13, 14 and 16)

- Where it lives: `src/features/class-points/` (its README lists every file); `supabase/migrations/…_classpoints1_01_enums.sql` and `…_classpoints1_02_class_points.sql`. Wired into `ChapterEnd` (the chapter reader), `SpacePage` and `SpaceSettingsPage` (the class), `ForumPostCard` and `ThreadPage` (replies in a class thread), `router.tsx` (`/spaces/:spaceSlug/points`, `/staff/schools/points`) and `SchoolsTabs`.
- The rules (Robert, 13 Nov 2026): off until the class's teacher turns them on (`spaces.class_points_on`, `set_class_points()`); a pupil has 10 points a week (`class_points_weekly_budget`), at most 3 to one chapter (`class_points_chapter_cap`), only for a classmate's chapter they opened; a week runs Monday to Sunday in `class_points_timezone`; points can move until the week ends. No ranking anywhere. The teacher is the class's owner.
- Who sees what: `class_point_gifts`, `class_teacher_points`, `class_chapter_opens` and `class_point_flags` have RLS on and no read policy for members, so every read goes through a function. `class_chapter_points()` answers a classmate with what they may give and no counter, the writer with the total, the lines (never the giver) and the teacher's points, and the teacher with the total and their own points. `class_points_table()` gives the teacher each pupil's two numbers. Only `admin_class_gifts()` says who gave points, for moderation staff, and that read is written to the audit log.
- How a click travels: a classmate nears the end of a chapter → `ChapterClassPointsWhenNear` → `useChapterClassPoints` → `class_chapter_points()` (which notes the chapter was opened) → `GivePointsForm` → `useGiveClassPoints().give` → `give_class_points()` (cap, budget, opened, note rules) → every class points read is fetched again.
- Teacher points and private notes: `TeacherPointsForm` → `set_teacher_points()` on a chapter or a reply in a class thread, 0 to `class_teacher_points_max`. The note has no reply box; the pupil, the teacher and moderators read it, the pupil can report it (`class_teacher_note`), and every save is a line in the class's log. The staff switch `class_teacher_notes` turns notes off everywhere.
- Safety: a line for the writer is reportable by the writer (`class_point_note`); the teacher reports one pupil's points from the table (`PupilPointsReport` → `report_pupil_class_points()`, a reason and an optional note, one flag on each of the pupil's chapters and a line in the class log; BOOKS-8b, board G09; the older per-chapter `report_class_points()` stays in the database but no screen calls it); `flag_class_point_pairs()` (pg_cron, Mondays 02:20 UTC) flags two pupils who gave each other most of their points three weeks running. Moderators work flags at Staff › Schools › Class points and remove a gift with a reason (`admin_remove_class_gift()`).
- Leaving and deleting: `forget_class_points_of_member()` deletes what a person gave and received when they leave the class; `purge_class_points()` in `run_retention_jobs()` deletes a class's points 30 days after it is archived (docs/retention.md).
- The teacher's pages (BOOKS-8b, boards G08 to G10): the class's week totals in `ClassWeekCard` on the class page (`class_points_summary()`, which reads `class_week_totals()`), `ClassPointsPage` with `ClassPointsTable` and `ClassPointsSettingsSection`, and `TeacherPointsStepper` inside `TeacherPointsForm`; the reads and the report are in `supabase/migrations/20270205100805_books8b_class_teacher_pages.sql`. Since NEWLOOK-10 the chapter's end draws each role its own box (`ChapterClassPoints`: yellow to give, with `ChoiceChips look="tiles"` and `PointSquares`; Isabelline for the writer's `ReceivedPoints` tiles and the teacher's form), `ClassPointsPage` puts the table's box beside Settings and "Who sees what", and the new class form (`NewClassSpaceForm`), the competition form (`CompetitionForm`) and the results page (`ScoringWorkspace` with `ScoringAside`) use the settings layout of `SettingsColumns` and `SettingsBox`.
- Tests: `supabase/tests/database/377-class-points.test.sql`, `378-class-points-safety.test.sql`, `416-class-teacher-pages.test.sql`, `src/features/class-points/api/classPoints.test.ts`, `lib/sortPupils.test.ts`, `lib/classPointsDates.test.ts`, `e2e/class-points.spec.ts`.

### Class competitions (CLASS-POINTS part 2; S1-E8-15, 17 and 19)

- Where it lives: `src/features/class-competitions/` (its README lists every file); `supabase/migrations/…_classpoints2_01_enums.sql`, `…_classpoints2_02_class_competitions.sql` and `…_calm7d3_competition_times.sql`. Wired into `SpacePage` (the competition card and the Winner cards), `SpaceSettingsPage` (the school year), `router.tsx` (`/spaces/:spaceSlug/competition`, `…/competition/templates`, `…/competition/:competitionId/results`), the notifications' words and the class log's words.
- The rules (Robert, 13 Nov 2026): the teacher assesses with their own criteria (1 to 6, each with a label, a maximum, a description and 1 to 8 learning outcomes) and confirms one Winner, any number of Finalists and Contestants for the rest; nobody is ranked. A class has one running competition. It needs the class's school year (`spaces.class_grade`, 1 to 13, `set_class_grade()`); below `class_competition_min_winner_grade` (8) there is no Winner and no Finalist. Pupils choose to join and can leave until it ends; only entrants get a result. "Readers' choice" goes to the entrant whose chapters got the most class points during the competition when that isn't the Winner (ties share it).
- Who sees what: the six tables have RLS on and a read policy only for the row's own writer, so every screen reads through a function. `class_competitions()` answers a pupil with the criteria, whether they joined, and for confirmed competitions the Winner's pen name, the winning chapter, the Readers' choice pen names and their own result; the teacher also gets how many joined. `class_competition_scoring()` answers only the teacher: each entrant's class points and teacher points as a guide, their chapters, scores and result.
- How a click travels: the teacher opens `CompetitionFormPage` → `useSaveCompetition().save` → `save_class_competition()` (school year, dates, criteria rules, one running) → the class's log → `ClassCompetitionCard` on the class page. A pupil presses "Join the competition" → `useCompetitionAction().act('join')` → `join_class_competition()`. After the last day (or "End the competition now") the teacher opens `CompetitionResultsPage` → `ScoringWorkspace` (`EntrantScoreCard` one entry at a time, `EntriesTable` for every entry) → "Save as draft" or "Publish results" → `save_class_competition_scores()` for each changed entry, then `publish_class_competition()` (one Winner, Winner and Finalists fully scored, Readers' choice worked out, results locked, the log line with every score, then the notices: the Winner first, then Readers' choice, then the class).
- The Winner's notice (BOOKS-8c, board G13, user story 8.13): the first time the Winner opens the class after the results came out, `ClassLatestWinner` → `useWinnerNotice()` → `class_winner_notice(slug)` answers the competition, the teacher, the Winner's pen name and the winning chapter (null for anyone else), and loads `WinnerNotice` (a centred `Sheet`) lazily. Done, the Close × or Escape → `dismiss_class_winner_notice()` sets `class_competition_results.winner_notice_seen_at`, so it never comes back on any device. Migration `20270205100810_books_b8c_certificate_pages.sql`; tests `417-certificate-pages.test.sql`, `api/winnerNotice.test.ts`, `e2e/class-competitions.spec.ts`.
- Templates: `class_criteria_templates` belongs to the teacher's account, not to a class (at most `class_criteria_templates_max`, 50). Using one copies its criteria into the form; the competition keeps its own rows, so later changes to either leave the other alone.
- Start and end (CALM-7d, part 3): the teacher picks a date and a time for each on their own clock in `DateTimeField`; `class_competitions.starts_at` and `ends_at` hold the moments, and the trigger `class_competitions_set_days` keeps `starts_on` and `ends_on` as their days in the class points time zone, so class points, the last day and certificates still count by day. `class_competition_phase()` compares the moments with now; the card shows both on the viewer's own clock.
- Locks: once a competition has ended, the teacher's points on its entrants' work can't change until the results are confirmed (trigger on `class_teacher_points`, hint `points:locked`), so the guide numbers hold still while the teacher assesses.
- Safety: a competition's name and criteria are text the teacher wrote for the class, so they are reportable (`class_competition`, the Report button on the pupil's card) and a hidden competition disappears for pupils.
- Leaving and deleting: a pupil who leaves the class loses their entry, scores and result (`forget_class_points_of_member()`); `purge_class_points()` deletes a class's competitions 30 days after it is archived; templates go with the teacher's account (docs/retention.md).
- Tests: `supabase/tests/database/379-class-competitions.test.sql`, `380-class-competition-results.test.sql`, `src/features/class-competitions/api/classCompetitions.test.ts`, `lib/criteriaDraft.test.ts`, `lib/typedScores.test.ts`, `lib/competitionDates.test.ts`, `e2e/class-competitions.spec.ts`.

### Certificates from a competition's results (CLASS-POINTS part 3; S1-E8-17 and S1-E8-QA2)

- Where it lives: `src/features/certificates/components/CompetitionCertificatesForm.tsx`, `IssueAnswer.tsx`, `lib/competitionCertificates.ts`, the `?competition=<id>` branch of `ClassCertificatesPage.tsx`; `supabase/migrations/…_classpoints3_01_enums.sql` and `…_classpoints3_02_certificates_from_results.sql`.
- How a click travels: the teacher presses "Issue certificates" on a Winner card (`WinnerCard`) → `/spaces/:spaceSlug/certificates?competition=<id>` → `ClassCertificatesPage` reads `useCompetitionScoring()` (class-competitions) → `CompetitionCertificatesForm` lists every entrant with the confirmed result, read-only, with the competition's name as the programme → "Approve and sign" → `competitionCertificateEntries()` → `issue_class_certificates()` → `check_class_certificate_result()` for every line → `certificates`.
- The rules: the third result reads "Contestant" ("Concurent"), in certificates and in staff contests (Robert, 13 Nov 2026). Readers' choice is a second certificate for the same programme: `certificate_result` gained `readers_choice`, and `certificates.award_slot` (worked out from the result) lets one pupil hold a result and Readers' choice side by side. Nobody picks Readers' choice by hand. A certificate named after a confirmed competition of the class must say what the teacher confirmed there, and a pupil who didn't enter gets none; below the 8th grade no class certificate says Winner or Finalist.
- Without `?competition`, or when the competition isn't confirmed or belongs to another class, the page shows the list the teacher fills in by hand (S1-E8-12), as before.
- Tests: `supabase/tests/database/381-class-competition-certificates.test.sql`, `src/features/certificates/lib/competitionCertificates.test.ts`, `e2e/class-competitions.spec.ts` (the last three tests) and the closing check `e2e/epic-s1-e8-class-points.spec.ts` (S1-E8-QA2: a teacher, a 17-year-old and a 14-year-old through points, a competition, certificates, the archive and the retention job).

## Forum signatures and moderators' change requests (S1-E8-08; FORUMS-2d)

- Where it lives: `src/features/forums/api/forumSignatures.ts`, `hooks/useForumSignatures.ts`, `lib/signatureLimits.ts`; the components `SignatureBody` (the shared drawing), `ProfileSignatureCard` (board 6.1), `SignatureSettingsSection` with `SignatureWordsForm` and `SignaturePictureControls` (Settings, `#forum-signature`), `ChangeRequestNotice` and `CustomisationChangeForm` (staff); `uploadSignaturePicture()` in `src/features/pictures/api/pictureUploads.ts`; `src/lib/animated-picture.ts`; `supabase/migrations/…_forums2_d_signatures.sql`.
- The signature is two columns on `profiles` (words, at most 300 characters and three lines, and one picture). `forum_post_json()` adds `signature` to every post (`signature_json()`), and `ForumPostCard` draws it only from 768 px up (`hidden md:block`, Q25). It belongs to the profile, so reporting the profile covers it and a moderator hiding the profile hides it too.
- One still picture: `storePicture()` refuses a moving PNG or WebP (`isAnimatedPicture()`), and the redraw on a canvas keeps only a still frame anyway; `server/picture-check.ts` holds a moving file that reached Storage some other way (`withStillPictureRule()`). The picture shows only once its check passed (rule 19).
- How a click travels: "Save signature" → `useSignatureChange().save` → `set_my_signature()` (the account gate, the limits) → the old picture's file is deleted.
- Change requests (Q29): "Ask for a change" on the staff account page or on a space's banner card → `admin_request_customisation_change()` (moderation staff, audit log) → a required `customisation_change_requested` notification. Changing the signature or banner closes the request (`close_customisation_requests_on_change` triggers); otherwise the `remove-unchanged-customisations` cron job (every 10 minutes) clears it after 24 hours and sends a statement of reasons.
- Tests: `supabase/tests/database/230-forum-signatures.test.sql`, `src/lib/animated-picture.test.ts`, `src/features/forums/lib/signatureLimits.test.ts`, `server/picture-check.test.ts`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/forum-signatures.spec.ts`.

## Writer ranks (S1-E8-09; FORUMS-2e)

- Where it lives: `supabase/migrations/…_forums2_e_ranks.sql` (the `writer_rank` enum, `rank_for()`, the `writer_ranks` table, `refresh_writer_rank()` and its triggers, `profile_rank()`); `src/features/forums/lib/writerRanks.ts` (the ladder and the progress bar), `api/writerRanks.ts`, `hooks/useWriterRank.ts`; the components `RankChip`, `RankProgressBar` (drawn in the profile's `ProfileLevelsBox`, NEWLOOK-6). A rank is always a text pill, never a sticker (bundle G4).
- The ladder (criterion 2): New writer at the first published chapter, Writer at 5, Storyteller at 15 chapters or 30,000 words, Novelist at 100,000 words. Only published, undeleted chapters of undeleted stories that no moderator hid or removed count; forum posts never do (criterion 1). Nobody can set a rank: there is no `admin_*` function for it.
- How it stays current: triggers on `chapters` (publish, unpublish, delete, words), `stories` (delete) and `moderated_items` (hide, remove, restore) call `refresh_writer_rank()`, which counts again and saves one row per writer. The row is private to its owner; everyone else reads the rank through `profile_rank(handle)` (rank, chapters, words; null for a blocked reader or a private profile) or a post's `author_rank`, never a user ID.
- Where it shows: the mark above the name on the profile's band (`ProfileBand`, NEWLOOK-6) and on every forum post (`ForumPostCard`, criterion 5), the "Writing rank and reading level" box in the profile's side column (`ProfileLevelsBox`), and the "new rank" notification row (`NotificationRow`).
- Tests: `supabase/tests/database/231-writer-ranks.test.sql`, `src/features/forums/lib/writerRanks.test.ts`, `e2e/writer-ranks.spec.ts`.
- **The look (G13a):** `ClassResultsForm` shows `CertificateLookPicker` (eight colours and the cover patterns, as radio buttons, with a preview built from `CertificateFrame` and `CertificateSeal`). `issue_class_certificates()` takes the look as a fourth argument, checks it in `certificate_look_from()` and saves it on each certificate (`look_colour`, `look_pattern`); `my_certificates()` and `class_certificates()` return it, so `CertificateSheet` draws the frame and the teacher's page starts from the last look used. Colours and patterns live in `lib/certificateLook.ts`. Tests: `supabase/tests/database/354-certificate-look.test.sql`, `e2e/certificates.spec.ts`.
- **The crest (G13b):** `CertificateSealChoices` picks the cat or the school's crest and its colours; `CertificateCrestField` uploads the crest (`api/certificateCrest.ts`: an SVG is redrawn as a PNG by `src/features/pictures/lib/svgToPng.ts`, then `storePicture()`, `register_certificate_crest()`, the picture check and `set_class_certificate_crest()`). `issue_class_certificates()` saves the seal, the crest colours and the crest on each certificate; `CertificateSeal` draws the crest once its check passed, the cat until then. Tests: `supabase/tests/database/355-certificate-crest.test.sql`, `e2e/certificates.spec.ts`.

### Reader levels (G7a)

- Where it lives: `supabase/migrations/…_g7a_reader_levels.sql` (the `reader_level` enum, `profiles.shows_reader_level`, `reader_level_from()`, the internal `reader_level_counts()`, `profile_reader_level()` and `set_shows_reader_level()`); `src/features/people/lib/readerLevels.ts` (the ladder and the progress), `api/readerLevel.ts`, `hooks/useReaderLevel.ts`; the component `ReaderLevelProgressBar` (in `ProfileLevelsBox`, NEWLOOK-6).
- The ladder: New reader at the first chapter read, Reader at 50 chapters, Bookworm at 10 stories finished, Story devourer at 40. A chapter counts at 95 per cent (the same mark as the Finished shelf); a story counts when the last chapter of a completed story is read. A writer's own chapters never count. Nothing is stored: the counts are worked out from the private `reading_positions` each time, and only the counts leave the database.
- Who sees it: the owner always sees their own card (with "Only you can see this" while hidden); everyone else only after Settings › Privacy › "Your reading level" is set to "Show it on my profile", the profile is open to them and the owner hasn't blocked them. It starts hidden for everyone.
- Where it shows: the "Writing rank and reading level" box on the profile (`ProfileLevelsBox`, NEWLOOK-6); board C04 draws no reading level mark on the band.
- Tests: `supabase/tests/database/314-reader-levels.test.sql`, `src/features/people/lib/readerLevels.test.ts`, `e2e/reader-levels.spec.ts`.

### One journey through the whole epic (S1-E8-QA)

The epic lives in three feature folders: `src/features/forums/` (categories, threads, posts, quotes, read marks, sticky and locked, search, signatures and ranks), `src/features/spaces/` (spaces, their moderators, banners, classes and their codes) and `src/features/certificates/`. Every space and every class owns one hidden forum named `space-<slug>`, so a thread in a class goes through the same functions as one in the main forums. A student replies in their class and later gets a certificate:

```
Class page (SpacePage) → useSpace → space_page() → the class's hidden forum
Thread page → useForumThread → forum_thread() (blocks, moderation, age group, class membership)
Reply box (ReplyForm) → useReplyToThread → reply_to_forum_thread() → account gate (is_active_member()) → space_may_post()
  → forum_posts (numbered for good) → mark_forum_thread_read() → "New for you" for everyone else
Teacher › Certificates → issue_class_certificates() → certificates → notify('certificate_issued')
Notifications › Open my certificates → /certificates → my_certificates() → CertificateSheet → print
```

The account gate is the one place minors are held back: while `adults_only` is on (the March test) an under-18 reads every forum and their class but can't post, and kid_14_waiting waits for a parent. The epic check walks the twelve stories together in `e2e/epic-s1-e8.spec.ts` and `supabase/tests/database/237-epic-s1-e8.test.sql`; its report is `docs/epic-reports/S1-E8.md`.

## Every story in the admin site (S1-E11-07; ADMIN-2a)

- **Where it starts:** Staff › Stories, `/staff/stories` (`src/features/staff/components/stories/StaffStoriesPage.tsx`), and one story at `/staff/stories/:storyId` (`StaffStoryPage.tsx`).
- **How a search travels:** the search box and filters write the address (`?q=…&status=…`, `src/features/staff/lib/staffStoryFilters.ts`), `useStaffStories` reads it and calls `searchStaffStories()` in `api/staffStories.ts`, which calls `admin_search_stories()` (`supabase/migrations/20261211100001_admin2_a_every_story.sql`). That function checks `staff_may('stories', 'view')` first, then matches the title, the writer's current username (look-alikes folded), an earlier username from the audit log (`profile.handle_changed`) or the user ID, applies the filters and returns 50 rows a page built by `admin_story_row()`.
- **What staff never see here:** a year of birth (only "under 18", from `age_band_from_birth()`), an email or a chapter's words. A draft chapter shows no title. Changing a story is S1-E11-08 (ADMIN-2b), which adds its controls to the story page for those with `staff_may('story_changes')`.
- **Tests:** `supabase/tests/database/238-every-story-in-admin.test.sql`, `src/features/staff/lib/staffStoryFilters.test.ts`, `e2e/staff-stories.spec.ts`.

## Staff change a story (S1-E11-08, part 08a; ADMIN-2b1)

- Screen: `/staff/stories/:storyId` (`src/features/staff/components/stories/StaffStoryPage.tsx`). Owner, admin and moderator get "Who can find it", "Settings and details" and a Hide button on each chapter; support only looks.
- One click: `StaffStorySettingsForm` → `useChangeStaffStory` → `api/staffStoryChanges.ts` → `admin_change_story_settings()` (migration `…_admin2_b1_change_story.sql`) → `admin_story_change_target()` checks the role and the reason → the writer's own checks (`check_story_basics()`, `check_story_labels()`, `set_story_tags()`) → `admin_record_story_change()` writes `story_revisions` and the audit log, then a statement of reasons (hide, restrict, raised rating) or a `story_changed_by_staff` notification.
- Tables: `story_revisions` (every staff change, before and after) and `story_restrictions` (restricted stories: still open from a link, left out of `listed_stories()`), both `kind: staff`.
- The writer's side: `src/features/notifications/lib/staffChangeText.ts` says what changed and quotes why; never who on the staff.
- Tests: `supabase/tests/database/239-staff-change-a-story.test.sql`, `e2e/staff-story-changes.spec.ts`.

## A story's version history, Restore and removing a passage (S1-E11-08, part 08b; ADMIN-2b2)

- Screen: the same `/staff/stories/:storyId`. `StaffStoryHistory` lists every staff change newest first (who, when, before and after, the reason); `ChapterPassageForm` under each published chapter opens its words in a read-only field.
- Removing a passage: `PassageRemovalFields` → `lib/passageSelection.ts` (the selected words plus which copy of them) → `useChangeStaffStory` → `admin_remove_chapter_passage()` (migration `…_admin2_b2_history_and_passages.sql`) → `admin_passage_place()` finds that copy → `admin_swap_chapter_words()` puts the marker (setting `removed_passage_marker`, in the story's language) in the published words and the draft → `admin_record_story_change()` (a `passage` version with no words, the audit log, a statement of reasons) → the original goes into `removed_passages` (`kind: staff`).
- Restore: `VersionRestoreForm` → `admin_restore_story_revision()`, which reuses the b1 functions with the version's "before" values (settings, story or chapter visibility) or `admin_put_back_passage()`, then sets `story_revisions.restores_revision_id`.
- Reading a removed passage: `RemovedPassageReveal` → `admin_removed_passage()`, which logs the read; a safeguarding case's passage needs the safeguarding permission.
- Tests: `supabase/tests/database/240-story-history-and-passages.test.sql`, `src/features/staff/lib/storyVersionText.test.ts`, `e2e/staff-story-history.spec.ts`.

## Staff hide a story's title or cover (S1-E11-08; ADMIN-2b3)

- Screen: the same `/staff/stories/:storyId`. `StaffStoryCover` shows the real cover (drawn, automatic or the uploaded picture through `StoryCoverArt`); `StaffStoryPresentationForm` ("Title and cover") hides or shows either one with a reason.
- Hiding: `useChangeStaffStory` → `admin_set_story_presentation()` (migration `…_admin2_b3_hide_title_cover.sql`) sets `stories.title_hidden_at` or `cover_hidden_at` → `admin_record_story_change()` (a `presentation` version, the audit log, a statement of reasons `title_hidden` or `cover_hidden`; showing again sends a notification). The writer's own title and cover never change.
- What readers get: every public read of a story goes through `story_as_shown()`, which swaps a hidden title for the setting `hidden_title_marker` (in the story's language) and a hidden cover for the automatic one, unless the caller is the writer or staff with the Stories area. It is used by `listed_stories()`, `reader_visible_story()` (so `get_chapter()` too), `story_card_json()`, `get_story_page()`, `get_link_preview()`, `profile_story_cards()`, `export_library_of()`, `public_plan_json()` and `notification_json()`. `story_search_text()` leaves a hidden title out; `story_cover_picture()` and `picture_is_visible()` (Storage) hold back a hidden uploaded cover.
- Showing again on its own: the trigger `stories_clear_hidden_presentation` clears the hide when the writer changes the title or picks another cover. Restore on a `presentation` version calls `admin_set_story_presentation()` with the "before" state.
- New code that shows a story's title or cover to readers must read the row through `story_as_shown()` (or a function above that already does).
- Tests: `supabase/tests/database/241-hide-title-and-cover.test.sql`, `src/features/staff/lib/storyVersionText.test.ts`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/staff-story-presentation.spec.ts`.

## Data requests: the log, the deadline and the identity check (S1-E11-09, part 09a; ADMIN-2c1)

- Screens: Staff › Data requests (`/staff/data-requests`, the list, nearest deadline first, with "Overdue", "Due in 2 days" or "On time" pills), `/staff/data-requests/new` (find the person by username, pen name, email or user ID through `admin_user_lookup()`, then the type, how it arrived, the date received and a note) and `/staff/data-requests/:requestId` (the facts, the identity check, more time and closing). The menu shows the area to owner, admin and support (`staff_role_areas`, `data_requests`). Code: `src/features/data-requests/`.
- One click: `StaffDataRequestPage` → `useStaffDataRequest` → `api/dataRequests.ts` → `admin_ask_data_request_confirmation()`, `admin_extend_data_request()` or `admin_close_data_request()` (migration `…_admin2_c1_data_requests.sql`). Each checks `staff_may('data_requests', 'act')`, changes the row in `data_requests` and writes the audit log. Staff read the table through the policy `data_requests_select_staff`; nothing writes it directly.
- The deadline: `due_on` is one month from `received_on` (a table check); an extension moves `extended_to` by one or two months from `due_on`, only while the first month lasts, and sends the person a `data_request_extended` notice with the reason. `data_request_urgency()` gives the pill: overdue, alert (2 days), reminder (7 days), on time (**proposal** for the reminder and alert of criterion 2).
- The identity check: a request made in the app needs none; one by email or post starts at "not asked". "Ask them to confirm" sends a `data_request_confirm` notice (always on, emailed to the account's own address) that opens Settings › Data requests (`MyDataRequestsSection`, through `my_data_requests()`), where the signed-in person answers with `answer_data_request()`. Signing in is the check; the answer is in the audit log. An under-16's request goes to the parent or guardian instead (part c3, below).
- Notices: `notifications.data_request_id`, `notify()`, `email_delivery_for()` (both kinds required), `notification_json()` (`data_request`: reference, deadline, reason); the in-app words are in `src/features/notifications/lib/dataRequestNoticeText.ts` and the email lines in `server/notification-emails.ts` (`dataRequestConfirm`, `dataRequestExtended` in `email.json`).
- Tests: `supabase/tests/database/242-data-requests.test.sql`, `src/features/data-requests/lib/dataRequestDates.test.ts`, `src/features/notifications/lib/notificationText.test.ts`, `server/notification-emails.test.ts`, `e2e/data-requests.spec.ts`.

## Data requests: building and sending the copy (S1-E11-09, part 09a; ADMIN-2c2; ADR 0012)

- Where: "The copy" panel on `/staff/data-requests/:requestId`, for a request for a copy or to move the data (`DataRequestCopyPanel`). It says why the copy can't be sent yet (`lib/dataRequestCopyRules.ts`: identity not checked, "not me", an under-16's request from outside their account, which is the parent's path in part c3), or offers "One ZIP of everything" or "Each file on its own".
- One click: `DataRequestCopyForm` → `useDataRequestCopy` → `lib/runDataRequestCopy.ts` (loaded only then) → `admin_data_request_export()` (the person's data, exactly as `my_data_export()` gives it, logged) → the Download my data builders (`buildWordFiles()`, `buildPlanFiles()`, `libraryCsvFile()`, `buildExportZip()`, words in the person's language through `useWordLabels(language)`) → `admin_open_data_request_copy()` (one `exports` row per file, kind `data_request`, owned by the person, random names) → upload to the `exports` bucket (policy `exports_insert_staff`) → `admin_finish_data_request_copy()` (ready for seven days, sizes from storage, `data_requests.copies_sent`, audit log, `data_request_copy_ready` notice, always emailed). Migration `…_admin2_c2_data_request_copy.sql`.
- The person: Settings › Data requests lists the files (`my_data_requests()` → `files`) with a Download button each (`MyDataRequestFiles` → `ExportDownloadButton`), through the existing owner-only policy `exports_select_own`. The person can't upload into or finish a staff copy (`export_upload_allowed()`, `finish_data_export()`).
- Staff opening a file: `DataRequestFiles` → `admin_open_data_request_file()` writes the audit row first; the policy `exports_select_staff_opened` then lets that staff member read that file for five minutes.
- The nightly clean-up (`purge_expired_exports()`, `run-storage-sweep`, S1-E13-04) removes the files after seven days; the request keeps only their names and sizes.
- Tests: `supabase/tests/database/243-data-request-copy.test.sql`, `src/features/data-requests/lib/runDataRequestCopy.test.ts`, `dataRequestCopyRules.test.ts`, `e2e/data-requests.spec.ts`.

## Data requests: the parent's or guardian's path for under-16s (S1-E11-09 criterion 5; ADMIN-2c3)

- When: a request about someone under 16 that didn't come from their own account (by email or post). It goes through the parent or guardian who agreed to the account (`parental_consents`, S1-E2-03), never an address taken from the request.
- Asking: "Ask the parent or guardian" (`DataRequestIdentityPanel`) → `useStaffDataRequest` → `api/dataRequestParent.ts` `postParentLink('ask')` → `POST /api/data-request-parent/ask` (`server/data-request-parent.ts`; on Cloudflare `functions/api/data-request-parent/[[path]].ts`) → a random token, signed `data-request-ask|<request id>|<hash>` with `PARENTAL_CONSENT_SECRET` → `admin_ask_data_request_parent()` (staff check, agreed consent, keeps only the hash, `goes_to_parent`) → the email (`dataRequestParent` texts in `email.json`) with `/data-request/parent#<token>`.
- The parent: `DataRequestParentPage` (signed out) → `useParentLink` → `data_request_parent_link()` and `answer_data_request_parent()`. The person can't answer for them (`answer_data_request()` refuses) and isn't asked in Settings.
- The copy: built as in c2; `admin_finish_data_request_copy()` sends the person no notice on this path and `my_data_requests()` hides the files. `useDataRequestCopy` then calls `POST /api/data-request-parent/send` → `admin_send_data_request_parent_copy()` (a second signed token) → the one-time link email. "Send the link again" (`DataRequestParentLink`) makes a new one.
- Opening: "Open the files" → `open_data_request_parent_copy()`; the first opening starts one hour (proposal), during which each file downloads signed out (`ParentCopyPanel` → `ExportDownloadButton` → `POST /api/data-request-parent/file`, `server/data-request-parent/copy-file.ts`, which hands the link's token to Storage for policy `exports_select_parent_link`, STORAGE-1).
- Migration `…_admin2_c3_data_request_parent.sql`. Tests: `supabase/tests/database/244-data-request-parent.test.sql`, `server/data-request-parent.test.ts`, `src/features/data-requests/api/dataRequestParent.test.ts`, `e2e/data-requests.spec.ts`, `e2e/file-access.spec.ts`.

## Ad slots on public pages (S1-E12-01; SPONSORS-a1)

- Where: the chapter's end, the story page (under the chapter list), Discover (after the first shelf, and a second wide banner lower down between two rows, `lib/secondAdPlace.ts`, board A04) and Library (after the shelves) in part a1; Search (wide after the results, portrait beside them from 1200 px), Forums and a thread (wide, plus a side box on desktop; in a thread below the reply box), a public space, a writer profile, the teaser (after the sign-up prompt) and the list pages (`StoryListPage`) in part a2. Since bundle G7e the first ad on a list sits high and a long grid carries one after every 10 stories (`StoryGrid`, `lib/gridAdPlaces.ts`): the classics banner sits above the stories and repeats across a row after every 10th, and every other list's card follows the 4th story and every 10 after it (or the last story of a list of 4 or fewer). Each page puts one `<PageAdSlot>` per slot with its page key, the slot's position (1 or 2, never more: decided 17 Oct 2026, 11:53) and what the page is about (category, tag, language; the story or space only to keep class pages free of ads, Q70).
- One read: `PageAdSlot` → `usePageAds` → `api/ads.ts` `fetchPageAds()` → `page_ads(page_key, context)` (security definer; reads `ad_slots`, `ads_are_barred()`, `house_ad_candidates()`). Nothing about the reader is sent or read, so every reader on the same page sees the same ads (an ad-free reader excepted). Visitors see ads too since ADS (Robert, 2 Dec 2026, replacing bundle G7e's "only signed-in readers"); there are none on the home page. While the `ads_paused` flag is on (ADS-PAUSE, Robert, 9 Dec 2026: no ads until about 1,000 members post regularly) `PageAdSlot` and `LazyRailAd` draw and ask for nothing (`hooks/useAdsPaused.ts`) and `ads_are_barred()` answers true for everyone, so `page_ads()` returns no slots and `reader_rail_ad()` null; `supabase/seed.sql` keeps it off locally so the ad tests still run (`supabase/tests/database/472-ads-paused.test.sql`, `src/features/ads/components/PageAdSlot.test.tsx`).
- Until sponsors (part b) and the network (part d) exist, every slot holds a house ad: a live landing page of ours first, then "Start writing", "Read the classics" or "Open the forums" (never the one for the page itself), in an order that changes daily and per page. `AdBox` draws the label ("From us"), the creative (`HouseAdCreative`) and "Why this ad?" (`lib/whyThisAd.ts`).
- Migration `…_sponsors_a1_ad_slots.sql`. Tests: `supabase/tests/database/270-ad-slots.test.sql`, `src/features/ads/lib/whyThisAd.test.ts`, `src/features/ads/api/ads.test.ts`, `e2e/ads.spec.ts`.

## Sponsor campaigns (S1-E12-02; SPONSORS-b1)

- Tables: `sponsors` (a name and a website), `sponsor_campaigns` (sponsor, placement, page targeting by category, tag and language, the creative, link, optional discount code, dates and the review) and `ad_blocked_categories` (what no ad may promote; the fixed rows can never be removed). Owner and admin read them; everyone reads the blocked list.
- Staff writes go through `admin_save_sponsor()`, `admin_save_sponsor_campaign()` (always back to draft), `admin_submit_sponsor_campaign()`, `admin_review_sponsor_campaign()` (approve needs every check in `sponsor_review_checks()` and an approved picture, see `require_sponsor_approval_ready()`), `admin_end_sponsor_campaign()`, `admin_add_ad_blocked_category()` and `admin_remove_ad_blocked_category()`, each checking `staff_may('sponsors', 'act')` and writing the audit log. `admin_sponsor_campaigns()` lists them with `sponsor_campaign_problems()`.
- The creative is uploaded to the private `sponsor-creatives` bucket under the campaign's ID and recorded by `register_sponsor_creative()`; `picture_needs_person()` sends every one to a moderator.
- On the pages: `page_ads()` fills each slot with `sponsor_ad_for_slot()` (a live campaign whose placement covers the slot, see `sponsor_placement_slots()`, and which matches the page's context) before `house_ad_for_slot()`. `sponsor_credit('category' | 'contest', key)` gives the "Sponsored by" line; nothing that lists or ranks stories reads it.
- Migrations `…_sponsors_b1_enums.sql` and `…_sponsors_b1_campaigns.sql`. Tests: `supabase/tests/database/271-sponsor-campaigns.test.sql`, `src/schemas/ads.test.ts`. The staff screens come in part b2 and the sponsored ad's look in part b3.

## Staff › Sponsors (S1-E12-02; SPONSORS-b2)

- Routes `/staff/sponsors` (`StaffSponsorsPage`) and `/staff/sponsors/campaigns/:campaignId` (`CampaignEditorPage`, `new` for a new campaign), in the staff menu after Contests for staff with the sponsors area.
- One click: "Approve" on a review card → `ReviewQueue` → `useSponsorChanges()` → `api/sponsors.ts` `reviewCampaign()` → `admin_review_sponsor_campaign()` (checks the role, every review check and the picture, writes the audit log) → `sponsor_campaigns`; the lists are read again and the card leaves the queue.
- The creative: `CampaignCreativeUpload` → `uploadSponsorCreative()` (`src/features/pictures/api/pictureUploads.ts`) → the `sponsor-creatives` bucket → `register_sponsor_creative()` → the picture check, so a moderator sees it before approval is possible.
- Folder guide: `src/features/sponsors/README.md`. Test: `e2e/sponsors-admin.spec.ts`.

## A sponsor's ad on the pages (S1-E12-02; SPONSORS-b3)

- A slot whose ad has `kind: 'sponsor'` is drawn by `SponsorAdCreative` inside `AdBox` (which still draws the "Sponsored" pill): the picture through `useSponsorPicture()` (a signed address that Storage gives only for a checked picture), the line in the reader's language, "Visit the site" with `rel="sponsored nofollow noopener noreferrer"` and, when there is one, the discount code with a Copy button (`DiscountCode`). "Why this ad?" names the sponsor (`lib/whyThisAd.ts`).
- "Sponsored by": `SponsoredByLine` → `useSponsorCredit()` → `fetchSponsorCredit()` → `sponsor_credit('category' | 'contest_page', slug)`. Category lists show it under the heading (`StoryListHeader`); a contest's page shows it above the page (`LandingPageScreen`). Migration `…_sponsors_b3_credit_by_page.sql` added the `contest_page` kind, keyed by the page's address.
- Tests: `supabase/tests/database/272-sponsor-credit-by-page.test.sql`, `src/features/ads/lib/whyThisAd.test.ts`, `e2e/sponsored-ads.spec.ts`.

## Sponsor reports (S1-E12-03; SPONSORS-c)

- Counting: `SponsorAdCreative` and `SponsoredByLine` call `useSponsorImpression()` when they appear and `countSponsorEvent(key, 'click')` when their link is followed (`src/features/ads/hooks/useSponsorCounting.ts`) → `recordSponsorEvent()` → `record_sponsor_event(ad_key, event_kind)` → one row per campaign and day in `campaign_daily_stats` (two totals, no user column, no cookie). Only a live campaign counts.
- Reading: the campaign editor's Report section (`CampaignReport`) → `useCampaignReport()` → `fetchCampaignReport()` → `admin_sponsor_campaign_report()` (owner and admin), every day of the run so far with zeros for quiet days; "Download CSV" builds `day,impressions,clicks` in `lib/campaignReportCsv.ts` and hands it to `downloadCsv()`.
- Migration `…_sponsors_c_reports.sql`. Tests: `supabase/tests/database/273-sponsor-reports.test.sql`, `src/features/sponsors/lib/campaignReportCsv.test.ts`, `e2e/sponsored-ads.spec.ts`.

## The ad network (S1-E12-04; SPONSORS-d; ADR 0014)

- Server: `page_ads()` fills each slot with a sponsor, then `landing_house_ad_for_slot()`, then `network_ad_for_slot()` (only a wide slot, once per page, only while the `ad_network` flag is on and the publisher ID and ad unit settings are set), then `house_ad_for_slot()`.
- Browser: `AdBox` → `NetworkAdCreative`, which waits until the slot is in view, then `lib/adNetwork.ts` adds the AdSense script once and asks for one non-personalised ad. If the script fails, our "Start writing" ad shows instead.
- Migration `…_sponsors_d_ad_network.sql`. Tests: `supabase/tests/database/274-ad-network.test.sql`, `src/features/ads/lib/whyThisAd.test.ts`, `e2e/ad-network.spec.ts`.

## Booking sponsors into slots and our own house ads (S1-E12-05; SPONSORS-e1)

- Tables: `ad_bookings` (an approved campaign in one slot for some days, with the categories, tags and languages it matches) and `house_ads` (our own ads in Română and English, leading to a path on our own site). Only owner and admin read them.
- Staff functions, each logged in the audit log: `admin_book_ad_slot()`, `admin_change_ad_booking()` and `admin_cancel_ad_booking()` (a clash with another booking of the same slot is refused, naming the campaign; `require_free_ad_slot()` locks the slot so two admins can't both pass), `admin_save_house_ad()`, `admin_archive_house_ad()`, `admin_house_ads()` and `admin_ad_placements()` (each slot against the next six weeks: booked, house, network or free).
- One click on a public page: `usePageAds()` → `page_ads()` → `fill_ad_slot()` for each slot: `booked_sponsor_ad_for_slot()` (a booked slot never goes to another sponsor that day, `ad_slot_is_booked()`), else a campaign by its placement, then `staff_house_ad_for_slot()`, `landing_house_ad_for_slot()`, `network_ad_for_slot()` and `house_ad_for_slot()`. In the browser, `HouseAdCreative` draws a staff house ad (kind `staff`) with its own words and link.
- Migration `…_sponsors_e1_bookings.sql`. Tests: `supabase/tests/database/275-ad-bookings.test.sql`, `src/features/ads/components/HouseAdCreative.test.tsx`.

## Staff › Sponsors › Placements (S1-E12-05; SPONSORS-e2)

- On `/staff/sponsors`, after the review queue: `PlacementsSection` shows the fill order, `PlacementGrid` (every slot against the next six weeks from `admin_ad_placements()`, with "Preview with the ad network on"), `BookSlotForm`, `BookingList` and `HouseAdsSection`.
- One click: "Check and book" → `BookSlotForm` → `usePlacementChanges()` → `api/placements.ts` `bookSlot()` → `admin_book_ad_slot()` (locks the slot, refuses a clash with the booking already there in the error's detail, writes the audit log) → `ad_bookings`; everything under Sponsors is read again, so the grid shows Booked.
- Folder guide: `src/features/sponsors/README.md`. Tests: `src/features/sponsors/lib/placementWords.test.ts`, `e2e/sponsor-placements.spec.ts`.

## Why a story is 16+ or 18+, and the network ads it keeps off (S1-E3-06, S1-E12-04; SPONSORS-f)

- The names people see are Everyone, Young Adult and Adult (`rating.*` in writing.json, S1-E3-15). Everyone is two stored ratings, `all_ages` and `13_plus`: `ratingChoicesFor()` in `src/schemas/story.ts` gives a form its three choices and keeps a stored `13_plus`, `isForEveryone()` tells the two together, and a list asked for Everyone sends `highest_rating` `13_plus` (`ratingArguments()` in `storyLists.ts`). The staff lists do the same in `admin_search_stories()` and `admin_featured_candidates()`. `src/test/ratingNames.test.ts` fails when an old name comes back.
- Column `stories.rating_reasons` (enum `story_rating_reason`: sexual content, nudity, graphic violence, strong language, drugs, self-harm, dark themes). The trigger `story_rating_reasons_fit_rating()` empties it below 16+.
- The writer ticks the reasons in `RatingReasons` (under the rating chips in `StoryLabelsSection`); `labelRules` in `src/schemas/story.ts` asks for at least one for 16+ and 18+, and picking 18+ with none ticked starts on "Sexual content". Saved through `create_story()` and `update_my_story()`, checked by `check_story_labels()`.
- Staff change them in `StaffRatingReasons` (Staff › Stories › a story › Settings) through `admin_change_story_settings()`, versioned and logged like any setting.
- One click on a story page: `page_ads()` → `fill_ad_slot()` asks `network_ads_barred()`; a story with an 18+ genre (the Erotica genres) skips the network step, so our own ads fill the slot. Since ADS (Robert, 2 Dec 2026) a reader's age no longer bars the network: its ads are always non-personalised, so under-16s and visitors see them too (`…_ads_for_everyone.sql`). The rating reasons no longer bar it (Robert, 27 Nov 2026; AD-GATES, `425-ad-gates.test.sql`). Class spaces have no slot at all (`ads_are_barred()`). Sponsors are not affected.
- Premium readers (WIDE-3, Robert, 27 Nov 2026): `ads_are_barred()` also asks `is_premium_reader()`, so a premium reader gets no ad of any kind, ours and sponsors' included. Paid plans don't exist yet, so it is false for everyone; the plans story changes only its body (`438-premium-readers-no-ads.test.sql`).
- Migration `…_sponsors_f_rating_reasons.sql`. Tests: `supabase/tests/database/276-rating-reasons.test.sql`, `src/schemas/story.test.ts`, `src/features/staff/lib/staffStorySettingsDiff.test.ts`.

## Epic check: banners and sponsor slots (S1-E12-QA)

- The epic in one journey: staff approve a campaign (`StaffSponsorsPage`, `admin_review_sponsor_campaign()`) → book it into a slot (`PlacementsSection` → `admin_book_ad_slot()` → `ad_bookings`) → a reader opens the page (`PageAdSlot` → `usePageAds()` → `page_ads()` → `fill_ad_slot()`: booked sponsor, campaign by placement, staff house ad, landing page, the network unless `network_ads_barred()` or `ads_are_barred()`, built-in house ad) → `AdBox` shows it and `record_sponsor_event()` counts the view and click in `campaign_daily_stats` → the admin reads `admin_sponsor_campaign_report()` on the campaign's page.
- Tests walking the epic: `supabase/tests/database/277-epic-s1-e12.test.sql` and `e2e/epic-s1-e12.spec.ts`; each story's own tests are listed in its section above.

## Who can read a story: Public, Unlisted or Private (NEW-1)

- Column `stories.visibility` (enum `story_visibility`), public for a new story. The writer changes it in Story settings › Who can read it (`StoryVisibilitySection`), saved by `set_my_story_visibility()` after `update_my_story()`.
- Two gates in the database: `story_visibility_allows()` (a private story opens only for its writer) sits in `chapter_is_readable()`, `story_has_readable_chapter()` and `reader_visible_story()`, so every reading path, comment, like, follow and share obeys it; `story_listing_allows()` sits in `listed_stories()`, so an unlisted story is in no list, search or tag page, only in libraries (on someone else's, only for viewers who saved or follow it). `profile_story_cards()` leaves both out of the writer's public profile, and `notify_chapter_published()` tells only the story's own followers about an unlisted story, and nobody about a private one.
- Migration `…_new1_who_can_read.sql`. Tests: `supabase/tests/database/278-who-can-read.test.sql`, `e2e/story-visibility.spec.ts`.

## Downloads and privacy: the guide, saving stories before deleting, how long we keep things (IDEAS-2a)

- "READ ME FIRST" guide: `makeDataExport()` (and a staff copy's ZIP, `runDataRequestCopy.ts`) calls `exportGuideFile()` in `src/features/data-export/lib/exportGuide.ts`, which writes a plain-text page in the person's language from the `guide.*` keys in `dataExport.json`; `buildExportZip()` puts it first. `exportGuide.test.ts` reads the newest `data_export_tables()` and `export_tables_of()` from the migrations and fails when an exported table has no line in both languages.
- "Download your stories first": `DownloadStoriesFirst` (data-export) is the first row of Settings › Delete account (board J16): "Download first" opens the line and "Download stories" makes every story's files with Download my stories' defaults; it shows only to someone with stories.
- "How long we keep things": `HowLongWeKeep` at the foot of Settings › Privacy → `useRetentionPeriods()` → `retention_periods()`, which reads the same settings the clean-up jobs use, so a staff change shows at once.
- Migration `…_ideas2_a_how_long_we_keep.sql`. Tests: `supabase/tests/database/279-retention-periods.test.sql`, `src/features/data-export/lib/exportGuide.test.ts`, `e2e/downloads-and-privacy.spec.ts`.

## A sample EPUB for beta readers and "About the writer" (IDEAS-2b)

- In Download my stories, one story with "Only the chapters I choose" and at least one chapter ticked shows a second `EpubSection` in sample mode (`sampleChapterIds`). `EpubDialog` passes the chapters on in `EpubForm.chapterIds`, with `withAboutWriter` from its "Add an About the writer page" checkbox.
- `makeEpub()` (`runEpub.ts`) accepts any of the writer's stories for a sample, keeps each chapter's number in the story, names the file `<slug>-sample.epub` and fills `sample` and `aboutWriter` on the book. `buildEpub()` (`src/lib/epub`) prints the sample's label and chapter list on the title and copyright pages, and adds `about.xhtml` after the chapters.
- Tests: `src/lib/epub/buildEpub.test.ts`, `src/features/data-export/lib/runEpub.test.ts`, `e2e/sample-epub.spec.ts`.

## An email when a private message arrives, with quiet hours (IDEAS-2c1)

- Settings › Messages ends with "Emails about messages" (`MessageEmailSettings`), read through `my_message_settings()` (its `email` part, parsed in `api/messageEmails.ts`) and saved with `set_message_emails()` via `useSaveMessageEmails()`. The choices are four columns on `profiles`; empty means the default for the age group (`message_email_choices()`). Under-18s keep quiet hours that cover 22:00 to 07:00 (Q50).
- A new message → trigger `queue_message_email()` → one `email_outbox` row per chat (delivery `message`, `conversation_id`, `send_after` from `message_email_send_time()`: 5 minutes on, or the end of quiet hours, on the clock `person_time_zone()` picks, S1-E7-04). `email_worker_claim()` waits for `send_after`, then asks `message_email_items()`, which drops the email when the chat was read, declined or blocked. `server/notification-emails.ts` writes it: who wrote and a link to `/messages/<username>` (which forwards to that chat in the Inbox), never the words.
- Migration `…_ideas2_c1_message_emails.sql`. Tests: `supabase/tests/database/280-message-emails.test.sql`, `server/notification-emails.test.ts`, `e2e/message-emails.spec.ts`.

## A kind "No thanks" and what a teen's parent agreed to (IDEAS-2c2)

- "No thanks" under a message request (`RequestActions`) → `answerRequest(…, 'no_thanks')` → `say_no_thanks_to_request()`, which closes the request and sets `conversations.said_no_thanks_at`. `conversation_with()` and `my_conversations()` tell the sender (`said_no_thanks`, `ask_again_from`); `ChatPanel`'s `NoThanksNote` draws the fixed reply from `messages.json`, so nothing new is written in anyone's name. `conversation_can_send()` lets the sender write again after 30 days, and `send_message()` turns that into a new request.
- `ParentConsentSummary` (parent-consent) in Settings shows "Your parent or guardian agreed on <date>" and what it covers, or after a withdrawal what still works; `ParentConsentNotice` says plainly on every page when consent was withdrawn. Both read `my_parental_consent()` through `useMyParentConsent()`.
- Migration `…_ideas2_c2_no_thanks.sql`. Tests: `supabase/tests/database/281-no-thanks.test.sql`, `e2e/no-thanks-and-consent.spec.ts`.

## The furthest place and a Canva cover that arrives by itself (IDEAS-2d)

- `reading_positions.furthest_percent` keeps the furthest place a reader ever reached in a chapter; trigger `keep_furthest_reading_place()` moves it on whenever `save_reading_position()` saves a place, and never back. `percent` stays the latest place, for "Continue reading". The writer dashboard's `writer_chapter_numbers()` counts a reader as finished by the furthest place, and "Where readers stop" (`writer_reader_stops()`) uses it too.
- Story settings: `useMyStories()` reads the stories again when the tab gets focus; `useArrivingCover()` (called by `useStorySettingsForm()`) sees a cover saved from another tab (Canva's return page), puts it in the form and refreshes its picture; `ArrivedCoverNote` shows it with its check state.
- Migration `…_ideas2_d_furthest_place.sql`. Tests: `supabase/tests/database/282-furthest-place.test.sql`, `src/features/writing/hooks/useArrivingCover.test.tsx`, `e2e/canva-covers.spec.ts`.


## Picture links show the picture in chat previews (IDEAS-2f)

- A link to one picture in a chapter (`/s/<story>/<chapter>/p3`) → `server/link-preview.ts` asks `get_shared_picture()`; when the picture may be shared (under 16+, the writer's "Sharing pictures" switch on, its check passed), og:image is `/api/picture-preview/<story>/<chapter>/<block>` with `summary_large_image`, otherwise the cover colour's square as before.
- `/api/picture-preview/…` (`functions/api/picture-preview/[[path]].ts` → `server/picture-preview.ts`) asks `get_shared_picture()` again on every fetch and reads the file from `chapter-images` as a visitor, through the existing `chapter_images_select_visible` policy; it answers 404 for anything else and lets chat apps keep the picture for an hour at most.
- Migration `…_ideas2_f_picture_previews.sql`. Tests: `supabase/tests/database/283-picture-previews.test.sql`, `server/picture-preview.test.ts`, `server/link-preview.test.ts`, `e2e/share-passages.spec.ts`.

## A notice when a writer's rank goes up, and the rank on story cards (IDEAS-3a)

- Ranks are worked out by `refresh_writer_rank()` (FORUMS-2e). Its new last step calls `announce_writer_rank()`, which sends one quiet `rank_reached` notification (category "stories", never an email) only when the new rank is above `profiles.highest_rank_notified`, then raises that mark. New writer, the rank a first chapter gives, is remembered but never announced. A writer who drops a rank and climbs back is not told twice.
- The bell: `notification_json()` adds `writer_rank` and the writer's own handle; `src/features/notifications/lib/rankReachedText.ts` writes "Your rank: you’re now a Storyteller. Well done." with a link to the profile, and `NotificationIcon` shows the rank's sticker.
- Story cards: `story_card_json()` adds `writer.rank` through `story_card_writer_rank()`, which leaves it out for classics, for a profile the reader may not open and when the writer blocked the reader. `ListedStoryCard` shows the compact `RankChip`.
- Migrations `…_ideas3_a_rank_enums.sql` (the enum value, alone because Postgres can't use a new value in the same transaction) and `…_ideas3_a_ranks.sql`. Tests: `supabase/tests/database/284-rank-notifications.test.sql`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/rank-notifications.spec.ts`.

## A printable class invite sheet and "Who has replied" (IDEAS-3b)

- **The sheet:** class settings › Invite your class › Make a code → `NewClassInviteCode` shows the code with `ClassInviteQrCode` beside it. The QR code is worked out in the browser by `src/features/spaces/lib/qrModules.ts` (the qrcode-generator library, MIT) and drawn as one SVG path, black on white, so the link never leaves the device. Print → the `.class-invite-sheet` print styles in `src/styles/index.css` hide everything else, so the paper holds only `ClassInviteSheet`: the class's name, the code, the QR code, the link and the end date.
- **Who has replied:** a thread in a space → `ThreadPage`'s side column → `ClassRepliesPanel` → `useClassThreadReplies()` → `class_thread_replies()`. The function answers only for whoever holds the class's "members" power (`space_may_act()`) and null for everyone else, so students never see the panel. It lists the class's active members other than the owner, split by whether they have a live post in the thread.
- Migration `…_ideas3_b_who_has_replied.sql`. Tests: `supabase/tests/database/285-class-thread-replies.test.sql`, `src/features/spaces/lib/qrModules.test.ts`, `src/features/spaces/api/classThreadReplies.test.ts`, `e2e/class-invite-sheet.spec.ts`.

## The class link as the invitation (IDEAS-3c)

- A working class code goes with a new account (and while sign-up is by invitation, `invite_only`, it opens sign-up too). A signed-out student on `/class/<code>` (`JoinClassPage` → `ClassInvitePanel` → `ClassJoinActions` → `SignedOutJoin`) gets Join free (NEWLOOK-10; "Create an account with this code" before), which opens sign-up at `/join/<code>`, and Log in. `check_invite()` answers `valid` for a class code that `class_invite_opens_sign_up()` allows: not revoked, not past its date, a place left, and the class neither locked nor removed.
- At sign-up, `create_profile_from_sign_up()` step 5 calls `use_sign_up_invite()`. A platform invite goes through `use_platform_invite()` as before. A class code takes one place, makes the new account an active member of the class, writes `member_joined` in the class's log and `invite.redeemed` (purpose `class_space`) in the audit log. A code that has ended refuses the sign-up, which leaves no account, and the page asks for a normal invitation.
- Migration `…_ideas3_c_class_link_invitation.sql`. Tests: `supabase/tests/database/286-class-link-sign-up.test.sql`, `e2e/class-link-sign-up.spec.ts`.

## Joining spaces: a welcome note and a note with a request (IDEAS-3d)

- The owner (or a moderator with the settings power) writes a welcome note in Space settings (`SpaceWelcomeNoteCard` → `set_space_welcome_note()`); `check_space_text(note, 'welcome')` keeps it to 500 characters and refuses HTML. `space_viewer_json()` sends it as `welcome_note` to members and the people who run the space, and `show_welcome` is true for a member until they press "Got it" (`SpaceWelcomeNote` → `dismiss_space_welcome()`, which sets `space_members.welcome_seen_at`).
- In a space that approves each request, "Join space" opens `SpaceJoinRequestForm`: `join_space(slug, note)` keeps an optional note of at most 200 characters in `space_join_notes` (its own table, reportable as `space_join_note`). `space_join_requests()` sends each request's live note, and `SpaceRequestsCard` shows it with a Report button. Only the people who decide that space's requests can report a note (`reportable_item_owner()`); a hidden note leaves the list. Once the request is answered or withdrawn, the trigger function `forget_answered_join_note()` on `space_members` removes the note (S1-E13-15); a reported one stays with its case.
- Migrations `…_ideas3_d_enums.sql` and `…_ideas3_d_joining_spaces.sql`. Tests: `supabase/tests/database/287-joining-spaces.test.sql`, `e2e/joining-spaces.spec.ts`.

## Help threads with an answer, and threads from a chapter passage (IDEAS-3f)

- **"This answered it":** a thread's starter sees the button on every live reply by someone else (`forum_post_json()` sends `can_mark_answer`). `PostActions` → `AnswerButton` → `useMarkAnswer()` → `mark_forum_thread_answer()`, which keeps the reply in `forum_threads.answer_post_id`; pressing it again on the marked reply ("Not the answer") takes the mark away. The thread page shows `ThreadAnswerNote` above the posts (from `forum_thread_header_json()` "answer"), the reply gets an "Answer" pill in `ForumPostCard`, and the forum's list shows "Answered" in `ThreadRow` (`forum_thread_summary_json()` "is_answered"). An answer that was deleted or hidden stops counting (`forum_answer_post()`).
- **"Discuss in the forums":** the chapter reader's selection bar (`QuoteShareBar`) asks `usePassageDiscussion()` → `passage_discussion_allowed()` once per chapter: the same gate as sharing a passage (`shareable_chapter()`, the writer's switch, never 16+ or 18+) plus a public story that isn't class-only or restricted by staff. `DiscussPassageButton` builds the first post with `src/features/sharing/lib/passageThread.ts` (the passage quoted, then the passage link) and opens `/forums/book-talk/new` with it in the router's state; `NewThreadPage` hands it to `NewThreadForm` as `initialBody`. Nothing is posted until the reader adds a title and presses "Post the thread".
- Migration `…_ideas3_f_forum_help_and_passages.sql`. Tests: `supabase/tests/database/288-forum-help-and-passages.test.sql`, `src/features/forums/api/forumAnswers.test.ts`, `src/features/sharing/lib/passageThread.test.ts`, `e2e/forum-help-and-passages.spec.ts`.

## Handing a space over to a moderator (IDEAS-3e)

- The owner opens Space settings › Hand over this space (`SpaceHandoverCard`), picks one of the space's moderators and presses "Offer the space" → `useOfferHandover()` → `offer_space_handover()`. The offer sits on the space (`spaces.handover_to_user_id`, `handover_offered_at`), the moderator gets a `space_handover_offered` notification, and the log says "offered the space to". `space_handover_refusal()` decides who may take a space over: an active moderator, in its age group, and a teacher for a class. The owner can take the offer back (`cancel_space_handover()`).
- The moderator sees `SpaceHandoverOffer` at the top of the space (`space_viewer_json()` → `handover`, shown only to the owner and the moderator it is for) and accepts or declines → `answer_space_handover()`. Accepting makes them the owner and the old owner a moderator with every power; the log says who handed over to whom.
- The owner column: `spaces.user_id` is guarded by `refuse_space_owner_change()` instead of `refuse_user_id_change()`. It refuses every change except the one `answer_space_handover()` makes, which sets a transaction-local flag naming the space, and only to the person the offer was for (Robert, 4 Nov 2026; architecture 1.6).
- Migrations `…_ideas3_e_enums.sql` and `…_ideas3_e_space_handover.sql`. Tests: `supabase/tests/database/289-space-handover.test.sql`, `src/features/notifications/lib/notificationText.test.ts`, `e2e/space-handover.spec.ts`.

## The waiting list (WAITLIST-1)

- Sign-up: while the `waitlist` flag is on, `SignUpPage` passes `isWaitlistOn` to `useSignUpForm`, and `SignUpForm` shows `WaitlistFields` ("write, read or both" and the separate news opt-in). `api/signUp.ts` (`waitlistData()`) sends `waitlist_interest`, `news_emails` and `joins_waitlist` with the sign-up. In the database, `create_profile_from_sign_up()` step 5 calls `join_waitlist_at_sign_up()`: an invite code is used up and the entry starts admitted; without one the entry waits. Everyone who joins while the list is on gets `profiles.founding_member_since` (the Founding member mark on the profile's band, `ProfileBand`). News emails are kept only for someone 18 or over (`marketing_email_opt_in`, Q50).
- The emails: `server/send-email.ts` (`authEmailKindOf()`) words the confirmation email "You're on the list" when `joins_waitlist` is true. Letting someone in writes a `waitlist_admitted` notification that can't be switched off; `server/notification-emails.ts` sends "You're in" with a link to sign in, never a code.
- Waiting: `account_state()` returns 'waitlisted' (after the staff check, so a staff account never waits), so `is_active_member()` is false and every write policy refuses. In the app, `WaitlistGate` (inside `AppLayout`) → `useMyWaitlist()` → `my_waitlist()` shows `WaitlistHoldingPage` instead of the page, with `WaitlistProfileSteps`, a three-step optional wizard (`StepWizard`, CALM-9 H08): the answer (`set_my_waitlist_interest()`), the avatar builder (`may_change_own_avatar()` allows 'waitlisted') and favourite genres. Sign-in, legal, help, Contact us, support and Settings stay open.
- Staff › Waitlist (`/staff/waitlist`, owner and admin, People group): `StaffWaitlistPage` → `useStaffWaitlist()` → `admin_waitlist()` (counts, countries, one page of people; never the user ID or the email). Tick people → `admin_admit_from_waitlist()`; a wave → `admin_admit_waitlist_wave()` (confirmed emails only, oldest first, by answer and country). Both go through `admit_waitlist_entry()`, which sets `admitted_at`, writes the notice and the audit log (`waitlist.admitted`). The dashboard tile counts the people waiting (`staff_dashboard()` step 9).
- Retention: an entry is deleted with the account; an account whose email is never confirmed is removed by `purge_unconfirmed_accounts()` after 30 days (`docs/retention.md`).
- Countries outside the markets (MARKETS-3; Robert, 30 Nov 2026: sign-up is open from every country): `sign_up_market_outcome()` answers only 'ok' or 'under_market_age' (the country's own age rule), so nobody waits for a country to open and an invite no longer needs to open one. The closed-market pieces it replaced (MARKETS-2b's `waits_for_market`, INVITE-MARKET's `invite_opens_closed_market()`) stay in the database for older rows but no longer refuse anyone. Migration `…_markets3_sign_up_any_country.sql`; tests `028-country.test.sql`, `357-waitlist-closed-markets.test.sql`, `415-invite-closed-market.test.sql`.
- Staff emails (WAITLIST-2; Robert, 21 Nov 2026: "One per person."): once someone on the list confirms their email, `run_waitlist_alert_worker()` (pg_cron, every 5 minutes) wakes `/api/waitlist-alerts` (`functions/api/waitlist-alerts.ts`, locally `server/pages-functions-plugin.ts`). `handleWaitlistAlerts()` in `server/waitlist-alerts.ts` claims them (`waitlist_alert_worker_claim()`: username, country, answer, joining time, never the email address), sends one email per person to the setting `waitlist_alert_email` (empty: the support address from the brand config) and marks them (`waitlist_alert_worker_mark_sent()`). Texts: `email.json` "waitlistAlert". Migration `…_waitlist2_staff_alerts.sql`; tests `supabase/tests/database/390-waitlist-staff-alerts.test.sql`, `server/waitlist-alerts.test.ts`.
- The "confirm your email" reminder (CONFIRM-1; Robert, 27 Nov 2026: one reminder after 7 days, deletion after 30): `run_confirm_reminder_worker()` (pg_cron, hourly at :17) wakes `/api/confirm-reminders` (`functions/api/confirm-reminders.ts`, locally `server/pages-functions-plugin.ts`) while an account is due (`confirm_reminder_is_due()`). `handleConfirmReminders()` in `server/confirm-reminders.ts` claims up to 20 (`confirm_reminder_claim()`), asks Supabase Auth to send each sign-up email again (`POST /auth/v1/resend`, the public key), and marks what left (`confirm_reminder_mark_sent()`, so it never goes twice; at most 3 tries). Auth makes the fresh link and calls the Send Email hook, which words a sign-up email to an account a day or more old as the reminder (`confirmationReminder` in `email.json`, admin-editable) in Romanian for Romania, Moldova or a Romanian account, otherwise English (`reminderLanguageOf()`). Migration `…_confirm1_confirm_reminders.sql`; tests `422-confirm-reminders.test.sql`, `server/confirm-reminders.test.ts`, `server/send-email.test.ts`.
- The sign-up form and the holding page say "We may ask you to confirm your identity later." (`signUp.waitlist.identityNote`, `waitlist.holding.identityNote`), and Settings › Ways to log in hides its age check line while `adults_only` is on (WAITLIST-2).
- Migrations `…_waitlist1_01_kinds.sql` and `…_waitlist1_02_waitlist.sql`. Tests: `supabase/tests/database/310-waitlist.test.sql`, `src/features/waitlist/api/waitlist.test.ts`, `src/features/auth/api/signUp.test.ts`, `e2e/waitlist-1.spec.ts`.

## The Writers' hub and Resources (G9a)

- Home for a signed-in member is `/` (user story 1.1, board A01): `WebsiteHomePage` shows `MemberHomePage` (loaded only for members) instead of the website home page, at the same address. The logo, the Home link and the footer's brand link ask `useHomeAddress()`, which gives `/` for everyone. A visitor who opens `/hub` signed out sees a log-in line.
- `MemberHomePage` (board A01 of the website new look, NEWLOOK-3a; story 1.1) is two columns from 1200 px, a 400 px side column 48 px from the main one. Main: `HomeGreeting` ("Good evening, Lia." from `lib/greeting.ts`, and how many readers answered from `lib/heroActivity.ts`), the invitations, `HomeNewChapter` (the sky block: `useLibraryOverview()`'s first story, "New chapter from inkwolf" in words when `places[slug].hasNewChapter`, the thread line, and the page's one raspberry button "Finish chapter 14" or "Start chapter 15" to `continueAddress`), `HomeSaying` (two recent comments from `useNotifications()`, `notificationText`), `HomeSinceLastVisit` (comments, followers, the newest chapter), `HubFollowingRow`, `BecauseYouReadShelf`, the wide banner (`PageAdSlot pageKey="home" position={1}`, slot `home_wide`) and `HomeShelves` (Trending with its genre chips, Completed). Side: `HomeWritingCard` (yellow `--card-yellow`; `useDiscoverCards()`'s draft and "Also in drafts" from `useMyStories()`), `HomeSideContinue` (96 px covers), the side box (`position={2}`, slot `home_side`), `HomeHubCard` (`useHubPrompts()` and the contest closing soonest from `useHubContests()`) and `HomeTalk` (`useNewForYou()`). The coloured cards take `--card-sky`, `--card-yellow` and `--on-card` from `src/styles/tokens.css`.
- The Writers' hub is `/hub` (`WritersHubPage`, user story 1.3; NEWLOOK-3c, board A03 of the website new look). Main column: the header, `HubPrompt`, `HubContests` (the lead contest and the other open ones, both from `useHubContests()`, their words from `lib/contestFacts.ts`), the wide advert under 1200 px (`PageAdSlot pageKey="hub" position={2}`, slot `hub_wide`), `HubPath`, `HubGuideRows` (four guide cards picked for the hub, GUIDES-5), `HubSessions` and `HubCalls`. Side column: Home's writing card (`HomeWritingCard`), `HubWordsThisMonth`, `HubWeek`, `HubMonth`, `HubSpotlight`, `HubTools` and the side-box advert from 1200 px (`PageAdSlot pageKey="hub"`, slot `hub_side`). Most lists are `HubRows`: a title link, a meta line, an optional icon and button under hairlines.
- The contest card's cover and entry count (GAPS-12a): `writers_hub_contests()` also answers `entry_count` (entries with status `valid`, a number only) and `cover`, the first picture of the contest's live landing page as `picture_state_json`, with its alt text in both languages. `api/hubContests.ts` turns the cover into a signed address through `pictureViewsFromJson()`, so a picture still being checked is never drawn. Tests: `317-writers-hub.test.sql`, `e2e/writers-hub.spec.ts`.
- "This week" on the hub (GAPS-12b): `HubWeek` → `useHubWeek` → `api/hubWeek.ts` → `my_week_numbers()` (migration `gaps12b_my_week_numbers`). It counts the signed-in writer's own last 7 days: chapters posted (exact), reads, comments and new followers (null, shown as "fewer than 5", when they come from under 5 people, the dashboard's rule). No table or policy; tested in `333-my-week-numbers.test.sql`. NEWLOOK-3c (board A03) adds `paragraph_comments` (others' comments on a paragraph) and `followers_total` (everyone who follows), both under the same rule; tested in `477-hub-details.test.sql`.
- The prompt of the week (GAPS-12c): staff with the contests area write prompts at `/staff/hub` (`StaffHubPage` → `useStaffPrompts` → `admin_save_writing_prompt()` and `admin_delete_writing_prompt()`, each in the audit log; table `writing_prompts`, migration `gaps12c_writing_prompts`). The hub's `HubPrompt` reads the started ones through `hub_writing_prompts()` (S1-E11-104, below). "Write from this prompt" opens `/write/new?prompt=<ID>`: `PromptNote` shows the prompt and `useNewStoryForm` calls `start_story_from_prompt()` after `create_story()`, which sets `stories.writing_prompt_id`. Tested in `334-writing-prompts.test.sql` and `e2e/writing-prompts.spec.ts`.
- Prompts in every language, and campaign prompts (S1-E11-104): `writing_prompts` holds English (needed), Romanian and the other languages (`other_words`, by code), and a kind. A `weekly` prompt runs 7 days from `starts_on`. A `campaign` prompt runs from `starts_on` to `ends_on`, may name its page (`campaign_slug`, `/c/<slug>`) and never shares a day with another campaign (an exclusion constraint). `useHubPrompts()` asks `hub_writing_prompts()` in the page's language and gives `prompts` (weekly) and `campaign` apart; `words_language` says which language the words are in, for the `lang` attribute. Its second argument adds one prompt by ID, for a link to an older one. `tag_names` holds the prompt's short name in each language (S1-E11-105). `HubCampaignPrompt` shows the campaign on the hub only. `writers_hub_prompts()` stays as it was for the apps: weekly prompts, Romanian and English. Staff see two lists at `/staff/hub` (`PromptsSection kind="weekly"` and `kind="campaign"`) with one form: English, a second language from a drop-down (`PromptLanguageFields`) and the days (`PromptDayFields`). Tested in `687-prompt-languages-and-campaigns.test.sql`. The words of the 26 weekly prompts from 4 January to 28 June 2027 come from the migration `…101548_s1_e11_104_weekly_prompt_words.sql` (test 691), which leaves a week out when staff already planned one near it.
- The prompt's tag and the stories of a prompt (S1-E11-105): "Write from this prompt" ties a story to its prompt (`stories.writing_prompt_id`, set by `start_story_from_prompt()`), and the story carries the prompt's short name (`writing_prompts.tag_names`) as a tag. The tag travels with `get_story_page()` (`writing_prompt`), and `StoryTagChips` draws it: a link to `/prompts/earlier#<ID>`, the page of every weekly and campaign prompt, or to the page of a prompt of the library (S1-E11-129), for members and visitors (S1-E11-107). `/hub?prompt=<ID>` still opens the hub on one prompt (`promptIdFrom()` → `useHubPrompts(linkedPromptId)`), and `PromptStories` → `usePromptStories` → `prompt_stories()` shows its stories in one row. Which stories a reader may see is decided once, in `prompt_story_ids()`, which asks `listed_story_ids()`; every new list of a prompt's stories must call it. The writer takes the tag off in Story settings (`StoryPromptField` → `my_story_prompt()`, `leave_story_prompt()`), and `PromptNotSavedNotice` says so when a new story could not keep its prompt. Migration `s1_e11_105_prompt_tag_and_stories`; tests 688 and `e2e/writing-prompts.spec.ts`.
- The page of every weekly and campaign prompt, `/prompts/earlier` (S1-E11-107; at `/prompts` until S1-E11-129 put the library there; `/ro/prompts/earlier` and so on, open to visitors): `PromptsPage` → `usePromptsPage` → `prompts_page(wanted_language)`, which answers every started prompt, the running weekly one first, with its words, days, number of stories and up to 20 stories. The same `prompt_story_ids()` decides which stories a reader may see; a prompt still to come never leaves the database. `PromptSection` draws one prompt: its words, "Write from this prompt" (`PromptWriteLink`; a visitor joins or logs in first and comes back to it, `promptWritePath()`), the campaign's days and page, and its stories in a `Shelf`, or an invitation instead of "0". Its anchor is the prompt's ID, so the story tag and the hub's "View more" open the page on one prompt (`promptPlacePath()`). For search engines `functions/prompts/[[path]].ts` → `handleAppPage()` writes the title and description in the page's language, `sitemap_entries()` lists the address, and `server/start-data.ts` sends the answer along with the page. Migration `s1_e11_107_prompts_page`; tests 689 and `e2e/prompts-page.spec.ts`.
- The prompts in the apps (S1-E16-31): the Write tab and a prompt's tag in a story's Details open `AppRoute.Prompts` → `PromptsScreen` → `PromptsRepository` → the same `prompts_page()`. `PromptSection` draws one prompt. "Write from this prompt" opens the app's new-story window with the prompt's ID (S1-E16-35); a visitor joins first.
- Prompt picks (NEWLOOK-3c; board A03's "Last Sunday's shelf", Robert, 5 Dec 2026): `/staff/hub` › `PromptPicksSection` → `useStaffPromptPicks` → `admin_prompt_picks_state()` (the switch, the picks and up to 20 suggestions from one prompt, most likes first), `admin_set_prompt_picks()` (at most three, each from the prompt and open to everyone, logged as `prompt_picks.set`) and `admin_set_prompt_picks_shown()` (the `prompt_picks` flag). The hub's `HubPromptPicks` reads `hub_prompt_picks()`, the latest started prompt's picks this member may see (rating, blocks, country), null while off or empty. Table `prompt_picks` (staff only; members read through the function). Tested in `475-prompt-picks.test.sql`.
- Calls for submissions (GAPS-12d): staff with the contests area list outside calls at `/staff/hub` (`CallsSection` → `useStaffCalls` → `admin_save_submission_call()` and `admin_delete_submission_call()`, each in the audit log; table `submission_calls`, migration `gaps12d_submission_calls`, which accepts only an https link). The hub's `HubCalls` reads the open ones through `writers_hub_calls()`; a paid call reaches adults only (`age_band()`). Tested in `335-submission-calls.test.sql` and `e2e/submission-calls.spec.ts`.
- Writer of the week (GAPS-12e): staff with the contests area invite an adult writer at `/staff/hub` (`SpotlightsSection` → `useStaffSpotlights` → `admin_invite_writer_spotlight()` and `admin_delete_writer_spotlight()`, each in the audit log; table `writer_spotlights`, migration `gaps12e_writer_spotlights`). The writer answers on their own hub (`HubSpotlightInvitations` → `useMySpotlights` → `my_writer_spotlights()` and `answer_writer_spotlight()`, changeable until the 7 days end). `HubSpotlight` shows the agreed pick through `writers_hub_spotlight()`, which leaves it out for anyone the writer blocks or is blocked by and never returns the user ID. Tests: `336-writer-spotlights.test.sql` and `e2e/writer-of-the-week.spec.ts`. NEWLOOK-3c (board A03): the card also shows the writer's main category and how many live stories they have (`writer_live_works()`, internal) and a "Read the interview" link staff add in Staff › Hub (`SpotlightInterviewForm` → `admin_set_writer_spotlight_interview()`, an https link of at most 500 characters, logged as `writer_spotlight.interview`; column `writer_spotlights.interview_url`). The yellow writing card's "readers waiting" is `my_story_readers_waiting()` (`useReadersWaiting`): readers other than the writer who reached 95% of the last published chapter, shown as "fewer than 5" under 5. Tested in `477-hub-details.test.sql`.
- Contests and results (NEWLOOK-3c, board A03): the hub's Contests heading links to `/hub/contests` (`ContestsPage`): the contests open to this member (`useHubContests` → `writers_hub_contests()`), the competitions running in the member's own classes (`useMyClassContests` → `my_class_contests()`, also rows on the hub through `ClassContestItem`) and the published results (`useContestResults` → `contests_with_results()`, readable by visitors too, with the winner's pen name). Staff type a contest's sponsor in the contest editor (`contests.sponsor_name`, saved by `admin_save_contest()`); the hub writes "sponsored by …" or "<product> contest" (`organiserWords` in `lib/contestFacts.ts`). Tested in `478-contests-and-results.test.sql` and `e2e/writers-hub.spec.ts`.
- Writing days, the writing month and the milestones (GAPS-12f, redrawn in NEWLOOK-3c): a trigger on `chapters` (`count_writing_day()`) adds the change in a chapter's word count to the writer's row for the day in `writing_days`, only for the writer's own saves; words taken away come off again; days older than 400 are pruned. `HubWritingDays`, `HubMilestones` and Home's `HomeWritingWeek` → `useWritingDays` → `my_writing_days()` give the week Monday to Sunday against the member's target, the calendar month against their goal, the streak (from 18 and only by choice: `writing_run_of()` and `writing_run_length()`, two rest days a week, the last run once it ends) and the month's milestones (`writing_milestones_of()`). Settings › Reading › Writing days (`WritingDaysSettings` → `save_writing_habit()`) keeps the choices in `writing_habits`; staff switch the two boxes on Staff › Hub (`WritingDaysSection` → `admin_set_writing_feature_shown()`, flags `writing_days` and `writing_milestones`, and the reading goal's `reading_goal`). Private to the member. Migrations `gaps12f_writing_month` and `newlook_writing_days`; tests `337-writing-month.test.sql`, `476-writing-days.test.sql` and `e2e/writing-days.spec.ts`. `my_writing_month()` and `writing_streak()` stay in the database (tests 337 and 401), but no screen calls them any more.
- The reading goal (boards A01, C01 and C08; engagement idea 4, opt-in and private): the Library's "Only you see this" box (`ReadingGoalBox`, with `ReadingGoalForm` as the pop-over behind Set a goal and Change goal) and Home's This week (`HomeWritingWeek`) → `useReadingGoal` → `my_reading_goal()` give the goal and the stories that reached the Finished shelf this month (Romania time), of the goal's story form when it has one; `save_reading_goal()` keeps it in `reading_goals` or, with no number, deletes it. `ReadingGoalRing` draws the 56 px ring. Staff switch it on Staff › Hub with the writing days (`admin_set_writing_feature_shown()`, flag `reading_goal`). Migration `newlook_reading_goal`; tests `479-reading-goal.test.sql` and `e2e/reading-goal.spec.ts`.
- Learning path (GAPS-12g): seven days in `learning_path_steps`, shipped with draft text by migration `gaps12g_learning_path` and changed by staff at `/staff/hub` (`LearningPathSection` → `useStaffLearningPath` → `admin_save_learning_step()`, in the audit log). The hub's `HubPath` and the page at `/hub/path` (`LearningPathPage`) read them through `useLearningPath` → `writers_hub_learning_path()`, which adds the caller's own ticks from `learning_path_progress`; `mark_learning_step()` ticks a day or takes the tick off. Small rules (the next open day, the day in the address, a lesson's paragraphs) are in `lib/learningPath.ts`. Tests: `338-learning-path.test.sql` and `e2e/learning-path.spec.ts`.
- Live sessions (GAPS-12h): staff with the contests area list sessions at `/staff/hub` (`SessionsSection` → `useStaffSessions` → `admin_save_live_session()` and `admin_delete_live_session()`, both in the audit log). The hub's card (`HubSessions` → `useHubSessions` → `writers_hub_sessions()`) shows the next six that haven't started and that fit the member's age group (`rating_fits_band()`), with the start on the device's own clock (`lib/sessionTime.ts`). "Remind me" calls `set_live_session_reminder(session, wanted)`, which keeps one row per member and session in `live_session_reminders`. **The job:** `send_live_session_reminders()` runs every ten minutes (pg_cron `send-live-session-reminders`); in the hour before a start it calls `notify()` once per reminder with the kind `live_session_soon` (words in `notifications/lib/liveSessionSoonText.ts`, link `/hub#hub-sessions`), drops a reminder whose member is no longer old enough, and deletes reminders 30 days after their session. Moving a session to another time makes its sent reminders wait again; deleting it takes the waiting ones with it. Tests: `339-live-sessions.test.sql`, `e2e/live-sessions.spec.ts`.
- Reader comment on the home page (GAPS-13; S1-E5-13): an admin or the owner invites a reader at `/staff/featured` (`HomeCommentSection` → `useStaffHomeComments` → `admin_home_comment_candidates()`, `admin_home_comment_picks()`, `admin_invite_home_comment()`, `admin_delete_home_comment_pick()`, all logged). The reader gets a `home_comment_invited` notification (`homeCommentInvitedText.ts`) that leads to `HubHomeCommentInvitations` on `/hub` (`useHomeCommentInvitations` → `my_home_comment_invitations()` and `answer_home_comment_pick()`). The landing's `LandingPassagePanel` shows `HomeCommentCard` (`useHomeComment` → `home_comment_card()`); the one rule for what may be shown is `home_comment_can_show()`. Everything lives in `src/features/website/` (`api/homeComment.ts`, `components/HomeCommentWords.tsx` draws the words the same way on all three screens); table `home_comment_picks`; tests `340-home-comment.test.sql` and `e2e/home-comment.spec.ts`.
- Resources: `/resources` (`ResourcesPage`), from the avatar menu (`AccountMenu`). It links to the writers' rights page, lists every how-to guide and ends with More help.
- The guides and the rights page are CMS help pages (rule 4): keys `how-to-…` and `writers-rights`, in ro and en for the Romanian market. The migration publishes version 1 and admins edit them in Staff › Website › Help pages. Both pages read them through `useWebsiteContent('help_page', …)`, and each guide opens at `/help/<key>` (`HelpPageView`).
- A Help line that is no longer true gets a migration that swaps whole lines: `20270205101523_s1_e11_102_help_lines.sql` lists the old and the new line per page and language, and publishes a new version only where the old line still stands, so words that staff changed stay (S1-E11-102; test `682-help-lines-true-today.test.sql`).
- Migration `…_g9a_writers_hub.sql`. Tests: `supabase/tests/database/317-writers-hub.test.sql`, `src/features/hub/lib/hubDates.test.ts`, `src/features/hub/lib/howToGuides.test.ts`, `e2e/writers-hub.spec.ts`.

### App only stories (GAPS-15)

A writer turns on "App only" under "Who can read this story?" in the story's settings
(`src/features/writing/components/StoryWhoCanReadSection.tsx`, board D07); `updateMyStory()` saves
it last through
`set_my_story_app_only()` into `stories.is_app_only`. Nothing changes for readers until staff turn
the `app_only_stories` flag on (it waits for the apps): `story_app_only_applies()` is the one place
that checks both. Then `get_chapter()` sends no text to anyone but the writer and says `app_only`,
so `ChapterReaderPage` shows `AppOnlyNotice`; `get_shared_passage()` (and so link previews of
passages and pictures) answers nothing; `get_story_page()` and `story_card_json()` carry `app_only`
for the notice on the story page and the "In the app only" pill on cards
(`ListedStoryCard`, `StoryHero`). Tests: `supabase/tests/database/342-app-only.test.sql` and
`e2e/app-only.spec.ts`.

## Investor numbers (ANALYTICS-1a, S1-E15-04)

- Where it starts: `ActiveMinutesCounter` (src/features/analytics), drawn once in `AppLayout`. While someone is signed in, `useActiveMinutes()` calls `note_active_minute(is_reading)` when the app opens and then once a minute while the tab is visible and the person scrolled, pressed a key or touched in the last two minutes. `is_reading` is true on a chapter address (`lib/activeMinute.ts`).
- In the database: `note_active_minute()` keeps one row per member in `member_last_active` (only the last day and the last counted minute, overwritten) and adds to `daily_activity_totals` (members active today, minutes in the app, minutes reading; a second minute within 45 seconds is ignored). Staff, the classics account and test accounts aren't counted (`counts_for_metrics()`). `save_reading_position()` adds one to `chapter_finishes` the first time a reader reaches 95% of a chapter.
- At night: `compute_daily_metrics()` (pg_cron `count-daily-metrics`) now calls `compute_investor_metrics()`, which stores the day's totals in `daily_metrics` and, for yesterday only, the weekly and monthly active counts and rolling retention (`rolling_retention()`, empty under 5 new members). It also deletes last-day rows after 35 days.
- On screen: Staff › Metrics, `InvestorNumbersSection` → `useInvestorNumbers()` → `admin_investor_numbers()` (owner and admins in a staff session): `InvestorLatestCard`, `InvestorMonthCard` and two spreadsheets (`lib/investorCsv.ts`).
- Tests: `360-investor-numbers.test.sql`, `src/features/analytics/lib/activeMinute.test.ts`, `src/features/staff/lib/investorCsv.test.ts`, `e2e/investor-numbers.spec.ts`.

## Ranking place (ANALYTICS-1b, S1-E15-05)

- Where it starts: the story page's Ranked list (`StoryPage` → `RankBadges`) and the staff story page (`StaffStoryPage` → `StaffRankingPlace`). Both call `useRankingPlace(slug)` → `api/rankingPlace.ts` → `story_rank_place(story_slug)`.
- In the database: `story_rank_place()` checks the caller may see the story (rating, moderation, blocks; staff who may view stories always may), then counts the public, non-class-only stories in the same category with a higher `story_scores.score`. It answers `{place, category_slug}`, or null past `ranking_place_show_up_to` (100).
- The score: the hourly `compute_story_scores()` now adds `story_more_signals()`: follows (decayed like likes, the writer's own left out), finished chapters times their reading minutes (from `chapter_finishes`) and growth against the score stored 7 days ago, capped at doubling. The weights are settings (`ranking_weight_follows`, `ranking_weight_finishes`, `ranking_weight_growth`).
- Tests: `361-ranking-place.test.sql`, `src/features/reading/api/rankingPlace.test.ts`, `e2e/ranking-place.spec.ts`.

## Suggestions from reading (ANALYTICS-1c, S1-E15-06)

- Where it starts: the story page (`StoryPage` → `StorySuggestions`), the end of the latest chapter (`ChapterEnd` → `StorySuggestionsWhenNear`, which fetches the rows' file only when the end comes within about a screen, to keep the reader's script budget) and Discover (`DiscoverPage` → `BecauseYouReadShelf`, after the first shelf). Each row calls `useSuggestionRow(kind, slug)` → `api/suggestions.ts` → one database function, and `SuggestionShelf` draws it with "Why am I seeing this?".
- In the database: `more_by_writer(slug)` lists the other stories with the same byline the caller may see, most popular first (beside a classic, the same real author's classics by `classic_author_id`, because every classic shares the one classics account; beside a writer's own story, their other own stories, never a classic; BUGS, 26 Nov 2026); `stories_like_this(slug)` lists the stories in `story_pairs` for that story; `because_you_read()` picks the caller's latest finished story that has pairs and leaves out stories already in their library. Every row goes through `listed_stories('popular')`, so ratings, blocks, moderation and class spaces apply, and holds at most `suggestions_row_size` (12) stories.
- At night: `compute_story_pairs()` (pg_cron `compute-story-pairs`, 04:25) rebuilds `story_pairs` from the Finished shelf of live members whose switch is on, keeping a pair only when 5 or more readers (`metrics_minimum_group`) finished both. The table holds totals, never who.
- The switch: Settings › Privacy › "Suggestions from reading" (`ReadingSuggestionsSwitch` → `set_suggests_from_reading()`), stored in `profiles.suggests_from_reading`; null means the default from `suggests_from_reading_of()`: on for adults, off under 18.
- Tests: `362-suggestions.test.sql`, `src/features/suggestions/api/suggestions.test.ts`, `e2e/suggestions.spec.ts`.

## Custom staff roles (CMS-2a, S1-E11-33)

- Where it starts: `/staff/roles` → `StaffRolesPage` → `CustomRolesSection`, under the staff list. It lists the roles (`CustomRoleCard`, with `CustomRoleHolders` and an `AccountPicker` of its own) and opens `CustomRoleForm` with `CustomRoleAreaList` (one drop-down per area). All of it goes through `useCustomRoles` → `api/customRoles.ts`.
- In the database: `admin_custom_roles()` reads the roles and the areas the caller may give (`custom_role_assignable_areas()` and `custom_role_area_in_reach()`); `admin_save_custom_role()`, `admin_remove_custom_role()` and `admin_set_custom_role_holder()` change them, each checking the caller with `require_custom_role_staff()` and writing the audit log. `staff_may()`, `is_staff()` and `my_staff_areas()` count custom roles, so the side menu and every staff function follow them with no other change.
- The staff shell: `fetchStaffAccess()` also reads whether the person holds a custom role (`holdsCustomRole`), so someone with only a custom role gets the admin site with just its areas.
- Tests: `363-custom-staff-roles.test.sql`, `src/features/staff/api/customRoles.test.ts`, `e2e/staff-custom-roles.spec.ts` (axe for the page is in `e2e/staff-roles.spec.ts`).

## Easier page builder (CMS-2b, S1-E11-34)

- Where it starts: Staff › Page builder (`/staff/landing-pages` → `LandingPagesAdminPage`), shown to anyone holding the `landing_pages` area: the owner, admins, moderators and custom roles with it. The same editor (`LandingPagesTab`) is still a tab under Staff › Website for owners and admins.
- Adding a block: `AddBlockRow` groups the kinds by `landingBlockFamilies` (src/schemas/landingPages.ts) through `Select`'s `groups` (an `<optgroup>` each) and shows one line from `kindHints.<kind>` for the kind picked.
- The five new kinds: picture and text, cards (2 to 4), steps (2 to 6), quote and call to action. Cards and steps keep their entries in `ro.entries` and `en.entries` (`lib/entries.ts`, edited by `EntryItemsFields`); the call to action has one `link`, checked like the Rules link. Visitors see them through `BuilderBlocks.tsx`, chosen in `LandingBlockView` with `lib/builderKinds.ts`.
- In the database: `require_landing_page_staff()` checks `staff_may('landing_pages', 'act')` in every landing page function and the staff read policies; `landing_block_field_rules()`, `landing_block_extra_problems()` and `landing_picture_problems()` know the new kinds, so publishing refuses a missing quote, a wrong number of cards or a link that isn't one of our pages or https.
- Tests: `364-page-builder.test.sql`, `src/features/landing-pages/lib/entries.test.ts`, `e2e/page-builder.spec.ts`.

## Ready-made pages and copying (CMS-2c, S1-E11-35)

- Layouts: `NewLandingPageForm` offers Blank page or one of `landingLayoutNames` (`lib/layouts.ts`). `layoutContent()` builds the draft from `newBlock()` and the starter words under `layouts.<layout>.<block>.<field>` in the `landingPages` locale files, read in both languages with `i18n.getFixedT()`. `createLandingPage()` sends it to `admin_create_landing_page(new_slug, new_page_type, starting_content, layout_name)`, which logs the layout.
- Copy block: the Copy button on each block row (`BlockListRow`) calls `copyBlock()` in `lib/blocks.ts`, which deep-copies the block below itself; it is saved and published with the draft.
- Copy page: `CopyPageForm` under the editor calls `admin_copy_landing_page(source_page_id, new_slug)`, which makes a page of the same type with the source's saved draft (or newest version) as its draft and logs `landing_page.copied` with where it came from.
- Tests: `365-landing-layouts-copying.test.sql`, `src/features/landing-pages/lib/layouts.test.ts`, `e2e/landing-layouts.spec.ts`.

## The platform-wide break test (FINAL-3, added 11 Nov 2026)

`supabase/tests/database/376-platform-break-test.test.sql` sweeps the whole database in one go, as a visitor and as an ordinary member (the seed persona blocker), instead of one feature at a time:

- **Tables:** a visitor may read rows only from the tables named in the test (settings, markets, languages, categories, tags, forums, legal documents, safety contacts and the like). **A new table a visitor can read fails the test until its name is added there on purpose.** A member can't change or delete a row that isn't theirs in any table.
- **Staff functions:** every `admin_*`, `staff_*`, `moderator_*` and `owner_*` function is called with empty arguments. Each must refuse (`insufficient_privilege`) before it says anything about its target, so "no such report" can't be told from "not allowed". The four that answer without an error are named in the test and answer nothing. **A new staff function therefore checks who is asking as its first step**; `…_final3_break_test_permission_first.sql` moved that check to the top of four older functions.

## One story in several languages (TRANSLATE-1)

Robert, 16 Nov 2026: a classic can be read in translation with the translator named, a writer can write one story in two or more languages, a story opens in the language of the page and the reader can change it. Design: the handoff "Design: translations handoff" (canvas v133).

- **The model, with no new table.** Every language of a story is an *edition*, and an edition is an ordinary `stories` row with its own title, description, address and chapters. The first one is the *first edition*; a later one points at it through `stories.edition_of_story_id`. A chapter of a later edition points at the chapter it translates through `chapters.translation_of_chapter_id`. Because an edition is a story and a translation is a chapter, every existing rule (RLS, ratings, blocks, reports, moderation, export, deletion) already covers them.
- **Where it lives:** `supabase/migrations/…_translate1_01_story_editions.sql` (the header comment is the map).
- **Only the writer translates** (Robert, 12:20 UTC): `add_story_language()` is the only way in, and the trigger `stories_a_edition_rules` refuses an edition with another owner. The same trigger copies the settings every edition shares (rating, labels, category, cover, visibility, class only, comments) from the first edition on every save, and `stories_editions_follow_first` pushes a change to them. So a translation can never be rated lower or stay public after the story was made private. Tags follow through `story_tags_reach_editions`.
- **A translation is readable only while its original is:** one clause in `chapter_is_readable()` and `story_has_readable_chapter()`.
- **Which edition a reader gets:** `best_edition_id()` picks the page's language (`page_language()` reads the request's `Accept-Language` header, which the app sets to the interface language), then a language the reader reads (`profiles.reading_languages`), then the first edition. `listed_stories()` uses it to show a story once per list; `story_opening_edition()` gives the story page the same answer.
- **How one click travels ("Read in: English"):** story page or reader → `get_story_page()` / `get_chapter()` → `story_editions_json()` lists the editions (empty unless there are at least two: Robert, 12:23 UTC) with each edition's address for the same chapter → the reader lands on the same chapter number. A chapter the edition doesn't have yet answers `missing_translation` with the original to read instead.
- **Totals:** `story_like_total()` and step 3 of `compute_story_scores()` count the whole story across its languages (`story_family_ids()`).
- **The writer's side:** `story_languages()` (the Languages table), `story_translation_chapters()`, `start_chapter_translation()`, `chapter_translation_source()` (the original beside the translation). `create_chapter()` answers `is_translation` on a later edition; `publish_chapter()` and `schedule_chapter()` answer `original_not_published` until the original is out. `delete_my_story()` takes the editions with the story; on one edition it removes that language only.
- **Notifications:** `notify_chapter_published()` tells the story's followers (in any language) about a translated chapter, and not the writer's followers a second time.
- Tests: `382-story-editions.test.sql` (rules and the writer's actions), `383-story-editions-reading.test.sql` (reading), `384-story-editions-misuse.test.sql` (the break test).
- **The reader's screens (part 1b):** `src/lib/supabase.ts` sends the interface language as `Accept-Language` on every request (`fetchWithPageLanguage`). `src/features/reading/api/editions.ts` parses the editions; `components/ReadInSwitch.tsx` is the "Read in" control: on the story page (`StoryHero`) a "Read in" label beside a field with the language (`look="field"`, board B09, BOOKS B09), and a pill in the reader (`ChapterBar`) and the teaser (the last two through `LazyReadInSwitch.tsx`, so a story in one language never downloads it; its text is the `editions` namespace, `registerEditionsTranslations.ts`); `hooks/useOpeningEdition.ts` moves a reader to the edition `story_opening_edition()` picks, unless `lib/rememberedEdition.ts` holds a language they chose for this story (kept in this browser only); `components/AlsoInLine.tsx` ("Also in Français …" under the blurb), `ClassicEditions.tsx` ("Editions" on a classic) and `EditionFactRows.tsx` (the original language, the translator and the rights in the box of facts) show the languages since S1-E20-13, and `hooks/useRememberLanguage.ts` keeps the one a reader opens; `components/TranslationCredit.tsx` is "Translated from … by …"; `components/MissingTranslationNotice.tsx` is the reader's screen for a chapter the edition doesn't have yet (board B08, BOOKS B08): the original or the last translated chapter, and the remembered language stays as it was. Story cards show the language tags and the translator (`src/features/discovery/components/ListedStoryCard.tsx`). `src/lib/language-names.ts` names a language in its own language or inside a sentence.
- **Same chapter, same paragraph (BOOKS B07, user story 2.7; board B07):** in the reader a pick in `ReadInSwitch` sends the paragraph at the top of the screen (`lib/languageSwitchPlace.ts`, `firstBlockInView()`, ChapterText's `data-block` numbers) in the navigation's state, never the address. `ChapterReading` reads it back (`languageSwitchFrom()`) and loads `components/LanguageSwitchNote.tsx`: "You stay on chapter n. Your choice is remembered for this story." above the paper, and a scroll to that paragraph (or the last one before it in a shorter translation). Each row of the list is one line: a tick on the language on screen, its name, then "· Original" or "· Translated by …". Under 768 px the pill leaves the chapter bar for a row of its own under it, so the title stays readable.
- Tests for part 1b: `api/editions.test.ts`, `components/ReadInSwitch.test.tsx`, `components/ChapterReaderPage.test.tsx` (the notice), `lib/rememberedEdition.test.ts`, `src/lib/language-names.test.ts` and `e2e/story-languages.spec.ts`.
- **The writer's screens (part 1c), `src/features/story-languages/`:** "Languages" in Story settings opens `/write/s/<story>/languages` (`StoryLanguagesPage`: the table of languages and "Add a language" → `add_story_language()`). "Translate" opens that language's own page, `/write/s/<edition>/translate` (`TranslateChaptersPage`: the original's chapters with where each translation stands, the title and description in that language → `update_story_language()`, and "Remove this language" → `delete_my_story()` on the edition). "Translate" or "Continue" on a chapter → `start_chapter_translation()` → `/write/s/<edition>/translate/<chapter>` (`TranslationEditorPage`): the original and the translation as two whole papers side by side, kept at the same paragraph while either scrolls (`hooks/useScrollTogether.ts`, CALM-9 D09; phones get a "Translate on a bigger screen" card instead); "Save draft" → `save_chapter_draft()`, "Publish in English" → `publish_chapter()`, which answers `original_not_published` while the original is a draft. A paragraph left empty is saved as the original (`lib/paragraphs.ts`). The Write page lists the story once (`fetchMyStories()` leaves live later editions out). See the folder's README.
- Tests for part 1c: `src/features/story-languages/` (`api/storyLanguages.test.ts`, `lib/paragraphs.test.ts`, `components/LanguagesTable.test.tsx`) and `e2e/story-languages-writer.spec.ts`.
- **Classics in translation (part 1d):** `supabase/migrations/…_translate1_02_classic_editions.sql`. A classic's edition is a story of the classics account with `edition_of_story_id` set, and its own `classic_works` row (title, translator, `translation_rights`). `admin_save_classic_work()` takes `edition_of_story_id` for a new edition and `classic_edition_details()` fills the facts every edition shares (author, kind, category, rating) from the first edition. `admin_set_classic_chapters()` ties an edition's chapters to the original's in order. `admin_publish_classic()` refuses a translated text until staff chose why it may be shown (`translation_rights_missing`: a translation has its own copyright; public domain also needs the translator's year of death) and until the original is live (`original_not_published`). A licensed translation or one made for the platform is shown by agreement, so its translator's year of death doesn't count in `classic_work_json()`'s check. A translation under an open license (S1-E5-40: CC BY, CC BY-SA or CC0) has `translation_rights` `open_licence` and `translation_licence_url`; its name comes from that link (`open_licence_name()`), the table refuses a half credit, and the story page shows "Translated by … · License of the translation: … · Layout changed" (`ClassicCredit`, fed by `story_classic_author()`; the words are in `translationCredit.json`). It may be downloaded wherever its original is free, and the publisher's page of the file says which license the translation has (`rightsOfOpenTranslation`). `is_language_of_original()` says whether a text is a translation at all: "zh-TW" and "lzh" are Chinese, "pt-BR" is Portuguese. Test: `707-open-licence-translations.test.sql`.
- **How one click travels ("Add an edition"):** `/staff/classics` → "Editions" on a card (`ClassicEditionsPanel` → `ClassicEditionsTable`, `ClassicEditionForm`, `ClassicEditionTools`) → `useClassics().change({ kind: 'save' })` → `admin_save_classic_work()` → the list is read again and the new edition appears as a row in the same card (`ClassicsPage` draws one card per first edition). The reader's story page shows "Translated by …" and the "Rights" line in "About this edition" (`StoryLanguageNote`, from `story_edition_json()`).
- Tests for part 1d: `385-classic-editions.test.sql`, `386-classic-editions-misuse.test.sql` (the break test), `src/features/staff/api/classics.test.ts`, `src/features/staff/components/classics/ClassicEditionsTable.test.tsx` and `e2e/classic-editions.spec.ts`.

## The simplified design: foundations (CALM-1)

Robert approved the simplified design on 20 Nov 2026 (12:43 UTC). It keeps every page and feature and changes the look; it is built in bundles CALM-1 to CALM-9 from the handover doc linked in `design/README.md`. CALM-1 laid the foundations every later bundle builds on:

- **Where the design lives:** `design/boards/simplified/` (the nine boards) and `design/simplified-system/` (the rules, `tokens.json`, `components/bundle.css` and 21 components). Reference only: never import `bundle.css` or a `gh-` class; rebuild each piece with `src/styles/tokens.css`, Tailwind and `src/components/ui/`. `design/README.md` maps the design system's token names to the app's (`--surface-tint` is `--tint`, and so on).
- **Tokens (`src/styles/tokens.css`):** the main button is one flat colour (`--plum-from` and `--plum-to` both #48125D by day, Valentino #7F319A at night since 23 Nov 2026); `--thread` is the 2 px line for progress, the current tab, the unread row and the current chapter dot (each look's accent by day, white at night); the mesh tokens went with the flat themes bundle (23 Nov 2026); `--cover-edge` is the cover hairline's colour; `--radius-card` 16 px, `--radius-cover` 12 px and `--radius-field` 12 px. Since the flat themes bundle every theme's `--link` is its button colour with 15% black.
- **The background:** one flat colour, `--paper` on `<html>` (`src/styles/index.css`). The four-blob mesh that `body::before` drew here went with the flat themes bundle (Robert, 23 Nov 2026: no gradients).
- **Type styles:** `type-display`, `type-title`, `type-heading`, `type-subheading`, `type-body`, `type-label`, `type-label-small` (small buttons), `type-meta`, `type-kicker` and `type-reading` (Tailwind utilities in `index.css`), used by the redrawn pages from CALM-2 on. `--text-h1` to `--text-h4` stay until the sweep (CALM-9).
- **Covers:** `DrawnCover`, `StoryCoverArt` and the upload previews have 12 px corners (`rounded-cover`; the brand page's covers, 23 Nov 2026), the `cover-edge` hairline and no shadow.
- **Phones, never black at the top and bottom:** how it travels:

```
index.html: viewport-fit=cover, theme-color #f4f0ec (light phone) and #111113 (dark phone)
  → public/theme-init.js picks the theme, then sets both metas to it (and to --paper once the CSS has loaded)
  → React: useAccountAppearance → applyTheme / applyLook / applyHighContrast (src/lib/)
      → matchBrowserBarsToPage() (src/lib/browserBarColour.ts) → both metas = --paper on <html>,
        or on the staff frame ([data-area="staff"], its own beige) while a staff page is open
  → the staff area: StaffLayout draws StaffBrowserBars, which runs matchBrowserBarsToPage() when the
    frame appears and again when it goes, so the bars turn beige and back
body::before reaches the edges (100lvh); PhoneHeader, FocusHeader and StaffBar sit below the notch
(env(safe-area-inset-top)); the tab bar keeps env(safe-area-inset-bottom); the body keeps content clear
of a side notch when the phone is turned sideways (env(safe-area-inset-left) and -right)
```

- Tests: `scripts/token-contrast.test.ts` (the flat button, the thread, the flat page with no mesh, and text and links on every theme's page), `src/lib/browserBarColour.test.ts` (the bars follow every switch, the staff beige included), `src/features/staff/components/StaffBrowserBars.test.tsx`, `scripts/theme-init.test.ts` (the first-paint script gives both bars the right colour, and its colours and the metas in `index.html` match `--paper` in `tokens.css`, day and night) and `src/components/covers/DrawnCover.test.tsx`. The real-phone check (Safari on an iPhone, Chrome on Android, day and night) is by hand, before the pull request is marked ready.

## The trial: Report a bug and computers only (TRIAL-1)

Two switches for the invited-adults trial, both off until staff turn them on in Staff › Settings (migration `20270205100414_trial1_feedback_and_desktop.sql`; boards J30 to J33). The code lives in `src/features/trial/`.

- Report a bug (`trial_feedback`): `AppLayout` → `TrialFeedback` loads `MemberTrialFeedback` (which reads the flags) only once someone is signed in, and that loads `BugReportTab` only while the flag is on, so a visitor's first download carries almost none of it. The tab sits on the right edge, halfway down. It opens `BugReportPanel` (the shared `Sheet`), with `BugReportForm`: what it is (three chips), what happened, and Send. `useBugReport()` → `sendContactMessage()` → POST /api/contact with the topic `bug_report`, the kind and `currentPageContext()` (`lib/pageContext.ts`: the path without its query or hash, the browser as a name and version, the window and screen sizes). `server/contact.ts` (`messageForStaff()`) puts those details above the words, in the staff email and in the ticket; `submit_contact_ticket()` files it under Bug as "Bug report". Contact us offers the same panel as a "Report a bug" row under "Other ways to reach us" (`ContactBugRow`, bundle ABOUT-2), for a signed-in member while the flag is on.
- Computers only (`desktop_only`): `AppLayout` sits inside `DesktopOnlyGate`. On a touch-first device (`lib/touchFirstDevice.ts`: a finger as the main pointer and no mouse or trackpad, never the window's width) it loads `TouchDeviceGate`, which reads the flags; while the flag is on it shows `ComputerOnlyPage` ("For now, the test runs on a computer", Copy link) instead of the whole frame. `lib/openOnPhones.ts` keeps the Legal centre, Contact us, the report form, the email link's landing page, a new password and unsubscribe open. Staff pages have their own frame and stay open.

## Hiding a story in chosen countries (COUNTRY-1)

A writer (or staff, for a classic) hides a story in countries; readers connecting from there can't find or open it (migration `20270205100416_country1_hide_in_countries.sql`; boards D07, B11, S29). The shared screen parts live in `src/features/country-block/`.

Search engines (COUNTRY-2, Robert, 27 Nov 2026): the book page of a story hidden in some countries stays indexable and in the sitemap everywhere (`story_is_searchable()`, `sitemap_entries()` step 4); its chapters never are (step 5, and `isIndexable()` in `server/link-preview.ts`). A reader or crawler connecting from a hidden country still gets the book page (COUNTRY-3, Robert, 28 Nov 2026: `get_story_page()` answers with `unavailable_here`, and `StoryHeroActions` puts "Sorry, this book isn't available in your country" in place of the read button, with only Share left), but every chapter path (reader, teaser, a visitor's full classic chapter) goes through `reader_visible_story()` with the signed country and shows `UnavailableHereNotice` instead of the text. Keeping a book page off search engines altogether is a future premium feature.

How many: a story may be hidden in up to 250 countries (COUNTRY-4, migration `20270205101227_country4_hide_in_more_countries.sql`: the `stories_hidden_in_countries_are_codes` check and `clean_country_codes()`; 60 before), so a classic free only in one country, such as the US science fiction of the December classics, can hide everywhere else.

```
every Supabase request (src/lib/supabase.ts)
  │  src/lib/viewerCountry.ts: GET /api/signup-context every 20 minutes → the signed country token
  │  header X-Viewer-Country: v1.<country>.<seconds>.<signature>
  ▼
viewer_country()          the token's country (verified_country_token(), at most an hour old),
                          else the member's profiles.country_code, else null
story_hidden_here()       stories.hidden_in_countries holds that country; never for the writer
  ▲ used by reader_visible_story() (reader, chapter list, sharing), get_story_page(),
    listed_stories() (every shelf, See all, search, the Library), profile_story_cards(),
    featured_stories_now()
reader_open_story()       reader_visible_story(), and the country must be known when the story isn't
                          offered everywhere (S1-E5-51)
  ▲ used by get_chapter(), readable_chapter(), readable_chapter_for(), shareable_chapter(),
    classic_download(), cookbook_print()
```

- When a chapter comes back empty (S1-E5-51): the reader gets a fresh country (`freshViewerCountry()`, five seconds at most) and asks once more (`askAgainWithCountry()` in `src/features/reading/api/chapter.ts`, also for the early read). If no country came, `useCountryMissing()` → `story_needs_country()` and the page says "Try again". A shared passage's or picture's link preview has no reader, so it shows the passage only for a story open in every country. Tests: 734, `e2e/hide-in-countries.spec.ts`.
- Writer: Story settings › Where it shows (`StoryWhereItShowsSection` → `HiddenCountriesPicker`), saved after the other settings by `setMyStoryHiddenCountries()` → `set_my_story_hidden_countries()`.
- Staff: Classics › a classic's "Where it shows" (`ClassicCountriesPanel`) → `admin_set_classic_hidden_countries()`, logged as `classics.hidden_countries_changed`.
- Reader: when the story page or the reader gets nothing back, `useUnavailableHere()` → `story_unavailable_here()` says whether the country is the only reason, and `UnavailableHereNotice` (board B11) shows instead of "not available".
- Every edition of a story shares the list (`set_story_family_hidden_countries()`, and the insert trigger `stories_copy_hidden_countries` for a new edition).

### The followers line on the writer dashboard (CALM-7b)

- `/write` › "Followers over time": `FollowersChart` (a lined box with a 7 days, 30 days, 90 days or 12 months switch, 90 by default, and a Chart or Table switch, board D01) → `useFollowersLine` → `api/followersLine.ts` → `writer_followers_line(range_days)` (migration `calm7b_followers_line`).
- The function counts the signed-in writer's own current followers at the end of each day (7 and 30 days), week (90 days, weeks start on Monday) or month (365 days), on Romania's calendar, with "fewer than 5" (null) below five. No table or policy; tested in `394-followers-line.test.sql`. It replaces `writer_followers_by_week()` and the weekly bars.
- `FollowersLinePlot` draws the line (`lib/followersLineGeometry.ts`, dates from `lib/followersLabels.ts`); a pointer or the arrow keys, Home, End and Escape (`usePointPicker`) move the tooltip. The drawing is hidden from screen readers; `FollowersTable` gives them the same numbers.

### New story wizard and "Set in" (CALM-9, board D02)

- `/write/new` is five steps, one open at a time: `NewStoryPage` → `useNewStorySteps` (which section each step holds) → `StepWizard` (`src/components/ui/`, shared with later long forms such as the waitlist, H08). "Next" checks only the open step's answers (`checkFields()` in `useNewStoryForm`); Create checks them all and opens the first step with a mistake.
- Titles (TITLES-1): a story or chapter title holds up to 200 characters with spaces (`MAXIMUM_TITLE_LENGTH` in `src/schemas/story.ts`, `MAXIMUM_CHAPTER_TITLE_LENGTH` in `src/schemas/chapter.ts`; in the database `stories_title_length`, `chapters_draft_title_length`, `check_story_basics()`, `rename_chapter()` and `save_chapter_draft()`, migration 101042). Every title field stops at the limit through `maxLength` and only then shows the line `common:titleLimit`: TextInput fields through `useTitleLimitHint()` (`src/components/ui/titleLimit.ts`), the hand-drawn chapter editor and Rename fields through `TitleLimitLine`, a polite live region. Tests: `src/schemas/story.test.ts`, `chapter.test.ts`, `src/components/ui/TitleLimitLine.test.tsx`, pgTAP 111, 114 and 503.
- Since bundle 5 (story 5.2) every step is a box with Back beside Next (`goToPreviousStep` in `useStepWizard`), the page opens with `WritingBreadcrumb` (Writing / New story, shared with the other Write pages), and Create sits under the steps at every step (`NewStoryActionBar`): a press with steps unfinished names them ("Still to finish: …") and opens the first. The language is a `Select` (its closed languages are `isDisabled` options), and `NewStoryPreview` is one sticky box with a small cover.
- "Set in" (up to five countries) is its own column, `stories.set_in_countries`, saved by `set_my_story_set_in_countries()` after `create_story()` (`saveNewStoryExtras()`) and from story settings (`updateMyStory()`). The migration `…_calm9_d02_set_in_countries.sql` moved existing "set in <country>" tags into it.
- "Genres" (S1-E3-01, Robert, 26 Nov 2026): the bookshop genres (175 since S1-E3-26 and S1-E3-27 added Audio drama and Song lyrics; 173 since COOK-0 added Cookery, Crafts and making and Home and garden to nonfiction; 170 before; in fiction, young adult, children, poetry, drama and nonfiction groups) are rows of `genres` (migration `…_s1_e3_01_genres.sql`); a story keeps up to three in `stories.genre_slugs`. `GenrePickerField` (in `CategoryTagsSection`, before "Set in") → `useGenres` → `api/genres.ts` reads the table; while the field is empty its pop-up list offers the 14 most common genres (`suggestedGenres()`, counted by `story_list_genres()` through `useStoryListGenres`), and typing searches all of them (Robert, 29 Nov 2026); RLS (`genres_select_public`) hides an 18+ genre (erotica) from anyone younger through `rating_allows()`. Saving goes through `set_my_story_genres()` (from `saveNewStoryExtras()` and `updateMyStory()`), which refuses an 18+ genre on a story not rated 18+; the trigger `stories_keep_genres_within_rating` drops it if the rating is lowered later. Categories stay the few broad shelves.
- The See all panel's Genre drop-down (`GenreFilterSelect` → `useStoryListGenres` → `story_list_genres()`) lists only genres on stories this reader may see, and `browse_stories(genre_slug => …)` filters by one (`?genre=` in the address). Tests `420-genres` and `421-neutral-tags`.
- Tags are neutral words only: `…_s1_e3_01_neutral_tags.sql` took the "Set in <country>" tags off the suggested list and moved them from stories into "Set in", like CALM-9 did.

## Coming back to the same place (design books item 17)

- **One store for "where was I":** `src/lib/remembered/useRememberedPlace.ts` keeps one small place per kind and item (a story's address or a hint's name). Signed in, it lives in the account (`remembered_places`, written only through `remember_place()`; migration `20270205100434_books17_remembered_places.sql`) so every device opens it; the browser keeps a copy (`localPlaces.ts`) so a page can use it before the account answers. Signed out, the browser copy is all there is.
- **Language edition:** `ReadInSwitch` keeps the picked language (`story_edition`); `useOpeningEdition` opens it, the account's choice first.
- **Story Atlas section:** `AtlasFrame` keeps the open section (`atlas_section`, `hooks/useLastAtlasSection.ts`). Links into a story's Atlas from outside it use `atlasEntryAddress()` (`/plan/s/<slug>?resume`), and `StoryAtlasPage` moves `?resume` to that section; the menu's "At a glance" has no `?resume`, so it still opens At a glance.
- **Caret in Write:** `useRememberedCaret` keeps the caret's chapter and position a second after it stops (and at once on leaving the text), and puts it back, with the focus, when the same chapter opens again.
- Reading settings already follow the account (`reading_settings`, S1-E4-02). Visitors read only the teaser, which has no settings, so there is nothing to keep for them there.

## Show what is inside (design books item 16)

- **New chapter in the Library:** `my_library()` adds `has_new_chapter` to each shelf place (true when the story's `last_chapter_published_at` is after the place's `saved_at`; migration `20270205100433_books16_new_chapter_dot.sql`). `LibraryShelves` passes it to `StoryCard`, which draws a small dot on the cover, and adds "new chapter" to the meta line so the dot is never the only cue.
- **Saved at a glance in the editor:** `SaveWord` (`src/features/writing/components/`) shows the save in the editor's bar ("Chapter 16 · Saved · 240 words") and at the foot of the paper ("Saved at 14:02"), read from the same `useAutosave` state as `SaveStatus` ("Saving…", "Not saved yet. Trying again" and "Not saved" in the danger colour; board D05, user story 5.5). It is plain text; `SaveStatus` stays the live region.

## Healthy habits under 18 (design books S5)

- **Daily digest by default:** `email_delivery_for()` turns a kind that is Instant by default into a Daily digest for anyone under 18 (or whose age isn't known yet); a choice saved in Settings still wins, and required emails stay required.
- **Quiet hours for instant emails:** `queue_instant_email()` sets `send_after` from `instant_email_send_time()`, so an instant email to an under-18 made in their quiet hours (21:00 to 07:00 by default, the same hours as message emails) waits for the morning.
- **On the member's own clock (S1-E7-04):** `AppLayout` → `TimeZoneKeeper` → `useSaveTimeZone()` → `save_my_time_zone()` keeps the device's zone on `profiles.time_zone`, once per visit, only while the switch `member_time_zone` is on (off until the Privacy notice names the time zone). `person_time_zone()` picks the clock: the saved zone, else the main zone of the country, else Romania's; Romania's for everyone while the switch is off. `instant_email_send_time()`, `message_email_send_time()`, `queue_daily_digests()` (under 18 only) and `send_assignment_reminders()` use it. No staff function, log or statistic may read it; test `supabase/tests/database/630-member-time-zone.test.sql` lists the functions that do.
- **The verb agrees with the people named (S1-E18-20):** `peopleNamed()` in `src/features/notifications/lib/notificationText.ts` counts the people a row names (one name left is 1, whatever `actorCount` says) and passes it as `count`, so the `what.*` texts about people have `_one`, `_few` and `_other` forms ("a publicat", "au publicat"). In emails `takesManyForm()` in `server/notification-emails.ts` picks the `…Many` line, and `whoManyFew` or `whoMany` says "3 persoane" or "21 de persoane". A new kind about people needs these forms too.
- **A rest day keeps the streak:** `writing_streak()` counts days with words and lets one day without words a week pass; `my_writing_month()` reads its `streak_days` from it, so the Writers' hub streak shows it. Today never breaks it.
- **Follow at the end:** after the last chapter, `WhatNext` says what happens now and About this story (`ChapterEndAbout`) offers Follow for the writer (board B06, story 2.6), tested in `e2e/last-chapter.spec.ts`. Tests for the rest: `supabase/tests/database/401-under-18-defaults.test.sql`.

## Footnotes (BOOKS-D05b)

- How a footnote is stored: an inline link to "footnote:" whose words are the note, where its number sits: `painted green[The lifts are painted every spring.](footnote:) again`. Numbers are never stored (they are the notes' order), so a note moves with its sentence, the teaser's whole paragraphs never split a number from its note, and translations keep each note in its paragraph. The rules live in `src/lib/chapter-footnotes.ts` (`footnotesIn()`, `takeFootnotes()`, `MAXIMUM_FOOTNOTE_LENGTH` 600), the draft schema refuses a longer note (`src/schemas/chapter.ts`), and `count_words()` leaves notes out (`supabase/migrations/…_books_d05b_footnotes.sql`), so the words, reading time and the writing month don't count them.
- The writer's side (board D13): the toolbar's "fn" or Ctrl+Alt+F → `useFootnoteEditing` (`src/features/writing/hooks/`) → `insertChapterFootnote()` puts a `chapterFootnote` node (`lib/chapterFootnoteNode.ts`, drawn by `ChapterFootnoteNodeView`) at the caret → `FootnoteNotePanel` opens its box (under the number from 1024 px, above the floating bar below that) → each change is written into the node → `chapterMarkdown.ts` saves it as the link above. `EditorFootnoteList` lists the notes under the text with Edit, and `EditorPaper`'s foot says "notes not counted".
- The reader's side (board B15): `ChapterText` keeps the "footnote:" address, `lib/numberFootnotes.ts` numbers the links in order, and the link drawer draws `FootnoteMarker` (the number as a button; its note in a box from 768 px, in `ReaderSheet` below) → `ChapterFootnoteList` lists the notes under the text with Back links to the numbers.
- Exports: Word turns notes into real Word footnotes (`chapterTextToWord.ts`, `wordFootnoteCollector()`), the PDF raises the number and lists the notes under the chapter (`chapterTextToPdf.ts`), and the EPUB links each number to an endnote that links back (`chapterTextToXhtml.ts`).
- Tests: `supabase/tests/database/416-chapter-footnotes.test.sql`, `src/lib/chapter-footnotes.test.ts`, `src/features/writing/lib/chapterMarkdown.test.ts`, `src/schemas/chapter.test.ts`, `src/features/reading/components/ChapterText.test.tsx`, the Word, PDF and EPUB tests in `src/lib/`, `e2e/footnotes.spec.ts`.

## One premium check and the free limits (PREMIUM-1)

- One question for every premium feature: `can_use_premium(feature)` (`supabase/migrations/…_premium1_premium_check.sql`) answers for the signed-in writer and one of a fixed list (`atlas_series`, `atlas_pdf`, `story_stats_deep`, `atlas_unlimited`); any other name is refused. It is true while the setting `premium_open_to_all` is on (until payments exist) or when `is_premium_writer()` is true (false until payments). `my_premium()` returns the same answers in one call for the screen.
- The screen side lives in `src/features/premium/` (see its README): `usePremium(feature)` and `useMyPremium()` read `my_premium()` through TanStack Query, and `PremiumNote` stands in for a premium feature once premium closes. While premium is open to all no member page names a plan: the "Free while we test" notice, the counts against the free limits and Story stats' "comes with premium" notes went in V87 (Robert, 12 Dec 2026); plan details live only in Settings › Plan, `/c/plans` and Help. `can_use_premium('library_unlimited')` lifts the bookshelves' limit the same way (V86, `…_v86_library_no_limits.sql`).
- The free plan's limits (setting `premium_free_limits`: 5 characters, 30 Story world entries, 10 ideas, 3 groups of details, 3 acts) are checked inside the add functions with `free_limit_reached()`, after an advisory lock on the story so two adds at once can't both slip past. A refused add raises `check_violation` with the hint `free_limit`; `checkedAnswer()` keeps the hint, so `NewCharacterButton`, `BibleContents`, `IdeaQuickAdd`, `AddActForm` and the detail forms (`AddFormMessage`) show `FreeLimitRefusal`. Nothing above a list counts it against the limit (V87).
- Tests: `supabase/tests/database/441-premium-check.test.sql` (open to all, premium closed, kept items still editable, a premium writer), `322-character-details` and `323-plan-acts` (a 13th group and act now save).

## Open sign-up and the first members' Pro (OPEN-SIGNUP)

- Robert, 2 Dec 2026: sign-up is open (no invitation needed), whoever joins through an invite link gets Pro for 24 months, and everyone else who joins by 31 Jan 2027 gets Pro for 12 months (S1-E2-33: both start on the day plans open). Pro is every premium feature, with non-personalised ads still shown; there are no payments yet.
- `supabase/migrations/…_open_signup_pro.sql` switches `invite_only` and `waitlist` off (`adults_only` stays on), adds `profiles.pro_until` and `profiles.pro_reason` (read only by the member, `profiles_select_own`; written only by functions) and the settings `pro_months_invite_link`, `pro_months_early_member` and `pro_early_member_until`.
- Sign-up: `create_profile_from_sign_up()` step 5 still uses a code from `/join/<code>`: while sign-up is open, `use_sign_up_invite_if_working()` uses a working invite or class code and quietly ignores one that ended (or whose last place someone took a moment ago). Step 5b, `grant_sign_up_pro()`, reads the new account's `invite.redeemed` audit row to pick 24 or 12 months. The members who joined before the migration got the same, counted from the day they joined.
- When free Pro starts and ends (S1-E2-33, `supabase/migrations/20270205101608_…`): the setting `plans_open_at` is empty (JSON null) until plans open, and staff can't fill it; a release does, together with the payment terms. `plans_open_since()` reads it, and `free_pro_end()` gives null until then and afterwards the later of `profiles.pro_until` (the day of joining plus the months, the earliest end a member was promised) and the opening day plus the months. `has_pro()` and `my_premium()` ask it, so Settings › Plan says "starts when plans open" and shows a date only afterwards. Terms 1.2, section 12, says the same. Test: `708-free-pro-starts-when-plans-open.test.sql`.
- Premium: `has_pro()` answers `is_premium_writer()`, so `can_use_premium()` and the free limits follow Pro once `premium_open_to_all` is turned off. `is_premium_reader()` (ad-free) stays false: Pro keeps the ads. `my_premium()` adds `proUntil` and `proReason`.
- Screens: `useInviteAndMarket` always reads the code; with sign-up open a dead code is dropped and `SignUpCardFlow` says it isn't needed. `ClassJoinActions` always offers "Create an account with this code".
- Tests: `supabase/tests/database/461-open-signup-pro.test.sql`; the invite-only and waiting-list tests switch their flag on for themselves.

## A writer's series (PREMIUM-2a)

- Tables: `story_series` (a writer's series: name up to 120 characters, its own address, whether readers see its page) and `story_series_stories` (which of the writer's stories are in it, in order; a story is in one series at most). Both are in `supabase/migrations/…_premium2a_02_series.sql`, with `story_series` reportable (`reportable_type` 'story_series') and both in Download my data and Delete my account.
- The writer's side: `/plan` has "Make a series" (`MakeSeriesDialog`, a 640 px centred `Sheet` with `isWide`, → `MakeSeriesForm`, board E39; `SeriesStoryPicker` lists the stories between hairlines with each plan's status and what is out from `my_story_plans()`), which reads `series_suggestions()` (old plans' `story_plans.series_name`, shared by two or more stories) and calls `create_series()`. `/plan/series/:seriesSlug` is `SeriesAtlasPage` (board E40; since NEWLOOK-8b in `SeriesAtlasFrame`, the Atlas frame with the series selected and "Shared by the series" in the left column, `SeriesAtlasSide` at the right and `SeriesSharedCards` under the books from `series_atlas()`'s `shared`, counted by `series_shared_json()` since the 8b database part, migration 20270205101019): `series_atlas()`, Earlier and Later (`move_series_book()`), Add a story (`add_series_story()`) and Series settings (`rename_series()`, `set_series_on_reader_page()`, `remove_series_story()`, `delete_series()`). The calls live in `src/features/atlas/api/series.ts` and `hooks/useSeries.ts`; the order of ticked books on the dialog is `lib/seriesOrder.ts`.
- Premium: making a series and adding a book check `can_use_premium('atlas_series')` (PREMIUM-1); after a downgrade the series stays and its settings still work.
- The reader's side: `/series/:seriesSlug` is `PublicSeriesPage` (board B20) → `public_series()`, which lists only the books this reader may see (`series_listed_book()`: readable, public, allowed for their age, not by someone blocked), so a reader of 15 never sees a 16+ book there. A story page shows "Book 2 of …" through `StorySeriesLine` → `story_series_line()`.
- Choosing what a joining book brings is PREMIUM-2c, and what readers see of a series (Follow the series, Share, "In every book", the Atlas labels) is PREMIUM-2d; both have their own sections below.
- Tests: `supabase/tests/database/442-series.test.sql`, `src/features/atlas/lib/seriesOrder.test.ts`, `e2e/atlas-series.spec.ts`.

## Series items shared by the books (PREMIUM-2b)

- Where an item lives: characters, relationships, Story world entries and ideas keep `story_id` as their home book and get a nullable `series_id` (`supabase/migrations/…_premium2b_series_items.sql`). A relationship is a series one when both its people are; a series idea shows in every book.
- Which books use a series item: `story_series_item_uses` (one row per book and item), which also holds what differs per book: first appearance, "show from" chapter and map place. Owner-read RLS only; every write goes through functions.
- Reading as one book sees it: `book_characters()`, `book_relationships()`, `book_bible_entries()`, `book_bible_sections()` and `book_ideas()` return the book's own rows plus the series rows it uses, with the per-book details laid on top. `story_cast()`, `story_bible()`, `story_ideas()`, the public plan, search, links and the Atlas download read through them, and add `series`, `from_series` and `shared_with`.
- Changes: `move_plan_item_to_series()` (Move into the series), `use_series_item()` (Add from the series) and `series_items_to_add()`; both writes check `can_use_premium('atlas_series')`. The per-book writes (`update_story_character`, `set_plan_item_show_from`, `set_character_map_position`, `character_appearances`, `character_mentions`) take `in_story_slug`.
- Leaving or deleting a series: `remove_series_story()` and `delete_series()` call `release_series_book()`, which gives a leaving book its own copy of every series item it used and moves items whose home book leaves to the next book, so no book loses anything.
- Screens (board E42): `SeriesItemLabel` ("From the series" or "This book only") on Characters, Relationships, Story world and Ideas; `SeriesListTools` (the filter and count line, `lib/seriesFilter.ts`); `AddFromSeriesDialog`; `SeriesShareLine` ("Shared with 2 books" or Move into the series); the side menu's Series link and the story picker's "(series)" options. Hooks in `hooks/useSeriesItems.ts`, calls in `api/seriesItems.ts`. A whole-series Atlas PDF prints each series item once (`lib/atlasPdfPlan.ts`). Since NEWLOOK-8b the label is bold words at the row's right, the count line sits beside the filter and `SeriesListNote` closes each list with what a series item means for the book and its readers.
- Tests: `supabase/tests/database/445-series-atlas.test.sql`, `src/features/atlas/lib/seriesFilter.test.ts`, `src/features/atlas/lib/atlasPdfPlan.test.ts`, `e2e/atlas-series-items.spec.ts`.

## A book joins a series (PREMIUM-2c)

- Where it starts: Next in Make a series (`MakeSeriesForm`) opens "What <book> brings" for each chosen book in turn (`/plan/series/<series>/add/<book>?next=<the others>`), and Add a story on the series Atlas (`SeriesAtlasPage`) opens it for the story just added. The page is `SeriesJoinPage` (board E41); a book with nothing of its own goes straight on (`lib/seriesJoin.ts`).
- What it shows: same-name pairs first (`SeriesJoinPairCard`: the series one and the book's one side by side, `SeriesJoinSide`), with Merge into one (a pick per differing line, `SeriesJoinMergePicks`), Keep both (the book's one becomes "<name> (book N)") or Use the series one here (the book's lines are kept as an idea). Then `SeriesJoinOthers`: Move into the series or Keep in the book per item, Move every item and Keep every item; characters and places move by default, ideas stay. Nothing changes until Add to the series (`SeriesJoinForm`). Since NEWLOOK-8b the page sits in the book's `AtlasFrame` (no section open; the series' lilac box in the left column), the two sides are white cards whose differing values say "Differs", and the three choices are bordered cards that are the labels of real radio buttons (board E41).
- How one click travels: `hooks/useSeriesJoin.ts` → `api/seriesJoin.ts` → `series_join_choices()` and `apply_series_join()` (`supabase/migrations/…_premium2c_book_joins.sql`). The second applies every choice in one transaction: merge, rename or replace each pair (`join_same_name_choice()`; the book then uses the series item and its relationships and chapter plans name it), then `move_plan_item_to_series()` for the items moved. Moving or merging checks premium; Keep both and Keep in the book don't. The "(book N)" name and the idea's text are written by the screen in the writer's language.
- Tests: `supabase/tests/database/446-series-join.test.sql`, `src/features/atlas/lib/seriesJoin.test.ts`, `e2e/atlas-series-join.spec.ts`.

## What readers see of a series (PREMIUM-2d)

- The series page (`PublicSeriesPage`, `/series/<series>`): Follow the series (`FollowButton` with a `series` target → `follow_series()` and `series_follow_state()`, saved in `follows_series`; only the follower reads their rows, nobody sees a count), Share (`SeriesShareButton`: the page's link, Copy link and the device's share menu) and Report. Since NEWLOOK-5b (board B20) the page is built like the story page: `PublicSeriesHero` (two covers, the facts, the name, `SeriesHeroActions` with the one main button that `seriesNextStep()` in `lib/seriesFacts.ts` points at the right book, and the reader's thread), then three columns: `SeriesAtGlance` (numbers, Share, Report, Block), `PublicSeriesBook` per book (its thread and a small "Story page") and "In every book"; `useSeriesLibraryStates` reads each book's library state with the same query key as `useStoryLibraryState`, so the cache is shared. "More by" is `StorySuggestions` with `isMoreByOnly`. "In every book" (`SeriesInEveryBook`) lists the series characters every listed book uses, from `public_series()` → `series_shared_characters()`, which keeps the reader's own rules (no private or hidden characters, nothing past the chapter they reached), and "See the cast and places" opens the first book's Atlas whose characters are public.
- The reader's Atlas: `public_plan_json()` now gives each character and Story world entry `from_series` and the book's `series` (`reader_series_of()`), and `ReaderSeriesLabel` writes "From the series · <name>" on the cards, rows and item pages (a link to the series on an item's own page).
- Notifications: a book added to a series (`story_series_stories` insert) tells the series' followers with the kind `series_new_book` (`notify_series_new_book()`), only when the book is public, readable and its rating suits the follower's age (`rating_fits_band()`, rule 18). Series followers also hear about new chapters (`new_chapter_audience()`, age-filtered the same way). It sits under Stories, its email follows the New chapters choice, and its words are `seriesNewBook` in `notifications.json` and `email.json`.
- Tests: `supabase/tests/database/447-follow-series.test.sql`, `src/features/notifications/lib/notificationText.test.ts`, `server/notification-emails.test.ts`, `e2e/series-follow.spec.ts`.

## Download the Atlas (PREMIUM-3)

- Where it starts: "Download" at the top of At a glance (`AtlasTopBar` → `AtlasDownloadButton`) opens `AtlasDownloadDialog` (board E43). A free writer once premium closes sees the Premium note instead (`usePremium('atlas_pdf')`, board E44); while premium is open to everyone the form names no plan (V87).
- The form (`AtlasDownloadForm`): This book or Whole series (`AtlasDownloadScope`, only for a story in a series), the parts (`AtlasDownloadParts`), Pictures and Private notes (`AtlasDownloadSwitches`), the file's name, then Download PDF. Since NEWLOOK-8b the dialog is 640 px wide, This book and Whole series are bordered cards (`AtlasChoiceCard`, shared with "What <book> brings"), the parts sit in two columns and Download PDF carries the download icon beside a quiet Cancel (board E43).
- How one click travels: `hooks/useAtlasDownload.ts` → `lib/makeAtlasPdf.ts` → `api/atlasDownload.ts` → `atlas_download()` (owner only, premium `atlas_pdf`, the rows of one story or every book of its series in order, no user IDs; `supabase/migrations/…_premium3_atlas_download.sql`). Back in the browser, `lib/atlasPdfPlan.ts` picks the parts and leaves out "Only me" items when Private notes is off, the pictures that passed the picture check are loaded (others show initials), and `src/lib/pdf/planToPdf.ts` (pdfmake, loaded only then) makes the file, saved on the device as "<title> Atlas <date>.pdf". Nothing is uploaded or kept.
- The plan's words and parts are Download my data's own (`src/features/data-export/lib/planForWord.ts`: `storyRowsFrom()`, `planPartsOf()`), so both files read alike; Download my data keeps the plan file for everyone.
- The file's name (S1-E17-37): `atlasPdfFileName()` cuts a very long title through `src/lib/startOfFileName.ts`, at 200 bytes with "Atlas" and the date, because many systems save no file with a longer name. `classicFileName()` uses the same limit.
- Tests: `supabase/tests/database/443-atlas-download.test.sql`, `src/features/atlas/lib/atlasPdfPlan.test.ts`, `src/lib/pdf/storyToPdf.test.ts` (the Atlas PDF with ș and ț), `e2e/atlas-download.spec.ts`.

## The plan of a book of poems (NEWLOOK-8a-2)

- Where it starts: At a glance (`AtAGlance`) asks the story's category (`atlas_section_counts()` carries `category_slug` and the `areas` shown). A book of poems (board E38) draws `BookDetailsSection` (title, kind of poems, rating, writing status, the target in poems, lines or words), `BookPartsSection` (the acts, called parts, with their poems) and `NotesOverviewSection` (the Notes sections with their first notes), with `PlanStartsWithCard` and `SharedWithReadersCard` beside them; its hero shows `PoemNumbers` (lines written, poems out, drafts, scheduled).
- The side menu (`AtlasSectionNav`) shows only the plan's areas (`lib/planAreas.ts`: `isSectionShown()`) under their category's names (`hooks/useSectionName.ts`: Notes, Order of poems, Outline); `AddPlanAreasLink` adds the missing ones through `update_story_plan({added_areas})`.
- The database: `plan_areas()` picks the areas, `chapter_line_count()` counts a poem's lines, `story_plans.target_unit`, `poem_kind` and `added_areas` hold the choices; `make_story_plan()` and `make_bible_sections()` give a new book of poems 30 poems, three parts and five Notes sections.
- Tests: `supabase/tests/database/485-newlook-8a2-poetry-plan.test.sql`, `src/features/atlas/lib/planRowFacts.test.ts`.

## The Inbox (NEWLOOK-9a)

- `/inbox` (`src/features/inbox/components/InboxPage.tsx`) puts chats, message requests and notifications in one list beside a bordered panel (boards E11 to E13). Nothing new is stored: `hooks/useInbox.ts` reads the same `useConversations()` and `useNotifications()` that Messages and Notifications read, and `lib/inboxItems.ts` merges them newest first and counts them for the four filter buttons.
- The address carries the view: `?show=messages|notes|requests` picks the filter, `&chat=<username>` opens a chat in the panel (`InboxChatPanel`, which reuses Messages' `ChatBottom`, so `conversation_with()` still decides whether the field, a request's buttons or the line saying why shows), `&note=<id>` opens a note on a chapter (`InboxNotePanel`, whose reply goes through `post_comment()` with `reply_to`, into the chapter's notes).
- A request is answered on its row (`hooks/useRequestAnswer.ts`): Accept, or Decline (the database's delete; the sender isn't told); Block opens Messages' `ChatBlockDialog`.
- Part 2 put one Inbox button in the top bar and the phone header (`InboxHeaderLink`, board A01): a quiet button with one raspberry count of chats with new messages plus unread notes, its name saying the same ("Inbox, 3 new"); it replaced the Messages icon and the bell. e2e: `e2e/support/inboxButton.ts`.
- Part 3 drew what only the old pages held into the Inbox, from boards E14 to E17 (approved by Robert, 10 Dec 2026, 22:07 UTC): New chat as a dialog (`?dialog=new-chat`, `InboxNewChatDialog`), Inbox settings in the panel (`?panel=settings`, `InboxSettingsPanel`: who can message, messages from adults, and the emails), More with Delete chat on an open chat (`InboxChatMoreMenu`, `DeleteChatDialog`) and a decision about a post in the panel with its reasons and "Ask for another look" (`InboxDecisionPanel`, the AppealForm from `src/features/statements/`). Then `/messages`, `/messages/:handle` and `/notifications` forward into the Inbox (`ForwardToInbox`, keeping `?share=`), and the old pages and their parts were deleted.
- In the apps (S1-E16-23): `ui/inbox/` in `apps/kotlin/shared/ui`. `InboxScreen` has the two tabs, `NotificationsPage` and `ChatsPage`; `RequestsScreen`, `ChatScreen` and `NewChatWindow` are the rest. They call the same functions as the website through `InboxRepository`. `noteText()` is the port of `notificationText.ts` (change the website first), `chatFoot()` picks the line at a chat's foot from `conversation_with()`, and `routeForSitePath()` opens a note's page in the app, or on the website when the app has no such page. `TeamMessageScreen` shows a message from the team (`/inbox?note=<ID>`, S1-E16-69): its words stand on that page only, never in the row, a log or the phone's storage. Tests: `androidApp/src/test/.../inbox/` and `navigation/SitePathTest.kt`; pictures: `inboxShots()`.
- Forums and spaces in the apps (S1-E16-24): `ui/forums/` and `ui/spaces/` in `apps/kotlin/shared/ui`. Home's Together row opens `TogetherScreen` (new for you, forums, spaces); `ForumScreen` and `SpaceScreen` share the thread list (`ThreadList.kt`), `ThreadScreen` has the posts and the reply field, `NewThreadWindow` starts a thread and keeps the draft on the phone. `ForumRepository` and `SpaceRepository` call the same functions as the website, and the database keeps every rule; `forumProblemFor()` and `spaceEntry()` turn a refusal into plain words or a way in. `PostText` draws a post's Markdown. Making and running a space, and classes, open on the website. Tests: `androidApp/src/test/.../forums/` and `spaces/`.
- Comments on a chapter in the apps (S1-E16-36): `ui/comments/` in `apps/kotlin/shared/ui`. The chip at a chapter's end (`CommentsChip`) and links to one comment (`#comment-<id>`, `SitePath.kt`) open `CommentsScreen`; `CommentsLoader` reads the list and sends, reacts, deletes (with Undo) and downvotes, and `CommentRepository` calls the same functions as the website (`chapter_comments`, `post_comment` and so on), so blocks, ages and who may comment stay the database's rules. Before a comment is sent `ui/posting/` (`BeforePosting`, `PostingWindows`) asks what the website asks: the community rules the first time, unkind words and contact details; `PostingRulesRepository` in `shared/data` holds those calls and the longest lengths. Notes on a paragraph or on chosen words are in `ui/notes/`: `NoteCounter` reads `paragraph_comment_counts()`, `NotedPart` draws the number beside the paragraph, `NotesWindow` shows the notes with the same loader, rows and field, and `WordsWindow` lets a reader tick sentences or lines. `NotePlaces.kt` cuts the text into the same paragraphs as the database. A long press selects a word in `ui/passage/`: `ChoosablePart` listens to the finger, `PassageChoice` remembers the words, `PassageBar` offers Note, Copy (classics only) and Share (where `quote_card_state()` allows it), and `PassageWords.kt` turns what is on the screen back into the text's own characters. On tablets over 1000 wide, `ui/reader/BesidePage.kt` puts notes and comments beside the chapter in a `SidePanel`. Tests: `androidApp/src/test/.../comments/`, `notes/`, `passage/` and `posting/`, pictures in `ScreenPicturesTest` (`commentShots`) and `NoteShots.kt`.
- Account and rights in the apps (S1-E16-37). Home's one box comes from `HomeNotice` (`noticeOnHome()` asks for it: new terms first, because they wait for everyone, else the next step from `homeNoticeFrom()`: date of birth, age check or parent; the first choices come only when no step is due). **New terms:** `ui/terms/`; `TermsCard` is the box on Home and on Write, and `termsCheck()` with `TermsWindow` (`TermsBeforePosting.kt`) stands on every screen that sends something: after a refusal it asks `my_legal_documents_to_accept()` and shows the window instead of an error. The text stays in its field and only Send sends it. **A missing date of birth:** `ui/finishaccount/`, over `my_finish_account()`. **First choices:** `ui/firstchoices/` (`FirstChoicesModel` holds the steps, two for adults and three under 18); the same fields are Settings › What you like. **Reports, decisions and appeals:** `ui/decisions/`, over `StatementRepository`. **Time zone and emails about messages:** `TimeZoneKeeper` sends the phone's zone once a visit while the `member_time_zone` switch is on, started by `AccountClosingGate`; `MessageEmailGroup` in Settings › Messages offers only hours the database takes (`MessageEmails`). Downloading all data still opens the website (Settings › Download data). A moderator's question about a report (S1-E16-97) stands first in Settings and on the reports page: `ReportQuestions` in `ui/decisions/`, over `my_report_detail_requests()` and `answer_report_detail_request()`.
- The app notes that a member used it today (S1-E16-95): `Modifier.noteBeingHere()` (`ui/account/NoteBeingHere.kt`) stands on every page (`TabRoot.kt`, `RouteScreen.kt`) and tells `MemberMinutes` in `shared/data` about touches; the chapter editor tells it about typing. `MemberMinutes` calls the website's `note_active_minute()` once a minute, only while a member is logged in, a page is on screen and the last touch is at most two minutes old. Test: `MemberMinutesTest`.
- Data requests in the apps (S1-E16-100): Settings › Data requests, whose row is there only for a member with a request, and the three notifications about a request (`/settings#data-requests`) → `DataRequestsScreen` in `ui/settings/` → `DataRequestModel` → `DataRequestRepository`, over the website's `my_data_requests()` and `answer_data_request()`. A file of a copy opens through a one-minute address, which the phone's browser downloads. Tests: `DataRequestRepositoryTest`, `DataRequestModelTest`, `FileSizeTest`.
- The notice line in the apps (S1-E16-101): every tab's first screen, every pushed page and Search stand inside `NoticeOverPage` (`ui/navigation/`), which draws the newest live notice over the page with its link and a cross → `SiteNotices` in `shared/data/`, over `website_content('notice')`, asked again after five minutes. Closing hides it until the app starts again, and nothing about it is kept on the phone. The rules are the website's `NoticeStrip`.
- Changed interface texts in the apps (S1-E16-115): every screen reads its texts with `stringResource()`, `pluralStringResource()` or `getString()` from `ui/teamtexts/AppText.kt`, never with Compose's functions of the same names (`scripts/contracts/app-team-texts.test.ts`). They look first in `TeamWords`, which `FollowTeamTexts()` fills at the app's root: at once with what the phone kept, then, each time the app is opened, from `published_interface_text()` through `TeamTexts` in `shared/data/`. Staff texts, unknown ones and ones whose blanks differ are left out, and a text is shown as plain words. `composeResources/files/text-placeholders.txt` (written by `npm run apps:texts`) says which number each blank has. The few words SwiftUI draws itself, such as the iPhone's tabs, still come with a new version.
- Discover's rows in the apps (S1-E16-116): on Browse, Popular takes Trending's place (Trending is Home's row, as on the website). `PopularPlacesRepository` (`shared/data/`) reads `popular_in_countries_with_members()` and starts on the member's country, or the connection's for a visitor; `PopularInLine()` (`stories/PopularIn.kt`) changes it on Browse and a "Popular in" row does in the Filter window of the whole list (`StoryListKind.Popular`, whose key is the country). When the reader's own country has too few read stories, the shelf shows everyone's order and no choice. `SuggestedWritersRepository` (`browse/SuggestedWriters.kt`) reads the first three of `rising_writers()` and `writers_to_follow_now()`, and a member's Follow for each. `BrowseChanges` changes only the part that was tapped.
- Reading days and the reading goal in the apps (S1-E16-109): Library › History (`ReadingDaysBox`, `ReadingDaysInvite` and `ReadingGoalBox` in `ui/library/`), a row in Settings › Reading and the address `/settings#reading-days` → `ReadingDaysScreen` → `ReadingDaysRepository` → `my_reading_habit()`, `my_reading_goal()` and the four functions that start, save and stop them. Every argument is sent, null too, because null means "no target" or "no goal". The choices on offer are in `ReadingDaysChoice.kt`: under 18 there is no reminder time between 22:00 and 07:00, and the database refuses one as well. `ReadingMinutes` in the reader counts the minutes.
- Classes and certificates in the apps (S1-E16-25): `ui/classes/` and `ui/certificates/` in `apps/kotlin/shared/ui`. A class is a space: `SpaceScreen` draws `classRows()` (contest, points, shared stories, last winner) above its threads. `JoinClassScreen` takes a code, typed or from a `/class/CODE` link; `ClassStoriesScreen` shares a story; `ChapterPoints` puts the points button at a chapter's end. Making a class, its table of points and checking a code stay on the website. `CertificateScreen` prints through `rememberPrintPage()`, one per phone: `certificateHtml()` is the page, in English or Romanian whatever language the app is in (the `eachLanguage__…` texts).
- Writing guides in the apps (S1-E16-27): `ui/guides/` in `apps/kotlin/shared/ui`. `GuidesRepository` asks `published_guides` and `website_content` (the areas), so a guide published on Wednesday is in the app without a release. `GuidesScreen` lists them by area (`GuideOrder.kt`); `GuideScreen` shows one with the reader's own text settings, through `ReadingPaperPage` (paper) and `TextPage` (page, bars, how far read), which the chapter reader uses too. `Start a draft` opens the website's editor with the exercise at the top.
- The words of a guide's blocks in the apps (S1-E16-45): the website draws the blocks inside a step (S1-E11-125), the apps read out their words. `GuideStep.readableBlocks` (`GuideBlocks.kt`) reads them one by one, so a block of a later website version is left out and the guide still opens. `withBlocks()` (`GuideBlockWords.kt`) turns each into the parts the chapter reader draws and puts it after the paragraph in `afterParagraph`. `GuideCards.kt` draws the whole exercise, its sample closed at first, and the classic, which stands after the exercise in a guide with blocks. A new block type needs a class in `GuideBlock` and a line in `parts()`. Tests: `GuideBlocksTest`, `GuideWalk`.
- Starting a story and its settings in the apps (S1-E16-35): `ui/ownstory/` in `apps/kotlin/shared/ui`. New story on Write (or a prompt) → `rememberNewStory()` → `NewStoryWindow` (five steps, `NewStoryModel`) → `OwnStoryRepository.create()`, which calls `create_story()` and then the functions for the rest, and opens chapter one. Story settings (`AppRoute.StorySettings`, also `/write/s/<slug>/settings`) → `StorySettingsScreen`; each row opens one window of `SettingWindows.kt`, a choice saves with the tap and words with Save changes. `DeletedStories.kt` has the delete window, the notice with Undo and Recently deleted. A poem's own rating is `write/ChapterRatingWindow.kt`. `OwnStoryRepository.changes` goes up with every saved change, so Write reads its lists again. Languages, download and Canva open on the website. A picture is picked with `rememberPhotoPicker()`, one per phone. Tests: `androidApp/src/test/.../ownstory/`, `OwnStoryTest` in `shared/data`, and `OwnStoryWalk`, which goes through it like a finger and takes the pictures.
- The whole chapter editor in the apps (S1-E16-43): `ui/write/` in `apps/kotlin/shared/ui`. `ChapterEditorScreen` → `EditorPaper` (the page) and `EditorToolbar` (the buttons of prose, a play or a poem). `ChapterEditorState` holds the text as fields with pictures between them; what a key does is in `ListRules.kt`, `PlayRules.kt` and `PoemRules.kt`, one file per layout, and each works on plain text, so the tests need no screen. `EditorTools` holds the open window (`EditorWindow`), sends pictures and asks `ChapterShaper` in `shared/data` for the layout, line numbers, alignment, kind and cast, over the website's functions. A part that the app can't show for editing stands on the page as it is (`EditorPart.Kept`) and is saved back unchanged. Tests: `androidApp/src/test/.../write/`, `ChapterShaperTest` in `shared/data`, and `EditorPartsWalk` for the windows and pictures.
- Writing a recipe or a how-to in the apps (S1-E16-44): `ui/recipes/` in `apps/kotlin/shared/ui`. `ChapterEditorScreen` → `LayoutChapterPage` (inside the same bar, foot and Publish window as every chapter) → `LayoutForm` → `RecipeForm` or `HowToForm`. `LayoutPage` holds the draft, the open row and the photos; a row is typed in `OpenRow` and joins the draft at Done, in a window, or in a panel beside the page from 1000 wide. The drafts and their rules are in `shared/core` (`LayoutDrafts.kt`, `LayoutText.kt`, the same cases as the website in `contracts/rule-cases/`), and `ChapterSaver` sends the fields with `save_chapter_layout_fields()`, then the text written out from them. A chapter with a field this app doesn't know opens on the website. Rows move by their handle (`RowDrag`) or from their menu. Tests: `androidApp/src/test/.../recipes/`, `LayoutWritingTest` in `shared/data`, and `LayoutWalk` for the windows and pictures.
- The languages of a story, translating a chapter and its earlier versions in the apps (S1-E16-40): `ui/storylanguages/` and `ui/history/` in `apps/kotlin/shared/ui`. Story settings, Languages, or the address `/write/s/<slug>/languages` → `AppRoute.StoryLanguages` → `StoryLanguagesScreen`; "Add a language" is `AddLanguageWindow`. A translation opens `TranslationChaptersScreen` (its chapters, its title and description, its removal), and a chapter there `TranslateChapterScreen`, which starts the translation first when there is none. All of them ask `StoryLanguagesRepository`, over the website's functions (`story_languages()`, `add_story_language()`, `story_translation_chapters()`, `start_chapter_translation()`, `chapter_translation_source()`). `TranslationSheet` holds one field for each paragraph of the original; `TranslationParagraphs.kt` in `shared/core` puts them together into one text (an empty field keeps the original's words; the same cases run on the website, `contracts/rule-cases/translation-paragraphs.json`), and `ChapterSaver` saves it like any chapter. The editor's frame is shared: `EditorShell` (loading, saving, the bar), `EditorPageParts` (what a page puts in it) and `EditorMenu`. The editor's menu, History → `AppRoute.ChapterHistory` → `ChapterHistoryScreen` → `ChapterHistoryRepository`; Restore goes through `ChapterSaver.restore()`, so the words on screen are saved first and the editor shows the version that came back.
- The rest of the Story Atlas in the apps (S1-E16-41): `ui/atlas/` and `ui/series/` in `apps/kotlin/shared/ui`. The plan of a chapter is `ChapterPlanWindow` with `ChapterPlanModel`, opened from the Storyline page and from the editor's menu; it saves through `ChapterPlanRepository`. A character's groups of details, the writer's own details and the picture are windows over `CharacterPage` (`CharacterDetailsRepository`), and the marketing notes a page of their own (`MarketingRepository`). A series is renamed and deleted from the menu of its page (`SeriesRepository`).
- Downloads of a member's own work in the apps (S1-E16-41): `ui/ownfiles/` in `apps/kotlin/shared/ui`. Every file is made on the phone, from the same database answers as on the website (`my_data_export()`, `atlas_download()`, read by `OwnDataRepository`). `StoryFile.kt`, `PlanFile.kt` and `AtlasFile.kt` turn the rows into an `OwnFile` (headings, paragraphs, tables, pictures), and `OwnFileWriter` writes that as Word (`WordFile.kt`) or PDF (`OwnPdf.kt`, on the pages of the classics' downloads in `ui/bookfile/pdf/`); Markdown comes from `MarkdownFile.kt`. A song's part names, an audio drama's sounds and a film script's lines are pieces of their own (`BookBlock`, S1-E16-93); `WordScript.kt` and `ScriptPieces.kt` hold a script's margins, the website's own. Story settings, Download → `StoryDownloadWindow`; the foot of the Atlas → `AtlasDownloadWindow`; both are a `FileWindow`, which makes the file, then opens or saves it. Settings, Download data → `DownloadDataScreen` → `DataCopyMaker`, which packs the guide, `data.json`, every story with its plan and the library into one ZIP; `DataCopyRepository` keeps it for seven days in the account.
- Downloading a classic in the apps (S1-E16-32): `ui/classicdownload/` in `apps/kotlin/shared/ui`. `StoryPageRepository.page()` asks `classic_download()` with the story, so the Download button in `StoryButtons` is there from the first drawing or not at all. It opens `ClassicDownloadWindow`: `DownloadRules.kt` holds what is picked and where the work has got to, `DownloadSteps.kt` draws each step, `ChapterPickWindow` is the list for one chapter. The file itself comes from `ui/bookfile/` (`rememberClassicBookMaker()`), and `rememberBookWindows()` opens or saves it. Leaving the window while it works stops the work, and nothing is kept. Tests: `androidApp/src/test/.../classicdownload/`, `ClassicDownloadWalk` for the file and `DownloadWindowWalk` for the window.
- Story stats in the apps (S1-E16-38): `ui/storystats/` in `apps/kotlin/shared/ui`. A story's page, Home and the address `/write/stats/<slug>` → `AppRoute.StoryStats` → `StoryStatsScreen`. `StoryStatsViewModel` holds the story and the period and asks `StoryStatsRepository.numbers()`, which calls the website's `story_stats()`; `StatsPeriods.kt` in `shared/data` turns a period into two Romanian days. `StatsSections.kt` draws the groups (the premium ones only when the answer has them), `ReadThroughBars.kt` the bars, and `StatsCsv.kt` with `StatsFileWords.kt` writes the same file as the website. The answer's shape is `src/schemas/storyStats.ts`, shared with the website. Tests: `androidApp/src/test/.../storystats/`, `StoryStatsTest` in `shared/data`, and `StoryStatsWalk` for the pictures. The last row, `StatsDownload`, writes the numbers on the page to a CSV file on the phone and opens its window to save or share it.
- Comments on the chapters in the apps (S1-E16-102): Write and the address `/write/comments` → `AppRoute.ReaderComments` → `ReaderCommentsScreen` in `ui/write/`. `ReaderCommentsViewModel` holds the story picked and asks `ReaderCommentsRepository.page()`, which calls the website's `my_chapter_comments()`. "Reply" opens that chapter's comments, where report and block are.
- Writing days in the apps (S1-E16-103): a row in Write → `AppRoute.WritingDays` → `WritingDaysScreen` and `WritingWeek` in `ui/writingdays/` → `WritingDaysRepository`, with the website's two database functions. Pictures: `WritingDaysWalk`.
- What readers see of a Story Atlas in the apps (S1-E16-104, S1-E16-106): `ReadersPage`, `ReaderControls` and `ReaderWindows` in `ui/atlas/` → `ReaderViewRepository`. Three dots on a relationship or a section open the window with Keep private. Pictures: `ReadersWalk`.
- People as lists in the apps (S1-E16-105): `PeopleListWindow` in `ui/people/` is the one list; `FollowersWindow` opens it from a profile and `MembersWindow` in `ui/spaces/` from a space.
- Around a story in the apps (S1-E16-107): `StoryAroundSections` and `ThankWriter` in `ui/story/` draw the ranks, the lists, more stories and the thanks at the foot of the story page and at the end of the last chapter.
- Followers over time in the apps (S1-E16-108): `FollowersGroup` in `ui/storystats/`, under Story stats with every story picked → `FollowersLine.kt` in `shared/data` → `writer_followers_line()`.

## Story stats (PREMIUM-4)

- Where it starts: "See all stats" on an open story row on Writing (`WriterStoryRow`, board D01) opens `/write/stats/<story>`; `/write/stats` (every story) stays reachable from Story stats itself; both are `src/features/story-stats/components/StoryStatsPage.tsx` (boards D22 premium, D23 free; the free page shows the totals and the Chapters table, with no "comes with premium" notes since V87).
- How one click travels: `StatsFilters` (story, period, two dates, compare) → `hooks/useStoryStats.ts` → `api/storyStats.ts` → `story_stats()` (`supabase/migrations/…_premium4_02_story_stats.sql`): the writer's own stories only, staff included as "not found"; every number goes through `shown_count()` (null under 5); the period before, rates, read-through, countries, editions, hours, sources and saves only with `can_use_premium('story_stats_deep')`. Back on screen, `StoryStatsBody` draws the premium sections or, for a free writer, the Chapters table and a Premium note per section. Download CSV is made in the browser from the same numbers (`lib/statsCsv.ts`).
- New totals (`…_premium4_01_read_totals.sql`): `record_chapter_read()` now also adds to `chapter_reads_by_hour` (Romanian hour) and `chapter_reads_by_source` (one of six words). The word comes from `src/features/reading/lib/readSource.ts`: `useRememberReadSource` in `AppLayout` keeps the kind of the last page before the story (Read and Home, search, tags, a profile, other), and a tab opened straight on a story counts as a shared link. No web address or referrer is ever sent or kept. Both tables are readable by staff only.
- Tests: `supabase/tests/database/444-story-stats.test.sql`, `src/features/story-stats/lib/*.test.ts`, `src/features/reading/lib/readSource.test.ts`, `e2e/story-stats.spec.ts`.

## Right-to-left stories (RTL-1)

Hebrew, Yiddish, Arabic and Persian (Farsi and Dari) stories read and are written right to left (Robert, 30 Nov 2026).

- Where it starts: `src/lib/text-direction.ts`. `textDirectionOf(tag)` says which way a BCP 47 tag runs; `languageAttributes(tag)` gives the `lang` and, only for right-to-left text, `dir="rtl"` to spread on an element: `<p {...languageAttributes(story.languageCode)}>`. Every element that holds a story's or a classic's words uses it, so the reader, the story page, cards, the Atlas and the editor (`EditorPaper`'s title and text) all turn together.
- What mirrors: only the story's words. The story text CSS (`.tmc-chapter-text` in `src/styles/index.css`) uses start and end sides (`padding-inline-start`, `inset-inline-end`, `margin-inline-start`), so lists, poem indents, a play's name column, footnote boxes and the paragraph comment marker (the end margin) mirror with the text. Menus, buttons and the page around it keep the interface's direction, because Romanian and English run left to right.
- Fonts: `--font-story` (`src/styles/tokens.css`) lists Noto Serif Hebrew and Noto Naskh Arabic behind Literata (`src/styles/fonts.css`), then the Noto Serif faces of the other scripts (FONTS-SCRIPTS: Indic, Tibetan, South-East Asian, Ethiopic, Armenian, Georgian) and last Chinese, Japanese and Korean. A browser fetches a fallback face only for letters Literata lacks, so a Latin page downloads nothing more. The Chinese, Japanese and Korean faces live in `src/styles/cjk-fonts.css`, which `languageAttributes()` loads through `loadFontsForLanguage()` (`src/lib/scriptFonts.ts`) the first time a page shows those languages; `:lang` rules in fonts.css pick the Traditional, Japanese or Korean face first. The reader works the story font out on the chapter text itself (`[data-reading-font='serif']` in `src/styles/index.css`), because a variable that names `--font-story` is filled in on the paper, which has no language. Each Noto package's own Latin, Cyrillic, Greek and Vietnamese faces are taken out of the stylesheet at build time (`server/script-font-faces.ts`, a PostCSS plugin in `vite.config.ts`), since Literata draws those letters and Chrome otherwise fetches every copy while a Chinese face loads. Test: `e2e/world-scripts.spec.ts`. Right-to-left reader text has no letter spacing, because Arabic letters join.
- Tests: `src/lib/text-direction.test.ts`, `e2e/right-to-left.spec.ts` (a Hebrew, an Arabic and a Romanian chapter, and the editor).

## Prologues, epilogues and the other kinds of chapter (CHAPTER-KINDS)

Robert, 30 Nov 2026: a chapter can be a numbered chapter or one of 14 named kinds (prologue, epilogue, foreword, preface, introduction, afterword, author's note, appendix, notes, glossary, acknowledgements, references, part divider, interlude). The list is open: add a kind to `chapter_kinds()` in a migration, to `chapterKinds` in `src/lib/chapter-kinds.ts` (`chapter-kinds.test.ts` compares the two) and its name under `chapterKinds.names` in both `common.json` files.

In a Poetry story the numbered parts are poems (NEWLOOK-5b, board B19): `chapterUnitOf(categorySlug)` in `src/lib/chapter-kinds.ts` gives "poem", and `unitContext()` makes `t()` read a key's `_poem` form ("Poem 3", "Poems", "Continue: poem 3"), falling back to the plain key. The story page passes the unit down from `StoryPage`; the reader provides it once through `ReaderUnitContext` (`src/features/reading/lib/readerUnit.ts`) from the story page's facts, and the bar, the header, the chapter navigation, the end row and the saved place read it with `useReaderUnit()`.

- **The data:** `chapters.kind` (text, default `chapter`, checked against `chapter_kinds()`). `chapters.number` stays the place in the story, so the arrows, reordering and isStoryEnd work as before; only `chapter` rows are counted for "Chapter N", so chapter 1 starts after a prologue. A translation reads its kind from the original chapter.
- **The writer picks it:** `KindChoice` beside the layout in the editor's paper (`EditorPaper`) → `useChapterKind()` → `setChapterKind()` in `src/features/writing/api/chapters.ts` → `set_chapter_kind()` (originals only, the owner only).
- **Readers see it:** `get_chapter()` adds `kind`, `kind_number`, `last_kind_number`, `next_kind` and `next_kind_number`; `story_page_chapters()`, `edition_page_chapters()`, `story_translation_chapters()`, `my_chapter_last_state()` and `next_chapter_json()` add `kind` and `kind_number`. `chapterHeading()` writes "Chapter 3" or "Prologue", `chapterPhrase()` a sentence around it ("Next: chapter 2", "Next: Epilogue"), and `chapterPlaceText()` the reader's kicker.
- **Classics:** the loader's chapter objects take `"kind"` (`scripts/classics/load-classic.sql`, `admin_set_classic_chapters()`); a re-run corrects the kind of a chapter already in at the same place.
- **Places and news (part b):** `chapter_kind_place_json()` gives any chapter's kind and numbers (a translation's from its original). `latest_place_json()` adds them, and the next chapter's, to every saved place, so the Library (`ContinueReadingCard`, `LibraryShelves`, `StoryReadingActions` through `continueChapterPlace()` and `newChapterPlace()` in `src/features/library/lib/places.ts`), Discover's Continue reading and Draft cards (`my_discover_cards()`), the Hub and notifications (`notification_json()`) say "the prologue" or "chapter 3". `chapterOfPhrase()` adds "of N"; `kindPlaceFromRow()` reads an answer saved before the kinds as a numbered chapter. Sharing (`SharedChapter.place`), the teaser's eyebrow, the language switch note and the missing translation notice use the reader's own fields. Each phrase has a numbered key and a `…Named` key, which gets `{{kind}}` ("Prologue") and `{{kindInSentence}}` ("the prologue", `common:chapterKinds.inSentence`).
- **Not swept yet:** writers' and staff tools that still number by place (the Atlas, translations side by side, exports, class points, staff history). The missing translation notice's "chapters 1 to N" and "Back to chapter N" still count places too.
- Tests: `449-chapter-kinds.test.sql`, `450-chapter-kinds-places.test.sql`, `src/lib/chapter-kinds.test.ts`, `src/features/library/lib/places.test.ts`.

## Writing guides (GUIDES)

Craft guides ("How to start a story"), written by staff, English first (Robert, 28 Nov 2026). Spec: the doc "Guides: writing guides research, content, pages and staff tools"; boards A11 to A15.

- **The data (GUIDES-1):** three more kinds in `cms_versions`: `guide`, `guide_area` (the entry `home` holds the Guides home page's own words) and `guide_author`. Their shapes and limits are in `src/schemas/guides.ts`; the database checks the same limits in `cms_guide_kind_problems()` before publishing. Guides are shared pages only (no country wording); a language without a full translation shows the English guide (LOCALISE-2).
- **Who may:** staff area `guides` (owner, admin, content editor) writes and reviews; `guides_publish` (owner, admin) publishes. `cms_versions_select_guides_staff` lets the Guides area read guide versions; `guide_reviews` holds each draft's review (waiting, approved, sent back with a note), and the author never approves their own.
- **Staff actions:** `admin_save_guide_draft()`, `admin_request_guide_review()`, `admin_review_guide()`, `admin_publish_guide()`, `admin_unpublish_guide()` and `admin_restore_guide_version()`, each written to the audit log (`guide.saved`, `guide.published` and so on).
- **Reading:** `published_guides(country, language, area)` returns only live guides, without the review date; the apps read it. The website reads `guide_cards()` for lists and `guide_by_address()` for one guide (`src/features/guides/api/liveGuides.ts`, S1-E5-42). Guide links inside a guide (`/guides/<area>/<guide>`) are checked by `cms_link_problems()`.
- Tests: `451-guides.test.sql`, `720-guide-cards.test.sql`, `src/features/guides/components/GuidePage.test.tsx`.
- **The public pages (GUIDES-2, GUIDES-3):** under the website's place, like Help, through one router entry `guides/*` (`GuidesRoutes`, which picks the page with `lib/guidesSplat.ts`, so the router list in every reader's first script stays small): `/guides` or `/<language>/guides` (`GuidesHomePage`: "Start here" from staff's `guides_home` picks, then each area), `/guides/<area>` (`GuideAreaPage`), `/guides/<area>/<guide>` (`GuidePage`: byline, steps with the classic example after step 1, Try it, Next, "Something wrong in this guide?" to Contact us, and the sign-up band for visitors) and `/guides/authors/<name>` (`GuideAuthorPage`). One click: the page → `useGuides()` for the cards, areas and authors and `useGuide()` for the guide itself → `guide_cards()`, `guide_by_address()` and `website_content()` (which leaves out a guide's review date) → `cms_live_versions()`; `lib/arrangeGuides.ts` puts them in staff's order. Try it's "Start a draft" opens `/write/new?guide=<guide>`, where `GuideExerciseNote` shows the exercise; a visitor's "Join to try it" goes through sign-up with that address as `?next=`. Words around the guides are in the `guides` locale namespace (`registerGuidesTranslations.ts`).
- **Search engines (GUIDES-3):** `server/guide-head.ts` draws each Guides page's head on the server (title with the brand last, description, canonical, hreflang) and, on a guide, Article and BreadcrumbList JSON-LD naming the real author (no HowTo or FAQPage); `server/website-head.ts` sends every `/guides…` address there, through each market's `functions/<country>/[[path]].ts` and the older `functions/guides/[[path]].ts`. `sitemap_guide_entries()` (step 11 of `sitemap_entries()`) lists each guide in each language it is written in, with its area, author and the Guides home, unless staff hid it; AI search crawlers may read them (`server/sitemap.ts`, GEO-1). Tests: `server/guide-head.test.ts`, `452-guide-sitemap.test.sql`, `e2e/guides.spec.ts`.
- **The staff editor (GUIDES-4):** Staff › Guides at `/staff/guides/<tab>` (`components/staff/GuidesStaffPage.tsx`, menu Website › Guides, area `guides`). Tabs Drafts, Waiting for review, Published, Due for review (a live guide whose `reviewBy` day has come), Areas and Authors, sorted by `lib/guideEditorLists.ts`; a language picker above them. One click: Edit → `GuideEditorPanel` → `GuideForm` (or `GuideAreaForm`, `GuideAuthorForm`; values from `lib/guideForm.ts`) → `GuideActions` → `useGuideEditor().act()` → `api/staff/guideEditor.ts` → the `admin_*guide*` functions. Ask for review saves the form first only when it changed (saving clears a review); `GuideReviewBox` shows Approve and Send back with a note to anyone but the draft's author or the person who asked. Publish and Take down show only with `guides_publish`; a refused publish lists the fields to fix (the shared `EditorFeedback`) and moves the focus to the first one (`guide-field-<path>` ids). The editor's words are in the `guidesAdmin` namespace; the shared field parts come from the website editors. Tests: `lib/guideEditorLists.test.ts`, `e2e/guides-staff.spec.ts`.
- **Visual blocks and the challenge (S1-E11-125):** a step of a guide may hold a list `blocks` of six types: scenes beside each other, one marked scene, a filled-in card, a line in time, a checklist and a picture with marks. The exercise (`tryIt`) may have a limit, rules, points in time, a question, a sample and an explanation; the example a heading, a quote and a picture; the guide a picture beside its title. All of it stays in the guide's own content in `cms_versions`, no new table, and no text has a longest length but the title and the card line. The shapes are in `src/schemas/guideBlocks.ts` (`readGuideBlocks()` skips a block it can't read). The staff form draws every block from one list of fields, `lib/guideParts.ts`: `GuideStepsFields` → `GuideBlocksFields` → `GuidePartFields` → `GuidePartList`, `GuidePictureField` or `GuideSettingField`. Another language follows English: `lib/guideTranslation.ts` lays the translation over the English guide, so only words are written there. Before publishing, `cms_guide_problems()` calls `cms_guide_block_problems()` and its helpers, and `cms_guide_translation_problems()` names each word the translation lacks and refuses blocks that differ from English. A marked phrase must stand in its scene once, letter for letter. The apps read `heading`, `body` and `tryIt.text` and skip the rest, so a step makes sense without its blocks. Tests: `723-guide-blocks.test.sql`, `guideBlocks.test.ts`, `guideParts.test.ts`, `guideTranslation.test.ts`, `guideForm.test.ts`, `GuideForm.test.tsx` and `e2e/guides-staff.spec.ts`. The guide page draws the blocks with S1-E11-126.
- **The blocks on the page (S1-E11-126):** `GuideSteps` → `GuideStepBody` → `guideStepParts()` (which paragraph a block follows) → `GuideBlockView` → one component a type in `components/blocks/`. The words' length picks the layout (`lib/guideBlockLayout.ts`): staff choose none. Marked phrases are real `<mark>` elements, made by `markPhrases()` while `CmsMarkdown` reads the text, so no HTML is written as text. `GuideTryIt` with `GuideChallengeParts` draws the challenge, `GuideTopPicture` the picture beside the title. To add a picture, put `name.webp` and a 600 px wide `name-600.webp` in `public/guide-pictures/`. The words also stand in the first HTML (`server/guide-words.ts`). Tests: `GuideBlocks.test.tsx`, `e2e/guide-blocks.spec.ts`.
- **Guides in the app (GUIDES-5, HUBMATCH-4):** staff tick "Also show on" in the editor (`picks`: `guides_home`, `home`, `hub`, and `write` for the empty Write page since GUIDES-6). `usePickedGuides(place, count)` reads the live guides through `useGuides()` and keeps the picks with `pickedGuides()` (`lib/arrangeGuides.ts`). Home lists no guides since NEWLOOK-3a (board A01), so the `home` pick shows nowhere for now; the Writers' hub's "Writing guides" (`HubGuideRows`) lists four `hub` picks; both "Guides" links open the Guides home. With nothing to list a section is left out, never shown empty. Tests: `arrangeGuides.test.ts`, `e2e/writers-hub.spec.ts`.
- **Launch and the moved help pages (GUIDES-6):** the migration `guides6_launch_guides` publishes the six areas, the Guides home's words, the author Robert and the 12 launch guides in English, plus three Start guides that were the `first-story-` help pages (English and Romanian, picked `write` for the empty Write page's `FirstStoryGuides`); the help pages are taken down with a removal version. Their old addresses forward to the guides: `server/guide-forwards.ts` answers a 301 in `functions/help/[[path]].ts`, the country functions (`server/localised-page-function.ts`) and the local server, and `HelpPageView` forwards inside the app; both read `lib/movedHelpPages.ts`. `GuidePage`, `GuideTryIt` and `GuideJoinBand` send `guide_opened`, `guide_exercise_started` and `guide_signup_started` (docs/analytics-events.md). Tests: `453-guides-launch.test.sql`, `408-first-story-guides.test.sql`, `movedHelpPages.test.ts`, `server/guide-forwards.test.ts`, `e2e/guides.spec.ts`, `e2e/write-empty.spec.ts`.
- **The Classics page (NEWLOOK-4e, board A18):** `/classics` is `ClassicsPage` in `src/features/discovery/components/`: the lilac `ClassicsHero` (the shared `PageHeader` as a band, S1-E20-01; the count from the classics list's total stands in the line under the title, and `ClassicsPassageCard`, which reuses the landing's `useLandingPassage` with the language the chips picked), `ClassicsShelves` (the chips from `lib/classicsLanguage.ts`, kept in `?language=`, and four `DiscoverShelf` rows with `coversPerRow={6}`: the language's classics, poetry, plays and short completed ones, plus the `classics` ad slot), `ClassicsSteps` and `ClassicsEndMark`. The full list stays at `/discover/all/classics`. Tests: `lib/classicsLanguage.test.ts`, `e2e/classics-shelf.spec.ts`.
- **The new look of the guide pages (NEWLOOK-4d, boards A11 to A15):** the Guides home (`GuidesHomePage`) opens with the trail Writers' hub › Guides, "Start here" as two coloured cards (`GuidesStartHere`), the areas as icon boxes (`GuideAreaCards`; the icon is staff's pick in `GuideAreaForm` or the launch one, `areaIconOf()` in `lib/guidesHome.ts`) and "New this month" (`GuidesNewThisMonth`, `newThisMonth()`), with the learning path (`HubPath isSideBox`) in a side column for members. An area page (`GuideAreaPage`) lists its guides as numbered boxes beside "Other areas". A guide (`GuidePage`) follows boards A13n since S1-E11-123: the title across the page (`GuideHeader`), then `GuideReading`, the steps (`GuideSteps`, yellow numbers and the article text through `CmsMarkdown isArticle`) with their contents beside them from 1200 px (`GuideContents`) or in a bar above them (`GuideContentsBar`), both following the reader with `useStepInView()` and linking to `#step-N`; after the steps the Revolver exercise (`GuideTryIt`), the book in a lilac box (`GuideBook`, left out when `get_story_page()` gives this reader no story), `NextGuides` with up to three `GuideCard`s and `GuideJoinBand` for visitors. The author page (`GuideAuthorPage`) opens on a sky band with the breadcrumb in the card colour (`Breadcrumb isOnCard`). Tests: `lib/guidesHome.test.ts`, `GuidePage.test.tsx`, `e2e/guides.spec.ts`.
- **Two more guides (GUIDES-7):** the migration `guides7_writers_block_point_of_view` publishes "Beating writer's block" (Start, order 7) and "Point of view" (Scenes and structure, order 3) in English, by Robert, the same way GUIDES-6 did; staff edit them in Staff › Website › Guides.
- **Guides 15 and 16 (GUIDES-8):** the migration `guides8_villains_story_structure` publishes "Writing villains" (Characters, order 3) and "Story structure in three parts" (Scenes and structure, order 4) in English, by Robert; database test 464 checks they pass Publish's checks and are in the sitemap.
- **Guides 17 and 18 (GUIDES-9):** the migration `guides9_endings_writing_habit` publishes "Endings that land" (Scenes and structure, order 5) and "Keeping a writing habit" (Serial writing, order 3) in English, by Robert, and adds "Endings that land" to the related guides of "Story structure in three parts"; database test 532 checks them.
- **Trollope link (GUIDES-9b):** the migration `guides9b_trollope_link` finds the classic "An Autobiography" by its title and author and links "Anthony Trollope" in "Keeping a writing habit" to it; where the book isn't loaded it does nothing. Database test 533.
- **Guides with a later start day (S1-E11-60, 64, 65):** the migration `s1_e11_60_guides_and_teachers_data` publishes "Keeping a character consistent" (Characters, order 4) from 25 December 2026 and new texts for "Writing dialogue" (1 January 2027) and "How to start a story" (8 January 2027). A version with a later `show_from` stays out of every list, address and sitemap until that day begins in Romania, because they all read `cms_live_versions()`. Pattern to copy for the next guides: `pg_temp.schedule_guide_text()` in that file; its tests replace `romania_today()` to read both days.
- **Seventeen more new guide texts (S1-E11-67, 68, 70 to 84):** the migration `s1_e11_67_seventeen_guides` gives each guide that is live its new English text, one each Friday from 15 January to 14 May 2027, at the same address. The texts come from the writing guides thread as JSON and go into the file unchanged. In poems, two spaces at the end of a line make the line break: an editor that strips them ruins the poem, so `690-seventeen-guides.test.sql` counts them. "Show, don't tell" (S1-E11-69) has a migration of its own, `s1_e11_69_show_dont_tell_guide`: the guide `show-and-tell` gets the full text, and the short Start guide `show-then-tell` is taken down with a removal version. The old address and its older Help address forward with a 301 (`lib/movedHelpPages.ts`, called by `server/guide-forwards.ts`, now in `functions/guides/[[path]].ts` too, and by `GuidesRoutes` inside the app).
- **The full English guides are open (S1-E11-124):** the migration `s1_e11_124_full_guides_open_now` moves the first day of the nineteen texts that waited for a Friday (S1-E11-64, 65, 67, 68, 70 to 84) to the day of the release, so the days in the entries above are history. The waiting versions themselves move, because one left on its Friday would replace what staff publish before it. The short texts stay in the history, for staff to put back. The same file adds one sentence about copies to "Copyright for writers" in ten languages, because Terms 1.3 say so. Database test 718.
- **Guides in the site's other languages (S1-E18-17):** a guide has one row for each language in `cms_versions`, so a translation is a new row and no new code. The migration `s1_e18_17_guides_in_other_languages` publishes the first four from the day of the release, with the English guide's picks, plus the guide areas in Romanian and the author's lines in every language; later groups come in migrations of the same shape (`…guides_second_group`), and a corrected text is a new row too. A language without a guide shows the English one. `cms_is_fully_translated()` compares only the words of a guide: its picks, related guides and review day are settings, so staff can pick an English guide for the home page and its translations stay on show (`693-guides-in-other-languages.test.sql`).
- **Changing single lines of published guides (S1-E11-116):** the migration `s1_e11_116_guides_leave_style_to_writer` holds a list of old and new lines. For the live version of a guide and each planned one, it adds a new version with the same first day, so nothing opens early. A line it can't find, because staff changed the guide on the site, is left alone and named in the migration's output (`701-guides-leave-style-to-writer.test.sql`).
- **Quoted scenes and poems (S1-E11-66):** `> ` in a guide or Help text draws `QuotedPassage` in `src/features/website/components/CmsMarkdown.tsx`: set in, in the story font, with no line or box.
- **No fixed joining age on the website (AGEFREE-1):** the minimum age differs by country, so the migration `agefree1_no_fixed_age_no_card` takes "from 13" out of the FAQ "Who can join?" and Help › Download data and stories, and "no card" out of "Is it free?" (new CMS versions, seeded rows only); the guides join line, the legal centre lead and the sign-up refusal for adults only change in the locale files. Database test 465 guards it. With the new look, `agefree2_home_steps_no_fixed_age` gives the home page's "Join free" step the same wording, because NEWLOOK-3b seeds it after AGEFREE-1 runs.
- **The website's questions match the legal pages (FAQ-LEGAL-1):** the migration `faqlegal1_faq_answers` publishes the eight approved questions (with "Are stories used to train AI?", legal wording), takes down "Can readers support writers?" and schedules "Is it free?" without the 31 Dec offer line from 1 Jan 2027. `content/legal/promises.json` is the promise register: each promise, its legal section, its switch and the website rows that repeat it; `scripts/legal/legal-promises.ts` (`npm run promises:stamp`) stamps it with a hash of the legal drafts, and `scripts/legal/legal-promises.test.ts` fails when a draft changes without a new stamp. `supabase/tests/database/462-faq-matches-legal-pages.test.sql` fails when live website copy brings back a dropped promise.
- **What the site says about AI (S1-E11-127):** the line in the footer of every page is `shell.footer.aiPromise` in the ten `common.json` files, drawn by `Footer.tsx`. The migration `s1_e11_127_ai_promise` publishes the answer on Home and in Help (question `ai-training`) and the question "Is my writing used to train AI?" on `/c/write` and `/c/where-to-post-your-writing`. The promises behind it are `no-ai-training` and `ai-label-and-editor` in `content/legal/promises.json`: LEGAL reads the words again before a writing tool that uses AI is built.

## Tips for new members (board A16)

The Home box for a member's first two weeks and seven one-time hints in place (doc "Content: tips for new members", approved by Robert on 5 Dec 2026). Folder `src/features/tips/` (its README lists every file).

- **The data:** `member_hints` (one row per member and key: days shown, the last day, when it closed; the member reads only their own) and the flag `member_tips` (on; staff switch it in Staff › Hub). Migration `…101021_newlook_a16_member_hints.sql`; Download my data and account deletion include the table.
- **One click:** Got it → `MemberHint` → `useCloseHint()` → `close_member_hint(key)` → the row's `closed_at`; the cache changes at once, so the hint leaves before the answer comes back. A hint that shows calls `note_member_hint_shown(key)` once a day; at three days without an answer it stops.
- **Where the hints sit:** `HintSlot` beside the genre shelves on Read, the comment row in story settings, the totals in Story stats, the chapter title in the editor, the comment box (after its first focus), Block on another member's profile and the heading on Write. `useHintTurn` lets only one show at a time.
- Tests: `490-member-hints.test.sql`, `src/features/tips/lib/hintRules.test.ts`, `src/features/tips/hooks/useHintTurn.test.tsx`, `e2e/member-tips.spec.ts`.

## Join prompt for visitors (board A19)

One dialog that leads a visitor who isn't logged in to a free account: five covers, "Keep every story you start", the staff's promotion line, Join free and Log in, and "Not now". Folder `src/features/join-prompt/` (its README lists every file).

- **The data:** `join_prompt_promotions` (the promotion line per language, with when it starts and ends; staff only) and the flag `join_prompt` (on; the seed turns it off). Migration `…101022_newlook_a19_join_prompt.sql`: `join_prompt_now(language)` gives a visitor the live line and five covers; `admin_join_prompt_promotions()`, `admin_save_join_prompt_promotion()` and `admin_remove_join_prompt_promotion()` serve Staff › Website › Join prompt.
- **When it opens:** `AppLayout` → `LazyJoinPromptHost` (visitors only, flag on) → `JoinPromptHost` → `useJoinPromptTiming` (rules in `lib/joinPromptRules.ts`: reading pages only, once a visit, after 60 s or on the second page, in the reader at the chapter's end (`data-chapter-end` in `ChapterEnd`), never while typing; "Not now" 3 days, quiet after the third) → `JoinPromptDialog` → `fetchJoinPrompt()` → `join_prompt_now()`. Everything about timing stays in the browser's storage; nothing is sent.
- Tests: `491-join-prompt.test.sql`, `src/features/join-prompt/lib/joinPromptRules.test.ts`, `e2e/join-prompt.spec.ts`.

## The Plans page and the offer banner (PLANS-1, boards A10b and A10c)

One page that compares Free, Pro and Premium (no prices, no Buy buttons), and a slim lilac strip above the top bar that tells visitors about the early-member offer. Migration `…101124_plans_page_and_offer_banner.sql`.

- **The page:** `/c/plans` is an information landing page (see Landing pages), seeded in English and Romanian and edited in Staff › Website › Landing pages. Two block kinds of its own: Plan cards (`plan_cards`) and Plan table (`plan_table`). Their words are plain lines in ordinary text fields ("## Name | State | Opening line" for a card; "Name | State" per plan column; "# Group" and "Feature | Benefit | one value per plan | tip" per row), read by `src/features/landing-pages/lib/planBlocks.ts` and drawn by `PlanCardsBlock` and `PlanTableBlock` (from `LandingBlockView`). `landing_plan_problems()`, called from `landing_block_extra_problems()`, refuses broken lines and languages that differ before Publish.
- **The banner:** `AppLayout` → `OfferBanner` (`src/features/join-prompt/components/`; visitors only, flag `offer_banner`, on live and off in the seed) → `useOfferBanner()` → `fetchOfferBanner()` → `offer_banner_now(language)`, which reads the live line of the placement `offer_banner` in `join_prompt_promotions` (the join prompt's own lines are the placement `join_prompt`; both go through `promotion_line_now()`). After its end date the line is gone, so the strip hides itself; its × remembers the hidden line in localStorage. Staff › Website › Offer banner is `JoinPromptTab` with `placement="offer_banner"`.
- Tests: `522-plans-page-offer-banner.test.sql`, `src/features/landing-pages/lib/planBlocks.test.ts`, `e2e/plans-page.spec.ts`.

## Typo fixes in search (SEARCH-2a, boards A08b and A08c)

When a search holds a misspelt word, the Search page offers the closest spelling the stories use. Nothing leaves the database: no outside service, no AI.

- **The data:** migration `…101023_search_2a_typo_fixes.sql`. `story_search_words` holds the distinct folded words of each story that feeds search (SEARCH-2-QA), kept in step by `refresh_story_search_document()` (the same place that keeps `story_search_documents`); a trigger counts them into `search_words`, which has a trigram index. Both tables are for staff only; readers reach them only through functions.
- **The suggestion:** `search_suggestion(term)` → `corrected_search_word()` per word → `closest_search_word()` (pg_trgm similarity 0.3 or more, at most 2 letters longer or shorter, the most used word wins). It answers only when the corrected search finds a story the reader may see (`listed_stories('search', …)`), so a suggestion never points at a story above their age, by a blocked writer or hidden by a moderator. `search_writers()` and `search_tags()` also match close spellings (`search_name_is_close()`), names that contain the words first.
- **The page:** `SearchResults` → `useSearchSuggestion()` → `fetchSearchSuggestion()`. `correctionFor()` in `lib/searchFilters.ts` decides: nothing found as typed → every tab shows the corrected search and `SearchCorrectionLine` draws "Showing results for …" with "Search for … instead" (`?exact=1` keeps the words as typed); stories found → "Did you mean …?" above them.
- Tests: `492-search-suggestions.test.sql`, `src/features/search/lib/searchFilters.test.ts`, `e2e/search-suggestions.spec.ts`.

## Word forms in every story language (SEARCH-2b)

A story is found by other forms of its words in its own language ("chevaux" finds a French story about a "cheval"), not only in Romanian and English.

- **The data:** migration `…101024_search_2b_word_forms.sql`. `search_dictionary_for(language_code)` maps a story's two- or three-letter language to one of Postgres's 28 word-form dictionaries (null for a language without one). `story_search_vector()` builds each story's `story_search_documents.document`: Romanian, English, plain whole words and the story's own language. The trigger `story_search_on_story_change` now also watches `language_code`, so a change of language rebuilds the row at once.
- **The words typed:** `search_query(term)` ORs the term's query in plain words and every dictionary (Romanian and English first), so any reader, a visitor included, finds a story by its own language's word forms. `search_fold()` now also drops Arabic and Hebrew vowel marks and the Arabic tatweel, so a title written with them is found without them.
- Tests: `493-search-word-forms.test.sql`.

## Filters read from plain words (SEARCH-2c, board A08b)

"finished fantasy in french about dragons" is read as three filters (Completed, Fantasy, French) and the word "dragons"; the filters show as chips above the stories. Nothing leaves the database: fixed word lists, no AI.

- **The data:** migration `…101025_search_2c_plain_words.sql`. `search_filter_words()` lists the words each filter answers to (genre names in English and Romanian, the four categories, about 40 language names, status, length and rating words, a few filler words such as "in" and "about"). `search_filter_phrases_in()` finds every phrase (up to 4 words) in the search in one pass, so the word lists are read once a search; `understand_search()` then takes, word by word, the longest one of a kind not read yet, and at the same length a genre wins, then category, language, status, length and rating. `understand_search(term)` answers with the parts, or null when the search is a story's title, holds no filter word or is too short or too long.
- **The page:** `SearchResults` → `useSearchUnderstanding()` → `fetchSearchUnderstanding()`. `applyUnderstanding()` in `lib/searchUnderstanding.ts` decides which filters apply (a filter set in the address wins, `?exact=1` turns reading off, `plain=` lists the kinds a reader took off) and `requestWithUnderstanding()` sets them on the story list request; with no words left the list is sorted by most read. `SearchUnderstoodChips` draws the chips; `paramsWithoutFilter()` takes one off.
- Tests: `494-search-plain-words.test.sql`, `src/features/search/lib/searchUnderstanding.test.ts`, `e2e/search-understood.spec.ts`.

## Search by meaning (SEARCH-2d)

"a lighthouse keeper alone at sea" also finds a story whose blurb says "she tends the lamp on a rock", in any language: each story's title, blurb and genres become a vector (bge-m3, 1024 numbers, many languages), and a search's words become one too. Words and meaning each give an order, and Best match mixes the two (reciprocal rank fusion, k = 60). It is behind the `semantic_search` switch, off until the Privacy notice names Cloudflare Workers AI. With the switch off, or when Workers AI is slow or missing, search is exactly what it was.

- **The data:** migration `…101026_search_2d_meaning.sql`. pgvector's `halfvec(1024)` column `story_search_documents.meaning` with an HNSW index (cosine), and `meaning_stale`, set by a trigger when the search text changes. `story_meaning_text()` is what is embedded (title, blurb, genre names; published words only). `stories_closest_in_meaning()` gives up to 40 stories within cosine distance 0.55; `browse_stories()` takes them as `query_meaning` (the 16th input) and passes them to `listed_stories()` (its 6th), so every rule about who may see a story still applies.
- **The worker:** pg_cron `run-meaning-worker` → `run_meaning_worker()` → POST `/api/embed-stories` (`functions/api/embed-stories.ts` → `server/meaning-search.ts`) → `meaning_worker_claim()` → Workers AI → `meaning_worker_save()`, which skips a story whose text changed since the claim. Same pattern as the email worker: a Vault key checked in the database, no service key.
- **The page:** `SearchResults` → `useSearchMeaning()` → `fetchSearchMeaning()` → GET `/api/search?q=` (`functions/api/search.ts`), only with the switch on and the Best match sort. The list waits for it at most 300 ms (safety rule 7), then searches by words alone; the vector goes to `browse_stories()` as `queryMeaning` on the list request. The words are never logged, stored or cached.
- **Set up by hand (GO-LIVE):** on the Pages project a Workers AI binding named `AI` and the secret `MEANING_WORKER_KEY`; in the Vault `meaning_worker_url` (the site's `/api/embed-stories`) and `meaning_worker_key` (the same key); then the switch, once the Privacy notice line is live.
- Tests: `495-search-meaning.test.sql`, `server/meaning-search.test.ts`, `src/features/search/api/searchMeaning.test.ts`, `src/features/discovery/api/storyLists.test.ts`.

## Search measures (SEARCH-2e)

How often search finds nothing, so staff can tell whether the smart search helps. Each finished search counts once, by size only (nothing, 1 to 5, 6 or more), with whether a corrected spelling or filters read from the words were used: never the words, never who.

- **The data:** migration `…101027_search_2e_measures.sql`. `search_counts` (one row a Romanian day and size, totals only), `count_search()` (anyone may add one), `admin_search_measures()` (weeks, owner and admins only, like the March numbers) and `purge_old_search_counts()` (pg_cron `purge-old-search-counts`, 3 years, `daily_metrics_keep_years`).
- **The page:** `SearchResults` → `useMeasureShownSearch()` → `useSearchMeasure()` → `countSearch()` → `count_search()`, once the stories are in, and the `search_performed` analytics event with the same facts. Taking off a filter read from the words sends `search_filter_removed` (its kind only).
- **Staff:** Metrics → `MetricsOverviewSections` → `SearchNumbersTable` → `useSearchMeasures()` → `admin_search_measures()`: this week's share that found nothing, then eight weeks.
- Tests: `496-search-measures.test.sql`, `src/features/search/api/searchMeasure.test.ts`, `src/features/staff/api/searchMeasures.test.ts`.

## The smart search epic check (SEARCH-2-QA)

The eight safety rules of the SEARCH-2 doc, checked together. The check found three gaps, fixed in migration `…101028_search_2_qa_safety_rules.sql` and `searchMeaning.ts`:

- **Which stories feed search:** `story_feeds_search(story)` is true only for a story that is not deleted, is public, is not shared with a class only, is not hidden or removed by staff and has a chapter readers may open. `refresh_story_search_words()` keeps `story_search_words` (and so `search_words`) and the meaning vector in step with it: a draft puts no word in the "Did you mean" list, and a story hidden, removed, deleted or unpublished leaves the list and loses its vector at once. Triggers on `chapters` (`story_search_words_on_chapter_change`), `stories` (`story_search_words_on_story_state_change`) and `moderated_items` (`story_search_words_on_moderation`) call it whenever the answer can change; `refresh_story_search_document()` calls it too.
- **The meaning worker:** `meaning_worker_claim()` claims only stories that feed search, so a draft's title and blurb never go to Workers AI, and it leaves out stories with no words before taking its batch.
- **The wait:** the Search page waits for a meaning at most 300 ms (`meaningWaitMs`), then searches by words alone.
- Tests: `497-epic-search-2.test.sql` (rules 1 to 6 with kid_14_ok, blocker, blocked and adult_writer), `src/features/search/searchSafetyRules.test.ts` (rules 4, 7 and 8).

## The switch-over (SWITCH-OVER)

The new look reaches the live site in one release with the legal 1.0 texts. `supabase/migrations/20270205101046_legal_1_0_terms_privacy_guidelines.sql` is generated by `scripts/build-legal-migration.ts` from `content/legal/` (an important change, so every member accepts again before posting), and `20270205101047_switch_over_date_of_birth_rules_on.sql` turns `date_of_birth_rules` and `parental_consent` on and `adults_only` off. `didit_live` stays off, so the `age_check_countries` stay closed. `supabase/seed.sql` puts `date_of_birth_rules` off and `adults_only` on again locally and in CI, because the seed personas and most tests make accounts with a year of birth only; the tests of the new rules switch them on for themselves.

**Scroll and the top bar's menus (BUGS, 12 Dec 2026).** `PageScrollRestoration` (`src/app/shell/`, rendered by `PageGates` and `StaffLayout`) scrolls the window to the top on each new page (not on Back or Forward, which the browser restores, nor for an address with a #part); React Router's `ScrollRestoration` was about 1 KB over the first-load budget. Menus focus their items with `focus({ preventScroll: true })` (`menuKeyboard.ts`, `MenuButton`, `MoreMenu`), because the sticky top bar sits inside the page's `scroll-padding-top` and a plain focus scrolled the page up. The visitor's Read, Write, Together and Classes menus open on mouse hover too (`opensOnHover`, `useHoverMenu.ts`), and only one menu is ever open: `useMenuState` sends a `menu-button:opened` document event as a menu opens, and every other open menu closes on it (BUGS-NAV-2). A chapter read while signed out reaches the Library after the sign-in: `useSavedPlace` keeps the place in localStorage (`src/features/reading/lib/placeBeforeSignIn.ts`, one place, a day at most) and `CarryPlaceAfterSignIn` (in `PageGates`) saves it through `save_reading_position()` once someone is signed in (BUGS-READ-1). Tests: `src/components/ui/MenuButton.test.tsx`, `src/app/shell/PageScrollRestoration.test.tsx`, `src/features/reading/lib/placeBeforeSignIn.test.ts`, `src/features/reading/components/CarryPlaceAfterSignIn.test.tsx`.

- **A map of the site for AI tools (GEO-1, Robert, 15 Dec 2026):** `/llms.txt` (`functions/llms.txt.ts`, logic in `server/llms-txt.ts`) is a short Markdown file in the llmstxt.org shape: the site's name from index.html, the home page's description from the CMS as a quote, a few facts and the rules for AI tools (interface text in `src/locales/<lang>/llms.json`, English used), then links with a line each: the main pages, every landing page (`llms_landing_slugs()`, the sitemap's step 3 rule, then `landing_page()`), the writing guides and help pages (`website_content()`) and the home page's questions. Only live pages search engines may list; a database read that fails leaves its section out and the file still answers. Locally `server/pages-functions-plugin.ts` answers it (`earlyAnswer()`). Tests: `server/llms-txt.test.ts`, `supabase/tests/database/530-geo-1-llms-txt.test.sql`.
- **One `<h1>` in every public page's first HTML (H1-1; Robert, 17 Dec 2026: search tools reported pages with no H1):** crawlers that don't run the app read only the words the Pages Functions put into the app's root, so every listed public page now carries its screen's own heading there as its one `<h1>`. A writer's story page gets its title (`storyHeadingHtml()` in `server/link-preview.ts`; a classic's contents list already had one), the sign-up and log-in pages their hero heading and lead line (`joinVisibleHtml()` in `server/join-head.ts`), a fully public space's thread its title (`threadHeadingHtml()` in `server/space-head.ts`), and `/classics` now has a head of its own (`functions/classics.ts` through `server/app-page-head.ts`, kind `classics`, with `titleExtras.classics` in `seo.json`). Pages search engines skip (invites, staff log-in, private spaces, chapters) get none. Tests: `server/link-preview.test.ts`, `server/join-head.test.ts`, `server/space-head.test.ts`, `server/app-page-head.test.ts`.
- **Titles and descriptions for pages that had none (FOOTER-SEO-1 part 2; Robert, 19 Dec 2026: "fill EVERY page's metadata"):** Search, a series and the shared parts of a story's plan went out with the product's name as their only title and no description. `server/search-page-head.ts`, `server/series-head.ts` and `server/sample-atlas-head.ts` now write the SEO doc's title, description, canonical link and heading into the first HTML through `server/plain-page-head.ts`, with the words in `src/lib/pageHeadWords.ts` (from `searchPages.json`, `plainPages`, so the screens use the same titles: `SearchPage`, `PublicSeriesPage`). A search with results says `noindex, follow`; a series or plan area visitors may not see says noindex; a database that can't be reached leaves the page as it was. Every other page takes its footer summary as its description once the app runs (`src/app/shell/pageDescription.ts`, called by `FooterPageSummary`), while the server's own description stays on the page it was written for (`arrivalPage` in `footerPageContext.ts`). Tests: `server/plain-page-heads.test.ts`, `src/lib/pageHeadWords.test.ts`, `src/app/shell/pageDescription.test.ts`.
- **Titles that name the work, and its credit in the reader (FOOTER-SEO-1 part 3; Robert, 19 Dec 2026):** `src/lib/workCredit.ts` builds a work's credit ("Letters by Ion Creangă, translated by Ana Vlad") and the two titles made from it, `storyPageTitle()` and `chapterPageTitle()`, which keep to 60 characters by dropping the site's name, then the translator. The server uses them in `pageTitle()` (`server/link-preview.ts`; the translator comes from `get_link_preview()`), the screens through `useWorkCredit()` (`StoryPage`) and `ChapterDocumentTitle` (`ChapterReading`, `TeaserPage`), so the first HTML and the browser tab agree. `ChapterReaderHeader` shows the credit under the chapter's heading, with the writer's name linked to the profile. The signed-in pages name their work in the same way through their own `documentTitle` texts. To keep the reader within its script budget, the texts only a shared link's visitor sees moved from `reading.json` to `sharedLink.json` (`registerSharedLinkTranslations.ts`). Tests: `src/lib/workCredit.test.ts`, `server/link-preview.test.ts`, `ChapterReaderPage.test.tsx`, `supabase/tests/database/564-footerseo3-link-preview-translator.test.sql`.
- **A passage of a poem keeps its lines (S1-E5-20; Robert, 23 Dec 2026):** a passage carries its shape in its line breaks, one line of the poem on each line and an empty line between two stanzas. In the database `passage_with_lines()` is the one place that decides which line breaks stay: every one in a chapter laid out as a poem or a play, and elsewhere only those the writer set (two spaces or a backslash at the end of the line, which is how the public-domain poems are stored). `landing_paragraphs()` → `landing_passage()` and `paragraph_excerpt()` → `writer_loved_lines()` use it. In the browser `src/lib/verseLines.ts` splits a passage into stanzas and lines, and `src/components/ui/PassageLines.tsx` draws it: use this component for every new place that shows a passage. A reader's selection keeps the lines in `tidyPassage()` (`src/features/sharing/lib/quoteSelection.ts`), the quote card draws them in `fitPassage()` (`quoteCard.ts`) and the forum quote writes them in `passageThreadBody()`. A link card quotes a poem's first line (`supabase/functions/link-cards/opening-line.ts`), and a shared passage's preview puts " / " between lines (`server/shared-passage.ts`). Tests: `supabase/tests/database/644-poems-keep-their-lines.test.sql`, `e2e/poem-passages.spec.ts` and the unit tests beside each file.
- **Emails and letters in the member's language (S1-E18-03; LEGAL thread, 23 Dec 2026):** a person gets every email in their own interface language, else in English, never in Romanian by default (LANG-1). The person's language is `profiles.locale` (for the public forms, the page's language); `profiles_keep_auth_email_language` copies each change to the account's sign-in data, so the emails Supabase Auth sends follow Settings too. In the server, `server/email-texts.ts` is the one list of languages that have their emails: a new language is its `email.json` and `statements.json` plus one line there, and a missing text falls back to English on its own. Builders read their words through `server/email-reader.ts`, which lays staff's changes over the file. In the database, `written_language_for()` returns the person's own language, `words_in_language()` picks a text from a setting such as `contact_topic_subjects` or `adult_work_closed_words` (English behind it), and `canned_reply_body()` does the same for a canned reply, whose other languages are in `support_canned_replies.other_languages` and are cleared when its English text changes. The staff page keeps a ticket's language as saved (S1-E18-23, `staffTicketFromJson()`), so `fillCannedReply()` fills a ready answer in the ticket's language, or in English where that language is missing. The fourteen ready answers and the two subjects of the age-check ticket have their words in ten languages since S1-E18-55. What a moderator types stays as typed. Tests: `server/email-texts.test.ts` (with a made-up third language) and `supabase/tests/database/620`.
- **Totals for the team, read with a key (S1-E1-17; TECHNOLOGY, SECURITY and PRIVACY threads, 23 Dec 2026):** migration `…101442_s1_e1_17_platform_totals.sql`. Two pg_cron jobs count and store (`count_platform_totals()` every night, `count_platform_sizes()` every hour, one row per question and day in `platform_total_answers`); `platform_totals(question_name)` checks the key in the header `x-platform-totals-key`, then reads the newest row and adds a line to `platform_total_calls`. `constant_writer_count()` is the one place that counts writers who write in 3 of 4 weeks. The question `reports_waiting` is the exception: `platform_total_reports_waiting()` counts it when asked, and it is never stored (S1-E10-44, migration `…101649_s1_e10_44_report_waits.sql`). Both switches start off. How to use it: `docs/runbooks/platform-totals.md`. Tests: `662-platform-totals.test.sql`.

## The quality check of the writing pages and Story Atlas (S1-E3-22, S1-E17-36, S1-E3-23)

- What a writer types stays as typed: `src/features/writing/lib/chapterEmphasis.ts` keeps an asterisk that isn't emphasis, `splitTags()` in `src/features/writing/lib/tags.ts` turns a typed or pasted list into one tag each, and `src/lib/forms/useUnsavedWarning.ts` asks before a reload loses a new story's answers.
- Story Atlas: every change of a story's plan ends in `useRefreshSectionCounts()`, so the side menu's numbers follow; a text the database refuses for an HTML tag or an unsafe link gives the save state 'refused' (`useAutosaveField.ts`), which says what to take out.
- Links between items are stored as `[[Name]]`. A page draws them through `CrossLinkText`; a place that holds only words (a card that is a link itself, a search result, a Word or PDF file) uses `withoutLinkBrackets()`.
- Tests: `e2e/writing-quality.spec.ts`, `e2e/atlas-quality.spec.ts` and the unit tests beside each file.
- The design repairs (S1-E3-23): an empty Story Atlas page draws one dashed box, `AtlasEmptyBox` (an icon, a sentence and a line that says what to do next). The story world's sections form has an address of its own, `/plan/s/<slug>/world?sections=1`, so a phone can go to it and back. The three way-back lines (`WritingBreadcrumb`, `ForumBreadcrumb`, `SpaceBreadcrumb`) draw through `src/components/ui/Breadcrumb.tsx`. The category cards of a new story are a radio group moved through with the arrow keys (`CategoryPickCards`). A label above a field is semibold in the heading colour in every form (`TextInput`, `Textarea`, `Select`, `LanguagePicker`). Tests: `e2e/quality-check-design.spec.ts`, `CategoryPickCards.test.tsx` and `Breadcrumb.test.tsx`.
- Quote cards in the apps (S1-E16-39): `ui/quotes/` in `apps/kotlin/shared/ui`. Chosen words in the reader → `QuoteCardWindow` → `QuoteCard`, which draws the card and keeps a copy in a graphics layer; the copy becomes the JPEG on the phone and never reaches us. The first Share or Save calls `make_quote_card()`, because each chapter gives one card. `platform/PhoneFile.kt` lends a file the app made to another app; books and quote cards both use it. The sentence iOS shows before a picture is saved comes from `appReader.json` through `InfoPlist.xcstrings`.
- Notifications on phones and tablets (S1-E16-42b and 42c): `PhoneNotifications` in `apps/kotlin/shared/data` keeps every rule: nothing starts before a yes, the question comes once after a follow, a no is final, and the address is sent again at each visit and deleted at switch-off and before signing out. Each phone brings its own `PhoneAddressSource` and connects it before the first screen: `GooglePhoneAddress` (`androidApp/…/notifying/`) and `ApplePhoneAddress` (`shared/ui/src/iosMain/…/notifying/`, with `PhoneNotificationsDelegate.swift`). `PhoneNotificationsGate` in `ui/notifying/` asks, `PhoneNotificationsGroup` is the switch in Settings › Notifications, and a pressed notification goes through `routeForNotification()` to its page. The database keeps the address through `save_phone_address()` and `delete_phone_address()`; an address is never logged.

## Names for characters (S1-E3-28)

- `/character-names`, a page for each language and a list for each letter: real first names with their meaning when we know it. Everybody may read them, and nothing about the reader is kept. The feature's own note, with who decides what, is `src/features/names/README.md`.
- The way of one answer: `functions/character-names/[[path]].ts` → `server/names-head.ts` (title, names and links in the first HTML) → `character_names_page()` or `character_names_list()` in the database. The screen asks the same function with the same words (`namesReadOf()` in `src/lib/characterNames.ts`), so `server/start-data.ts` can bring the answer with the page.
- The names are files in `content/names/`, loaded by the workflow "Load names" (`.github/workflows/load-names.yml`), never by a migration. `content/names/README.md` says how to add names and meanings.
- `/character-last-names` is the same for last names (S1-E3-34): `functions/character-last-names/[[path]].ts` passes the request on, `parseCharacterNamesPath()` reads the kind from the address, and `NamesKindContext` (`src/features/names/hooks/useNamesKind.ts`) gives it to every part of the page.
- Search by meaning (S1-E3-35): `NamesSearchForm.tsx` → `useNamesSearch.ts` → `search_character_names()`. The typed word is only in the request's body and nowhere else.
- "Use this name" (S1-E21-10): `UseNameLink.tsx` → `/plan/new-character?name=…` (`src/lib/newCharacterAddress.ts`) → `NewCharacterPage.tsx` in the Story Atlas → `create_story_character()`.

## Writing prompts (S1-E11-129)

- `/prompts`, a page for each kind of writing and each topic, and one for each prompt with the stories written from it. Everybody may read them, and nothing about the reader is kept. The feature's own note, with who decides what, is `src/features/prompts/README.md`.
- The way of one answer: `functions/prompts/[[path]].ts` → `server/prompts-head.ts` (title, prompts and links in the first HTML) → `prompt_library_page()`, `prompt_library_list()` or `library_prompt_page()` in the database. The screen asks the same function with the same words (`promptsReadOf()` in `src/lib/promptLibrary.ts`), so `server/start-data.ts` can bring the answer with the page.
- The prompts stand in the table `writing_prompts` with the kind `library`, beside the weekly and campaign ones, so a story keeps its prompt in the same column. They are a file in `content/prompts/`, loaded by the workflow "Load prompts" (`.github/workflows/load-prompts.yml`), never by a migration.
- `src/lib/useAnswerOnPress.ts` keeps the last answer of a "Surprise me" button on screen until the next one is here; the names' pages use it too.

### The three kinds of card (S1-E20-08a)

- A new page or block never builds a box by hand. It picks from `src/components/ui/`: `BoxCard` (a group that belongs together), `TintCardRow` with `TintCard` (up to three invitations, each another color) or `LinkRows` (one of many in a list, the whole row is the link).
- While the block waits it shows `CardLoading`, with nothing in it `CardEmpty`, and when the read failed `CardFailed`, whose button calls the query's `refetch`. Their few words are in `cards.json`, which the page loads only when such a card shows. All of them stand on `/design`.
