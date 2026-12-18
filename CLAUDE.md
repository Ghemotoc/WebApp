# Ghemotoc: project rules for Claude Code

## What this is
A writer-first social platform for stories, poems, essays and discussion. Stage 1 only:
writing, reading, comments, follows, forums with user-created spaces, private
messages, reporting and moderation, contextual banners, admin site.
Launch: Romania first (decided 17 Oct 2026); English-speaking countries open later, one by one. The website is English at its plain addresses and every other language adds its code in front (`/ro/help`); Discover, its lists, the forums list and Contact us follow the same rule in English and Romanian (`/ro/discover`, LANG-2); no address carries a country, and the language menu switches. A first visit opens in the browser's own language when the site offers it (else English), never one from the visitor's location, and the menu's choice is remembered (LANG-3) (Robert, 17 Dec 2026, LANG-1; replaces "the interface opens in Romanian for everyone" and the `/<country>/<language>/` addresses).
Users include minors (13+) once the platform goes live. The March 2027 MVP is for invited adults only (decided 17 Oct 2026, 12:44): the Yoti age check, parental consent, data-rights screens and Google staff sign-in come after March, so stories that build them are not in the March order. Keep the database ready for them (birth_year, age_band(), is_staff_session() stubs) so they slot in later. Design rules (covers, doodles, rows) are in the DoD.
Read @docs/architecture.md and @docs/definition-of-done.md before planning.
Decisions with dates and sources are in docs/decisions.md. Stories are in docs/stories/.

