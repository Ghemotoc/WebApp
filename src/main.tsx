/**
 * Where the app starts in the browser (story S1-E1-01).
 *
 * Who calls it: index.html loads this file with <script type="module" src="/src/main.tsx">.
 * What it calls next: the translations (src/lib/i18n.ts) with the admins' overrides
 * (src/lib/interface-text-overrides.ts), the shared providers
 * (src/app/AppProviders.tsx) and the router (src/app/router.tsx), which picks the page for the
 * current address. See docs/code-tour.md for the whole journey.
 */
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { createBrowserRouter, RouterProvider } from 'react-router';

import { AppProviders } from '@/app/AppProviders';
import { appRoutes } from '@/app/router';
import { installCallRecorder } from '@/features/errors/lib/callRecorder';
import { installGlobalErrorHandlers } from '@/features/errors/lib/installGlobalErrorHandlers';
import { createI18n, syncDocumentLanguage, type SupportedLanguage } from '@/lib/i18n';
import { loadInterfaceLanguage } from '@/lib/i18n-loading';
import { installInterfaceTextOverrides } from '@/lib/interface-text-overrides';
import { startingLanguageOf } from '@/lib/language-preference';
import { startOpenLanguages } from '@/lib/startData';
import { startingPathOf } from '@/lib/starting-address';
import { startVisitLanguage } from '@/lib/visit-language';
import '@/styles/index.css';

// Step 1: find the empty <div id="root"> in index.html that React draws into.
const rootElement = document.getElementById('root');
if (rootElement === null) {
  // Without it nothing can be shown, so stop with a message a developer can act on.
  throw new Error('index.html must contain <div id="root"></div> for the app to start.');
}

// Step 2: report errors nothing else catches to our own error log, scrubbed of anything personal
// (S1-E1-05). Errors while a page draws go to the router's error page instead.
installGlobalErrorHandlers();
// Then note every call to the back end for the staff's call log (LOGS-1; Robert, 6 Nov 2026):
// kind, name, outcome, error code and duration, never what was sent or came back. It goes in
// before the Supabase client is made, so the client's calls pass through it.
installCallRecorder();

/** The address the visit opened on, with its query, which may name a language (S1-E18-44). */
const openedAddress = `${window.location.pathname}${window.location.search}`;

/**
 * Starts the translations and draws the app in one language.
 *
 * @param startingLanguage - the language the first screen shows
 */
function startApp(startingLanguage: SupportedLanguage): void {
  // Step 3a: the translations, with <html lang> kept in step. A signed-in account's language is
  // applied a moment later by useAccountLanguage in AppLayout, unless the address named a language
  // ("/sv"): that one stays for this visit (S1-E18-25).
  startVisitLanguage(openedAddress, startingLanguage);
  // Then the page's address in that language, before the router reads it: a German visitor opening
  // "/" starts at "/de", so the English words never show first (S1-E18-27).
  const startingPath = startingPathOf(
    window.location.pathname,
    startingLanguage,
    startOpenLanguages(),
  );
  if (startingPath !== null) {
    const { search, hash } = window.location;
    window.history.replaceState(null, '', `${startingPath}${search}${hash}`);
  }
  const i18n = createI18n(startingLanguage);
  syncDocumentLanguage(i18n);
  // Then, in the background, lay the admins' published text over the files (S1-E11-18). The
  // first screen never waits for it, and if the read fails the file text stays.
  installInterfaceTextOverrides(i18n);

  // Step 4: build the router from the route list; it reads the address bar to pick the page.
  const router = createBrowserRouter(appRoutes);

  // Step 5: draw the app. StrictMode runs extra checks in development only.
  createRoot(rootElement as HTMLElement).render(
    <StrictMode>
      <AppProviders i18n={i18n}>
        <RouterProvider router={router} />
      </AppProviders>
    </StrictMode>,
  );
}

/**
 * Loads one language's text, then draws the app in it.
 *
 * @param language - the language to start in
 * @returns once the app is drawn
 * Errors: rejects when the text could not download; nothing is drawn then.
 */
async function loadAndStart(language: SupportedLanguage): Promise<void> {
  await loadInterfaceLanguage(language);
  startApp(language);
}

// Step 3: start in the visitor's language (LANG-3; src/lib/language-preference.ts): the open language
// the address names ("/ro/help"), else the choice saved in this browser, else the browser's own
// language when it is open (S1-E18-27), else English. Only that language's text downloads
// (SPEED-3), and /start-files.js asked for it while this file was still on its way (SPEED-2), so the
// first screen hardly waits and is never half one language. No top-level await here: it held up the
// whole first screen (e2e/reader-performance.spec.ts, 21 Nov 2026).
const firstLanguage = startingLanguageOf(openedAddress, navigator.languages, startOpenLanguages());
loadAndStart(firstLanguage)
  .catch((error: unknown) => {
    // Another language is better than no page at all; the language menu can try again. English is
    // the one most people read; Romanian only stands in for English itself.
    const otherLanguage = firstLanguage === 'en' ? 'ro' : 'en';
    console.error(`The ${firstLanguage} text could not load; trying ${otherLanguage}.`, error);
    return loadAndStart(otherLanguage);
  })
  .catch((error: unknown) => {
    // Neither came, so the connection is most likely gone. The page's own words, which the server
    // wrote into it, stay on screen; the page starts again once the connection is back.
    console.error('No interface text could load, so the app waits for a connection.', error);
    window.addEventListener('online', () => window.location.reload(), { once: true });
  });
