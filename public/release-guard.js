/*
 * Loads a page again when one of its own files is missing (story S1-E1-15).
 *
 * Why it exists: a release reaches Cloudflare's servers one after the other. For up to about
 * 30 seconds one server can already send the new page while another doesn't have the page's new
 * files yet (measured on 23 Dec 2026). A visitor in that moment got the grey start-up placeholder and
 * nothing more, because the app itself never started.
 * Who loads it: index.html, as a plain script before the app's own files, so it is listening when
 * one of them fails.
 * What it does not cover: a file that is missing once the app has drawn, for example after a click.
 * src/features/errors/lib/staleBuild.ts does that part.
 * What it calls next: window.location.reload(), at most four times in five minutes, each time
 * after a longer wait, so a page that is really broken never loads again for ever. It never does it
 * once somebody has typed on the page.
 */
(function loadAgainWhenAFileIsMissing() {
  // How long each new try waits, in milliseconds: together a little longer than a release takes.
  const waits = [1000, 5000, 10000, 20000];
  // Tries older than this no longer count.
  const forgetAfter = 5 * 60 * 1000;
  // Where this tab remembers when it loaded the page again.
  const triesKey = 'releaseGuardTries';
  let isWaiting = false;
  // Whether somebody has typed since the page opened; loading again would delete their words.
  let hasTyped = false;

  // The times of the recent tries, or null when this tab can't remember anything.
  function recentTries() {
    try {
      const stored = JSON.parse(window.sessionStorage.getItem(triesKey) || '[]');
      return stored.filter((time) => Date.now() - time < forgetAfter);
    } catch {
      return null;
    }
  }

  // Says whether the browser needed this element's file to start the app: the app's first script or
  // its style sheet. A file that was only asked for early (modulepreload) is asked for again.
  function isNeededToStart(element) {
    const isAppScript = element.tagName === 'SCRIPT' && element.type === 'module';
    const isStyleSheet = element.tagName === 'LINK' && element.rel === 'stylesheet';
    return isAppScript || isStyleSheet;
  }

  function loadAgainLater() {
    // Step 1: offline, a file fails because there is no connection; loading again would only show
    // the browser's own "no internet" page.
    if (isWaiting || !navigator.onLine) return;
    // Step 2: without a memory a loop can't be ruled out, and after the last try we stop.
    const tries = recentTries();
    if (tries === null || tries.length >= waits.length) return;
    // Step 3: wait. When only the style sheet is missing the app starts meanwhile, so look again
    // afterwards: a page somebody types in stays, and so does one that has lost its connection.
    // Then note the try and load the page again.
    isWaiting = true;
    window.setTimeout(() => {
      isWaiting = false;
      if (hasTyped || !navigator.onLine) return;
      try {
        window.sessionStorage.setItem(triesKey, JSON.stringify([...tries, Date.now()]));
      } catch {
        return;
      }
      window.location.reload();
    }, waits[tries.length]);
  }

  // The placeholder leaves when the app draws; from then on staleBuild.ts takes over.
  function isStillStarting() {
    return document.getElementById('boot-skeleton') !== null;
  }

  // The first letter in any field or editor, noticed on the way down so no page can hide it.
  window.addEventListener(
    'input',
    () => {
      hasTyped = true;
    },
    { capture: true, once: true },
  );

  // A file that can't load tells only its own element, so the window listens on the way down
  // ("capture"). A script also fails here when a file that it imports is missing.
  window.addEventListener(
    'error',
    (event) => {
      const isFile = event.target instanceof Element;
      if (isFile && isNeededToStart(event.target) && isStillStarting()) loadAgainLater();
    },
    true,
  );

  // The app runs but a file it asks for next, such as its texts, is missing. staleBuild.ts loads
  // the page again at once, the first time; this is for when the file is still missing after that.
  window.addEventListener('vite:preloadError', () => {
    if (isStillStarting()) loadAgainLater();
  });
})();
