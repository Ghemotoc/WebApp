# Definition of Ready and Done

> Source: CTO pack, fact-checked 17 Oct 2026. The master plan's Decisions made tab wins if they differ.

## 2. Definition of Ready and Definition of Done

### 2.1 Definition of Ready (before a story goes to Claude Code)

- [ ] The story has an ID, a role, a goal and a benefit.
- [ ] Acceptance criteria are written in Given/When/Then and each one can be tested.
- [ ] Priority and size are set; any story sized L is split into M or S stories first.
- [ ] Dependencies are done and merged, or the story says how it stubs them.
- [ ] No **OPEN** decision blocks it, or the open point sits behind a feature flag with a safe default.
- [ ] Data touched is listed: new tables or columns, who can read and write each, and whether it is personal data.
- [ ] The back-end pieces it needs are named from section 1.7: the real ones are merged, and each mocked one names its mock (seed, fixture, MSW handler or stub) and the story that makes it real.
- [ ] Legal and compliance notes are read; if the story adds a new kind of personal data, a new processor or a new user-content type, the privacy and moderation impact is noted.
- [ ] Romanian and English copy is drafted, or the story says the copy will be drafted in English and translated before release.
- [ ] Analytics events, if any, are named in `docs/analytics-events.md`.
- [ ] Designs or a short description of the screen exist for anything visual.
- [ ] Target platforms are stated (web, desktop, iOS, Android, admin).

### 2.2 Definition of Done (before a story is merged)

**Code quality**

- [ ] TypeScript strict passes with no `any` added; ESLint and Prettier pass.
- [ ] Code follows the conventions in `CLAUDE.md`; no dead code or commented-out blocks.
- [ ] A junior developer can read and change the code without help: it follows the "Code" part of `CLAUDE.md`, comments included, and passes the ESLint limits.
- [ ] Errors are handled and shown to users in plain words, in both languages.
- [ ] Generated database types are up to date (`npm run types:check`); no hand-written copies of table, enum or function types.

**Tests**

- [ ] Each acceptance criterion has at least one automated test (unit, database or end to end).
- [ ] Every new or changed RLS policy has an allowed and a denied pgTAP test.
- [ ] All CI checks are green.

**Accessibility (WCAG 2.2 AA)**

- [ ] axe reports no serious or critical issues on changed screens (one exception: the contrast of UN goal 5's card on About us, marked `data-contrast-exception`; Robert, 22 Dec 2026, 20:33 UTC).
- [ ] Everything works by keyboard alone, with a visible focus indicator.
- [ ] Every control has an accessible name; images have alt text; contrast meets 4.5:1 for text and 3:1 for interface parts.
- [ ] Touch targets are at least 24 by 24 pixels; dragging has a button alternative.
- [ ] Changed screens checked with one screen reader (VoiceOver, TalkBack or NVDA) and at 200% zoom.

**Design**

- [ ] The changed screens follow the design lines in `CLAUDE.md`, and their tests are green.

**Privacy**

- [ ] No new personal data, or the record of processing, privacy notice and retention schedule are updated in the same pull request.
- [ ] No personal data in logs, error reports or analytics.
- [ ] Under-18 defaults checked for anything social.
- [ ] Every new table for user content or user actions has a not-null `user_id` referencing `profiles.id`, and public views leave the user ID out (section 1.6).
- [ ] Any new processor has a data processing agreement and is added to the processor list.
- [ ] The website never promises more than the published legal pages: the FAQ, the About us page and the home page say only what the published Terms, Privacy notice and Community guidelines say, and where they differ the legal page wins and the website row is fixed. Any change to a legal draft (`content/legal/`, both languages, or `after-the-invited-test.json`), or any switch that brings hidden legal lines back (age check, parental consent, ad network, payments), gets a FAQ check in the same release: check each promise in `content/legal/promises.json` against the change, fix the rows it lists, then run `npm run promises:stamp`. `scripts/legal/legal-promises.test.ts` fails the build until the register is stamped, and `supabase/tests/database/462-faq-matches-legal-pages.test.sql` fails when live website copy brings back a dropped promise (Yoti, the waiting list, invitation-only joining, sponsors paying, blocked AI crawlers) (Robert, 4 Dec 2026; FAQ-LEGAL-1).

**Security**

- [ ] No secrets in code; the service role key is used only in edge functions.
- [ ] User input is validated with zod and sanitised before display.
- [ ] New actions are rate-limited where they could be abused.
- [ ] Staff-only actions check the role in the database, not just the interface, and write to the audit log.

**Internationalisation**

- [ ] All interface strings in the `ro` and `en` locale files (admins may override them from the admin site, S1-E11-18); website page text (home page, questions, help, notices) only in the CMS, never in the locale files (decided 17 Oct 2026, 19:14 to 19:19); no hard-coded text.
- [ ] Interface copy says things once: no "All", possessive pronouns or filler words ("please", "just") unless the sentence needs them to be understood, and no eyebrow unless it adds information found nowhere else on the view, so none that repeats its heading, the page or the menu group (Robert, 9 Nov 2026, COPY-1; 14 Dec 2026, 09:17 UTC, EYEBROWS-1). A fact stands in the line under the heading instead, and the label style is only for the one name a block has: a real heading, a legend or a form label. `src/test/designRules.test.ts` fails the build on any other small label, and its list of old ones only shrinks (S1-E20-21).
- [ ] Dates, numbers and plurals use locale-aware formatting.

**Small numbers**

- [ ] A count that readers see uses `hasSome()` (`src/lib/publicCounts.ts`): it shows from the first one on, a forum's counts from five threads on, and never as a zero with its label. A writer's own pages show exact numbers, zero included. A page never explains what it lacks: an empty list is one sentence and one thing to do, without an apology (S1-E20-02).

**Analytics**

- [ ] Events fire as listed in the catalogue and carry no personal data.

**Moderation hooks**

- [ ] Any new user-content type is registered as reportable, has a report button and can be removed, restored and audited by moderators.
- [ ] Removed content triggers a statement of reasons.
- [ ] Blocks are respected everywhere the new feature shows people or content.

**App store compliance**

- [ ] Works on every target platform for the story (or the gap is ticketed).
- [ ] No external purchase link or button in iOS storefronts where it is restricted.
- [ ] Nothing breaks reporting, blocking, account deletion or the published contact details.
- [ ] Privacy labels and the data safety form still match what the app collects.

**Documentation**

- [ ] `docs/` updated where behaviour changed (architecture, runbooks, help page).
- [ ] No docs drift: search `docs/`, `CLAUDE.md` and the README files for the names, numbers and file paths this change touched (a function, a limit, a route, a story ID), and fix every line that no longer matches. A doc that says something the code no longer does is a bug (CLAUDE.md, Readable code; QA-5, finding A4).
- [ ] A new ADR if the story made an architectural decision.
- [ ] The pull request description lists the story ID, what changed, how it was tested and any follow-up.