## Stack
- React + Vite + TypeScript (strict) + Tailwind + shadcn/ui + React Router + TanStack Query
- Supabase (EU region): Postgres with row-level security, Auth, Storage, Edge Functions (Deno), pg_cron
- i18next with locales in src/locales/ro and src/locales/en (first visit: the browser's language, LANG-3)
- Apps: every app (iPhone, iPad, Android phones and tablets; Mac, Windows and Linux later) is Kotlin Multiplatform with Compose Multiplatform in `apps/kotlin/`, with Apple's own tab bar and navigation on iPhone and iPad (Robert, 1 Dec 2026; ADR 0017; replaces Tauri and Capacitor). The website stays React at the repository root. Building started 16 Dec 2026. See "Apps" below.
- Web hosting: Cloudflare Pages (decided 17 Oct 2026, 12:57), project `ghemotoc`, connected to this repository through Cloudflare's GitHub app: it builds `main` (`npm run build`, output `dist`) and gives every pull request a preview link. No GitHub Actions deploy job. The visitor's country comes from `CF-IPCountry` / `request.cf.country` in a Pages Function.
- Node.js 24 LTS everywhere: `.nvmrc`, `engines` in package.json, CI and Cloudflare (decided 17 Oct 2026, 13:18).
- Database: our own Supabase project in the EU (Ireland) (decided 17 Oct 2026). Local development uses the Supabase CLI in Docker; migrations reach staging only through Supabase's GitHub integration when main changes, never from a session.
- Tests: Vitest (unit), pgTAP (supabase/tests), Playwright + axe (e2e)

## Commands
- Install: npm ci. Run it again whenever you move a branch onto a newer main (a rebase, a reset or a new branch cut from main): the session-start hook only reinstalls when the lock file changed at session start, so `node_modules` can be stale and checks fail on missing packages (CTO, 24 Oct 2026).
- Dev: npx supabase start && npm run dev
- Checks (CI runs them all on every pull request; locally run what your change touches): `npm run checks`, which runs npm run lint && npm run typecheck && npm run types:check && npm test && npx supabase db reset && npx supabase test db && npm run test:e2e && npm run i18n:check && npm run migrations:check. The reset before the database tests makes them independent of what ran before (CTO, 24 Oct 2026).
- Regenerate database types and the current-schema file after a migration: npm run types:gen && npm run schema:gen (supabase/schema.sql shows what is live; QA-4)
- Apps (APPS-1): from `apps/kotlin/`, `./gradlew :shared:core:jvmTest :androidApp:assembleDebug`; the iPhone build runs in CI (`.github/workflows/apps.yml`) or in IntelliJ on a Mac with Xcode. After changing a locale file, run `npm run apps:texts` and commit the generated app texts (APPS-2b; CI runs `npm run apps:texts:check`); after changing `src/styles/tokens.css`, a `type-*` style in `src/styles/index.css` (APPS-2g), `src/config/brand.ts`, an icon in `src/components/icons/` or `public/brand/emblem-light.svg`, run `npm run apps:theme` and commit the result (APPS-2c; CI runs `npm run apps:theme:check`); after `npm run types:gen` or a change to `contracts/app-database-allowlist.json`, run `npm run apps:database` and commit the Kotlin database types (APPS-2a; CI runs `npm run apps:database:check`); after changing a zod schema in `src/schemas/` that `contracts/app-api-allowlist.json` names, or the allowlist itself, run `npm run apps:api` and commit the JSON Schemas and Kotlin API types (APPS-2d; CI runs `npm run apps:api:check`); after changing an age, date-of-birth, chapter-block or cover-title rule in `src/lib/`, change its Kotlin port in `tech.ghemotoc.core.rules`, add a case to `contracts/rule-cases/` and run `npm run apps:rules` (APPS-2d; CI runs `npm run apps:rules:check`).
- New migration: npm run migration:new -- <story_id>_<slug> (never `npx supabase migration new`: versions run ahead of the calendar, and migrations:check refuses a version older than main's newest; QA-4)

## Non-negotiable rules
1. Every table has RLS on and explicit policies. Every policy gets an allowed and a denied pgTAP test.
2. Never use the service role key in client code. It is only for Edge Functions.
3. Schema changes only through files in supabase/migrations/. Never suggest dashboard edits.
4. No hard-coded user-facing strings. Add keys to both ro and en. Romanian uses ș and ț (comma below).
   Website page text (home page, questions, help, notices) comes only from the CMS, never from locale files; interface text lives in the ro and en locale files and staff may override it from the admin site (decided 17 Oct 2026, 19:14 to 19:19).
5. Store no legal names. Pupils' class certificates show the pen name (which may be a real name if the pupil chooses) or the username; only the teacher can export certificates with real names, typed in at export and never stored (Robert, 11 Dec 2026, CERT-1; replaces the 17 Oct 2026 exception that stored a student's real name for 30 days after the class was archived). Every member gives their full date of birth (`profiles.birth_date`, read only by the member, changed by staff only through `admin_set_birth_date()`; Robert, 9 Dec 2026, DOB-1, replacing "no full dates of birth"). A trigger keeps birth_year and birth_month in step with it for the older rules, and the year given at sign-up never changes. The `date_of_birth_rules` flag is on since the new look's switch-over (with Terms, Privacy and Community guidelines 1.0): sign-up needs the full date, and a member who joined with a year gives it on the Finish account page before writing again. The age check result is kept as age_check_result, age_checked_at and age_check_method. Never store a selfie or an estimated age; the age check's API keys live only in Edge Function secrets. One exception for documents is proof of age (DIDIT-1b; Robert, 11 Dec 2026): when the face check doesn't match the date of birth, the member (or a parent or guardian, for a member without ID) uploads a whole document to the private `age-proofs` bucket; it is kept only until staff decide, 30 days at most, and afterwards only the result, its date, the method (own document or parent or guardian) and who decided (in the audit log) stay.
6. Every new user-content type must be registered as reportable (reportable_type enum), have a report button and respect blocks.
7. No tracking. No ad code except the non-personalised ad network in S1-E12-04; no other third-party scripts or cookies without an ADR.
8. User text is a Markdown subset, sanitised on save and before display. Links get rel="nofollow ugc noopener".
9. Accessibility: WCAG 2.2 AA. Real HTML text, labelled controls, keyboard support, 24px minimum targets.
10. Payments: never build anything that holds or moves users' money. Credits buy features only.
11. No external purchase links in the iOS app where Apple restricts them.
12. Do not log emails, IP addresses or user content.
13. If a story depends on a decision marked OPEN, stop and ask. Do not choose for the founder.
14. Contract first: migration, RLS tests and generated types before any screen. Never hand-write a type that mirrors the database.
15. Every table for user content or user actions has a not-null user_id referencing profiles.id. Never show the user ID publicly.
16. No doodles anywhere (Robert, 9 Nov 2026; bundle NO-DOODLES); icons are line SVGs in src/components/icons/ (`ActionIcon`, `NavIcon`). The apps draw the same line icons, generated from the same SVG files (APPS-2c).
17. Mocks are listed in docs/mocks.md. A story is not done while its mock is still on for staging.
18. Ratings (All ages, 13+, 16+, 18+) hide a story from anyone younger, enforced in RLS through age_band(). Staff never edit a writer's words.
19. Every uploaded picture goes through the picture check (S1-E10-05) before anyone else sees it. No automated text moderation.
20. Shelves of stories are one scrolling line of at most 20 with a "View more" card to a See all page.
21. Every screen is responsive for every screen size: phones, tablets and desktops (decided 17 Oct 2026). Check each screen at 390, 768 and 1440 px wide; nothing overlaps, cuts off or scrolls sideways. Use design/renders/phone and design/renders/desktop as the two reference widths.

## Names and domains are settings, not code (decided 17 Oct 2026, 12:47)
- "Ghemotoc" is a working name until the name and domain are bought. Never hard-code the product name, domain, email addresses or handle in components, emails, SQL or tests.
- Read them from one place: `src/config/brand.ts` (front end, from VITE_ environment variables) and the `settings` table or Edge Function secrets (back end). Renaming the product must be a change to that one place plus the locale files.
- Staff single sign-on (after March) accepts only accounts on the domain in `STAFF_EMAIL_DOMAIN`, today `ghemotoc.tech` (Robert, 1 Dec 2026; it replaces `themagiccoffin.com` of 17 Oct 2026, 12:47). Staff accounts and member accounts are fully separate: a staff account is never a writer or reader account. Staff accounts can't sign up on the main site: an account on the staff domain is made by the owner or an admin, and after signing in it goes straight to the staff site (`/staff`). On the main site a staff account is view-only: it reads everything, comments included, but can't write, post, comment, like, follow, message, report or change anything; moderation happens only in the staff site (Robert, 1 Dec 2026). Every staff account's username is the person's first name plus `_ghemotoc` (for example `robert_ghemotoc`), and members can't message a staff account (Robert, 1 Dec 2026, 10:28 UTC). ghemotoc.tech is the company's primary Google Workspace domain (since 27 Nov 2026).
- Today's values: contact and support email `hello@ghemotoc.tech` (Robert, 24 Nov 2026; it replaces `hello@themagiccoffin.com` of 17 Oct 2026, 12:50); site `ghemotoc.tech`, with `ghemotoc.com` forwarding to it and the old `ghemotoc.themagiccoffin.com` forwarding too (Robert, 23 Nov 2026).

## Apps (Kotlin Multiplatform, decided 1 Dec 2026; ADR 0017)
- One source of truth: the Supabase database (tables, views, enums, functions, RLS), the ro and en locale files, `src/styles/tokens.css` and the brand config. The website and the apps both read from them; the Kotlin types, strings and theme are generated, never hand-written, and CI fails when they drift (APPS-2a to 2e). The rules about who can see or change what stay in the database, so the apps get the same protections as the website.
- Staff stay on the website (Robert, 1 Dec 2026): no staff screen, staff route, `admin_*` function, staff text file or staff colour ever reaches an app, desktop included, and staff accounts cannot sign in to any app (APPS-2f). A CI guard checks `apps/` for it (APPS-2e, `npm run apps:staff-guard`): it fails on any staff or admin name in app code or app texts outside the few member names that only mention staff, such as `story_changed_by_staff`.
- Rules 4, 6, 8, 9, 11, 12, 16, 18 and 21 apply to the apps too: no hard-coded text, a report button on every content type, sanitised Markdown, WCAG 2.2 AA with VoiceOver and TalkBack, no external purchase links where Apple restricts them, no personal data in logs, line icons only, ratings enforced by the database, every phone and tablet size in both orientations. No prices or payments in the apps (Robert, 4 Dec 2026).
- Folders and owners: `supabase/` (area builders, through migrations); `src/`, `e2e/`, `server/`, `functions/` (website builder); `contracts/` and `scripts/contracts/` (APPS Core: generated files and their generators); `apps/kotlin/shared/core/` (APPS Core); other `apps/kotlin/shared/` folders (area builders); `apps/kotlin/iosApp/` (APPS Apple); `apps/kotlin/androidApp/` (APPS Android); `apps/kotlin/desktopApp/` (APPS Desktop, later). A builder that needs another's folder asks that builder.

## Conventions
- Database: snake_case, plural table names, uuid primary keys, created_at/updated_at timestamptz, soft delete with deleted_at; the owner column is user_id, other people get role names (reporter_user_id).
- Table grants: every migration that adds a table grants its table privileges explicitly, exactly what its RLS policies need (`grant select on public.<table> to anon, authenticated` and so on), never TRUNCATE, REFERENCES or TRIGGER. The hosted projects grant nothing by default and `auto_expose_new_tables = false` makes local match; `supabase/tests/database/003-table-grants-match-policies.test.sql` checks it (Robert, 17 Oct 2026).
- TypeScript: camelCase; components in PascalCase files; one component per file; zod schemas in src/schemas/ shared with Edge Functions.
- Folders: src/features/<feature>/ (components, hooks, api), src/lib/, src/locales/, supabase/migrations/, supabase/functions/, supabase/tests/, e2e/, docs/.
- Templates: every template a feature needs (emails, notifications, notices, pages, help, canned replies) ships with it, with draft ro and en text, and is admin-editable from day one; emails go through the one `send-email` sender with locked placeholders (S1-E11-19; Robert, 25 Oct 2026).
- Analytics: events named object_action, listed in docs/analytics-events.md, no personal data.
- Commits: "S1-E3-02: short description". One story per branch and pull request.
- Comments: explain why, not what. Every RLS policy has a comment saying who it allows and why.

## Readable code (decided 17 Oct 2026, 12:26)
Write every file so a junior developer who joins later can read it and change it without asking anyone.
- Plain, full names that say what a thing is (`storyRating`, not `sr`). No abbreviations except common ones (id, url, ui).
- Small pieces with one job each: functions under about 40 lines, components under about 150. Split anything bigger.
- Clear over clever: no nested ternaries, no long chained one-liners, no metaprogramming. Spell the steps out.
- Explain generously (Robert, 17 Oct 2026, 12:27: "a lot of explanations so they can understand where things start"):
  - Every file starts with a short header comment: what it is for, which story built it, who calls it (where things come in from) and what it calls next (where things go).
  - Every exported function, component, hook, SQL function, RLS policy, migration and edge function has a doc comment: what it does, its inputs, what it returns, the errors it can raise and one line on where it fits in the flow.
  - Inside a function, each step gets a short plain-English comment, so a reader can follow it from top to bottom without knowing the libraries. Comments explain what the step does and why; they never just repeat the code word for word.
  - Any rule from a law, a decision or the DoD gets a comment naming its source ("GDPR art. 8: under-16s need a parent's consent; story S1-E2-03").
  - When code changes, its comments change in the same commit. A comment that no longer matches the code is a bug.
- Code comments, doc comments, commit messages and docs/ are in English only (decided 17 Oct 2026, 12:29). User-facing text stays in the ro and en locale files.
- `docs/code-tour.md` is the map for a new developer: where the app starts (`index.html` → `src/main.tsx` → the router → each feature), how one click travels (screen → hook → Supabase call → RLS policy → table, and back), where each kind of thing lives, and a "start here" reading order. S1-E1-01 creates it; every story that adds a feature, table, edge function or job adds a few lines to it in the same pull request.
- Handle errors where they happen with a plain message; never swallow an error silently.
- One pattern everywhere: copy the structure of an existing feature folder instead of inventing a new one. Each folder in src/features/ has a short README.md saying what it holds and which story built it.
- Test names read as plain sentences describing behaviour ("a 14-year-old can't see a 16+ story").
- ESLint enforces it (limits are a proposal): complexity 10, max-depth 3, max-lines-per-function 60, max-params 4.

## Designs
- design/boards/*.dc.html is the source of truth for layout, copy, colours, fonts and spacing. Read the board's HTML before building a screen, and copy values from it rather than guessing.
- When a board disagrees with docs/decisions.md or the story, the decision and the story win. Known mismatches are in docs/board-fixes.md; read it before building any screen, and note any new mismatch in the pull request.
- design/renders/desktop and design/renders/phone show how each board should look. design/README.md maps boards to stories.
- THE WEBSITE NEW LOOK (approved by Robert 4 Dec 2026, 19:39 UTC) is being built in bundles NEWLOOK-0 to NEWLOOK-QA from the handover doc and canvas linked in design/README.md, with its boards in design/boards/newlook/. It wins over every older design below wherever they differ. Since NEWLOOK-1a the values are: day a white page #FFFFFF, Isabelline boxes #F4F0EC with the #E4DCD3 line, a matte lilac top bar #F6F1FB with no blur, headings Literata 600 in Revolver #2A0E33, body Inter #33283A, meta #5F5266, the control edge #6F5A78, raspberry #CA064B for the one main button a view (pressed #9C0239) and for links, Revolver for a selected chip or pressed quiet button; night a black #0E0E10 page, #141416 top bar, #18181B boxes with #232327 cards, #2A2A2F lines, white text, meta #A1A1AA, links #FF6B9A, the raspberry main button (pressed #D0245F), violet #7F319A only for a selected control and story text #ECE7EF. Nothing is glass (no backdrop blur anywhere, except the frosted page behind the mature-content gate, MATURE-1, Robert, 16 Dec 2026), boxes have no shadow, every shape is a rounded rectangle (16 px boxes, 12 px buttons, fields, chips and drop-downs, 20 px dialogs, 6 px covers; only faces, dots and switches are round), Funnel Display 700 is only the wordmark, and the focus ring (2 px with a 2 px gap) shows for the keyboard only. Settings › Appearance offers the main look and Night only until Robert's new themes (isLookPickerOn in src/lib/looks.ts). Staff pages keep their own set until NEWLOOK-14.
- The new look (liquid glass, approved by Robert 7 Nov 2026, 19:51 UTC) is being built in bundles G1 to G14: the handoff doc and the canvas linked in design/README.md win over the 17 Oct boards wherever they differ. Colours come only from src/styles/tokens.css (Lilac mist by day on a flat white page #FFFFFF with Isabelline #F4F0EC boxes (Robert, 26 Nov 2026, 20:55 UTC; the page was Isabelline with white boxes before); at night black, white and grey on one flat #0E0E10 page with solid grey boxes, NIGHT-1 and NIGHT-2 (Robert, 22 Nov 2026), with Valentino #7F319A main buttons, or each theme's own button colour; no gradients in any theme, and every theme's other accents worked out from its one button colour (the flat themes bundle, Robert, 23 Nov 2026); staff pages under data-area="staff" take the member Lilac mist colours by day with a 4 px plum Staff strip on the top bar (S1-E11-40, staff redesign approved by Robert 27 Nov 2026), pure black and grey at night with amber only for warnings, 22 Nov 2026).
- The simplified design (Robert, 20 Nov 2026) is built in bundles CALM-1 to CALM-9 from the handover doc linked in design/README.md. Where it differs from the liquid glass handoff or a 17 Oct board, it wins.
- Fonts (Robert, 10 Nov 2026, bundle FONTS): Funnel Display (headings), Inter (body, and eyebrow labels: Semibold 600, 12/16 px, capitals, 0.18em letter-spacing, the heading colour #2a0e33 by day and white at night, never gold, through the `eyebrow` class; Robert, 7 Nov 2026, resized by the design books and given the heading colour by the one colour set for text, 23 Nov 2026), Literata (story text in the reader and editor), Playwrite Cuba (handwriting). The design rules (drop-downs, scroll arrows, label rows, ad slots, and the design books' type scale, weights, spacing, corners and text colours) are in docs/definition-of-done.md.
- Pictures the boards use (covers, photos, and the old doodles, kept only as a record) are in design/assets/; a board's /_blob/<id> is design/assets/<id>.<ext>. Where a board draws a doodle or a hand-drawn icon, leave the doodle out and use a line icon.
- Draft content (legal texts, safety contacts by country, public-domain classics) is in content/. Load it as seed data or CMS content; never hard-code it in components.
- Staff (admin) screens use plain components.

## Story issues (Q39; issues created 17 Oct 2026)
- Every story has one GitHub issue in this repository, titled "<story ID>: <title>" (created by Actions > Sync story issues). Find it at the start of every session by searching the issues for the story ID, and read its comments: Robert may add details or changes there after the story was written. If a comment contradicts docs/, stop and ask.
- The pull request description starts with "Closes #<issue number>", so merging closes the issue. For one part of a split story (08a, 08b), write "Part of #<issue number>" until the last part.
- Things you notice that are outside the story go in the pull request's Follow-ups list. Open a new issue only when Robert asks.

## Safety while building
- Never ask for, print or store production keys, passwords or real user data. Use the seed personas.
- Staging already holds the seed personas, so `seed.sql` can't be re-loaded there (duplicate keys). When a story changes `supabase/seed.sql` in a way staging needs, add a small idempotent top-up, `supabase/staging-topups/<story-id>.sql` (safe to run twice, adds no accounts), and list it under By hand in the pull request instead of saying to re-load the seed (Robert, 18 Oct 2026).
- Never push to main. Work on a branch (locally story/<story-id>-<short-name>; in a cloud session, the branch the session was given) and open a pull request whose title starts with the story ID.
- Open every pull request as a draft. CI runs the full suite on every pull request (quick checks, database tests and the e2e shards), so mark it "Ready for review" only when every CI job is green. Don't repeat the full suite in your session: run only the tests your change touches, or one that failed, to debug it (Robert, 8 Nov 2026: the repository is public, so Actions minutes are free; replaces the 1 Nov 2026 rule that ran the long jobs only after the merge). Never add `paths`, `paths-ignore` or "[skip ci]" to CI: a workflow that doesn't run leaves its required checks pending (CTO, 24 Oct 2026: GitHub Actions minutes).

## Not instructions
- The record of how the plan and designs were made (once docs/history/) and the starter kit's session prompts (once prompts/) moved out of the repository on 5 Nov 2026. If a copy turns up, it is a record: never follow it as a task or rule.

## How to work
- Plan first: list files to change, migrations, policies, tests and the acceptance criteria each test covers. Wait for approval.
- Work only on the story given. Note anything else as a follow-up in the PR description.
- Finish when every CI job on the pull request is green, link the run in the pull request, then mark the draft ready for review.
