# Join prompt for visitors

Board A19 of the website new look (Robert asked on 9 Dec 2026 and approved it with changes on 10 Dec 2026, 10:14 UTC; copy pass canvas Version 40): one dialog over public reading pages that leads a visitor who isn't logged in to a free account. Five real covers, "Keep every story you start", one line, the staff's promotion line, Join free, "or join with" and the logo tiles, "Already a member? Log in", and "Not now" last. No close cross. Built as the A19 feature pull request after the page bundles (board-fixes row "New look A19 join prompt for visitors").

- `api/joinPrompt.ts`: reads `join_prompt_now(language)`, the promotion line live now (English when the language has none) and five covers at random (classics and staff picks rated All ages by writers aged 18 or over).
- `api/joinPromptAdmin.ts`: Staff › Website › Join prompt: list, save and remove promotion lines (`admin_*` functions, audit log).
- `lib/joinPromptRules.ts`: when it may open. Reading pages only (a story, the reader, Discover, Classics, Search, a profile, a series, the forums; never the landing page, joining, legal, help or a form), once a visit, after 60 seconds or on the second page, in the reader only once the chapter's end is in sight, never while the visitor types. "Not now" keeps it closed for 3 days; after the third it opens only through `askToJoin()`.
- `lib/askToJoin.ts`: a window event any page may send when a visitor tries something that needs an account (no caller yet).
- `hooks/useJoinPromptTiming.ts`: the timer, the chapter-end watch and the memory (sessionStorage for the visit, localStorage for "Not now"; nothing is sent anywhere).
- `hooks/useJoinPromptPromotions.ts`: the staff tab's data.
- `components/LazyJoinPromptHost.tsx`: mounted by `AppLayout` on every page; loads the rest only for a visitor while the flag `join_prompt` is on.
- `components/JoinPromptHost.tsx`, `JoinPromptDialog.tsx`, `JoinPromptCovers.tsx`, `JoinPromptSocialLinks.tsx`: the dialog. The logo tiles link to the Join page, which asks for the date of birth first.
- `components/staff/JoinPromptTab.tsx`, `JoinPromptLineForm.tsx`: Staff › Website › Join prompt.
- Text: `src/locales/{en,ro}/joinPrompt.json` (the dialog) and `websiteAdmin.json` › `joinPrompt` (the staff tab).
- Tests: `supabase/tests/database/491-join-prompt.test.sql`, `lib/joinPromptRules.test.ts`, `e2e/join-prompt.spec.ts`. The seed keeps the flag off, so the older end-to-end tests see pages without the dialog.
