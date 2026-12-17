# Language

The language menus and saving the interface language. Built by S1-E1-04; the Nordic languages came with MARKETS-2a, the first-visit language from the browser with LANG-3 (it was by country before), and the reading languages with MARKETS-2c.

- `components/LanguageSelect.tsx`: the drop-down. AppLayout puts it in the footer (label shown); the top bar has none (Robert, 9 Nov 2026, bundle FIX-3).
- `components/LanguageSettingsSection.tsx`: the Language panel in Settings (/settings#language), one row of radio buttons that saves to the account like the footer's drop-down (bundle FIX-3).
- `hooks/useInterfaceLanguage.ts`: the language on screen and changing it: switch the screen, remember it in this browser, then save it to the account when someone is signed in.
- `hooks/useAccountLanguage.ts`: when someone is signed in, shows their account's language as the app opens and after each sign-in, so the choice follows them to every device.
- `hooks/useOpenInterfaceLanguages.ts`: which of the five interface languages (`src/schemas/interfaceLanguages.ts`: en, ro, sv, da, nb) staff have opened; a closed one shows in no menu. Romanian and English are always open.
- `hooks/useLanguageOptions.ts`: the menus' choices, one per open language, each named in its own language (the footer, Settings and onboarding all use it).
- `hooks/useFirstVisitLanguage.ts` and `lib/firstVisitLanguage.ts`: on a first visit, the browser's own language (LANG-3; Robert, 17 Dec 2026), never one from the visitor's location. `src/main.tsx` already starts in English or Romanian by the same rule (`startingLanguageOf` in `src/lib/language-preference.ts`); the hook adds Swedish, Danish or Norwegian Bokmål once staff open it. An address that names its language (`/ro/help`) keeps it; nothing matching gives English. It never saves its answer.
- `components/ReadingLanguagesSection.tsx`, `hooks/useReadingLanguages.ts` and `api/readingLanguages.ts`: Settings › Language › Reading languages (MARKETS-2c; IDEA-20261109-2). A member ticks the story languages they read (`profiles.reading_languages`, saved through `set_my_reading_languages()`); with none ticked they read the interface language plus English, and a signed-out visitor reads only the language menu's language, with nothing stored. `useReadingLanguageFilter()` gives the story lists those languages (`src/features/discovery/api/storyLists.ts`, `languageFilterFor()`).
- `api/profileLocale.ts`: reads `profiles.locale` (own row only, `profiles_select_own`) and saves through `set_my_locale()`.

Which language is shown, in order (LANG-3, Robert, 17 Dec 2026; replaces the Romanian-first rule of 17 Oct 2026 and the country step of MARKETS-2a):
1. a signed-in person's account language;
2. otherwise the language last chosen in this browser (`src/lib/language-preference.ts`);
3. otherwise, on a first visit, the language the address names, else the browser's own language when the site offers it, else English (`startingLanguageOf`, `lib/firstVisitLanguage.ts`; LANG-3);
4. nothing is stored about the browser's language; it is read again on each first visit.

A Nordic language with no translation file yet reads in English, key by key (`src/lib/i18n.ts`); emails, legal texts and support replies use `writtenLanguageFor()`, which gives Swedish, Danish and Norwegian readers English. Translations land as files in `src/locales/sv/`, `da/` or `nb/`; `npm run i18n:check` warns about what is still missing.

Related: `src/lib/i18n.ts` (translations), `src/lib/romanian-text.ts` (ş and ţ become ș and ț in every text field), `supabase/migrations/20261017160001_s1_e1_04_profile_locale.sql` (the column and the function), `supabase/migrations/20270205100200_markets2a_nordic_languages.sql` (the Nordic rows and the one database list, `interface_language_codes()`).
