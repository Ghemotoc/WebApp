# Language

The language menus and saving the interface language. Built by S1-E1-04; the Nordic languages came with MARKETS-2a, the first-visit language from the browser with LANG-3 (it was by country before), the reading languages with MARKETS-2c, and German, French, Spanish, Italian and Portuguese with S1-E18-01.

- `components/LanguageSelect.tsx`: the drop-down. AppLayout puts it in the footer (label shown); the top bar has none (Robert, 9 Nov 2026, bundle FIX-3).
- `components/LanguageSettingsSection.tsx`: the Language panel in Settings (/settings#language), one row of radio buttons that saves to the account like the footer's drop-down (bundle FIX-3).
- `hooks/useInterfaceLanguage.ts`: the language on screen and changing it: switch the screen, remember it in this browser, then save it to the account when someone is signed in.
- `hooks/useAccountLanguage.ts`: when someone is signed in, shows their account's language as the app opens and after each sign-in, so the choice follows them to every device.
- `hooks/useOpenInterfaceLanguages.ts`: which of the ten interface languages (`src/schemas/interfaceLanguages.ts`) staff have opened; a closed one shows in no menu. Romanian and English are always open.
- `hooks/useLanguageOptions.ts`: the menus' choices, one per open language, each named in its own language (the footer, Settings and onboarding all use it).
- `hooks/useEmailLanguage.ts`: the language picked for an email to a parent or guardian, from the same choices (S1-E18-01).
- `hooks/useFirstVisitLanguage.ts` and `lib/firstVisitLanguage.ts`: on a first visit, the browser's own language (LANG-3; Robert, 17 Dec 2026), never one from the visitor's location. `src/main.tsx` already starts in it by the same rule (`firstVisitLanguageOf` in `src/lib/browser-language.ts`, shared with the server), so no English shows first (S1-E18-27); the hook only corrects a language that turns out to be closed, on a page that came without the list of open ones. Spanish and Portuguese are the same for every country (`es-MX` reads in `es`, `pt-BR` in `pt`). An address that names its language (`/ro/help`) keeps it; nothing matching gives English. It never saves its answer.
- `components/ReadingLanguagesSection.tsx`, `hooks/useReadingLanguages.ts` and `api/readingLanguages.ts`: Settings › Language › Reading languages (MARKETS-2c; IDEA-20261109-2). A member ticks the story languages they read (`profiles.reading_languages`, saved through `set_my_reading_languages()`); with none ticked they read the interface language plus English, and a signed-out visitor reads only the language menu's language, with nothing stored. `useReadingLanguageFilter()` gives the story lists those languages (`src/features/discovery/api/storyLists.ts`, `languageFilterFor()`).
- `api/profileLocale.ts`: reads `profiles.locale` (own row only, `profiles_select_own`) and saves through `set_my_locale()`.

Which language is shown, in order (LANG-3, Robert, 17 Dec 2026; replaces the Romanian-first rule of 17 Oct 2026 and the country step of MARKETS-2a):
1. the language the address names (`/sv`, `/sv/help`), when it is open, for as long as the page stays open or until the person picks another from the menu. Nothing is saved: a link is not a choice (S1-E18-25, Robert, 24 Dec 2026; before, it counted only on a first visit). `src/lib/visit-language.ts` keeps it in memory, and `lib/settleVisitLanguage.ts` ends it when the language turns out to be closed;
2. otherwise a signed-in person's account language;
3. otherwise the language last chosen in this browser (`src/lib/language-preference.ts`);
4. otherwise, on a first visit, the browser's own language when the site offers it, else English (`startingLanguageOf`, `lib/firstVisitLanguage.ts`; LANG-3);
5. nothing is stored about the browser's language; it is read again on each first visit.

How a translation lands (S1-E18-01): add `src/locales/<code>/<file>.json`; no code changes. Every language after English and Romanian is one download with its texts (`src/lib/other-languages/`), asked for only by its readers. A text it doesn't have reads in English, key by key, never in Romanian. Staff pages stay in English and Romanian, so `scripts/contracts/staff-texts.ts` lists the texts no other language needs. `npm run i18n:check` warns about missing texts, and fails on them once the language is in `completeLanguages` (`scripts/check-other-languages.ts`): add it there before staff open the language. Staff can write or correct a text in any language in Staff › Website › Interface text.

Emails and letters are in the person's own language as soon as that language's `email.json` and `statements.json` are named in `server/email-texts.ts` (S1-E18-03); until then, and for each missing text, they are in English. Certificates are written in English and Romanian only: `writtenLanguageFor()` gives every other reader English.

Related: `src/lib/i18n.ts` (translations), `src/lib/romanian-text.ts` (ş and ţ become ș and ț in every text field), `supabase/migrations/20261017160001_s1_e1_04_profile_locale.sql` (the column and the function), `supabase/migrations/20270205100200_markets2a_nordic_languages.sql` (the Nordic rows and the one database list, `interface_language_codes()`), `supabase/migrations/20270205101358_s1_e18_01_ten_languages.sql` (the five after them).
