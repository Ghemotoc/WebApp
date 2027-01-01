/*
 * Starts downloading the files the first page needs, before the app itself has arrived (SPEED-2;
 * Robert, 22 Dec 2026: "The site is very slow").
 *
 * Why: the app only learns which page it is on once its own files have downloaded and run. Until
 * then the browser didn't know it would also need the page's code and its texts, so they
 * came in a second and a third round: on the live home page, about 0.7 seconds of waiting. The
 * address, the language and the kind of device are known at once, so this asks for all of them
 * side by side with the app's own files.
 * How: <link rel="modulepreload"> downloads a file without running it. The app then finds it
 * ready. A wrong guess costs one small download and nothing else, so when in doubt it asks.
 *
 * Where it runs: index.html loads it as /start-files.js with "async", so it never holds up the
 * first paint. `vite build` (startFilesPlugin in server/start-files.ts) puts the list of files in
 * the place of START_FILES_LIST; the dev server, which has no built files, leaves the script out.
 * It is plain JavaScript because it runs before the app, so it can import nothing: the storage
 * keys, the touch question and the language rule repeat src/lib/language-preference.ts,
 * src/lib/browser-language.ts,
 * src/lib/auth-session-key.ts and src/features/trial/lib/touchFirstDevice.ts
 * (src/test/startFiles.test.ts keeps them the same).
 */
(function startDownloadingThisPage() {
  /* global START_FILES_LIST */
  const list = START_FILES_LIST;

  // Reads one value this browser keeps, or null when storage is blocked (private windows).
  function storedValue(key) {
    try {
      return window.localStorage.getItem(key);
    } catch {
      return null;
    }
  }

  // Step 1: the language the app will start in, by the rule in src/lib/language-preference.ts:
  // the address ("/ro/help", "/sv", "/class?open-in=ro"), else the choice kept in this browser, else the browser's own
  // language when the site knows it, else English (S1-E18-27; Norwegian goes by three codes).
  function startingLanguage(path) {
    // English is never in front of an address: it lives at the plain one.
    const named = path.split('/')[1];
    if (named !== 'en' && list.languages.includes(named)) return named;
    const kept = new URLSearchParams(window.location.search).get('open-in');
    if (list.languages.includes(kept)) return kept;
    const chosen = storedValue('interface-language');
    if (list.languages.includes(chosen)) return chosen;
    const first = (navigator.languages || [])
      .map(function primaryPart(tag) {
        const primary = tag.toLowerCase().split('-')[0];
        return primary === 'no' || primary === 'nn' ? 'nb' : primary;
      })
      .find(function isOffered(language) {
        return list.languages.includes(language);
      });
    return first || 'en';
  }

  // Step 2: which of a page's files this visitor needs.
  const isSignedIn = storedValue('auth-session') !== null;
  const isTouchOnly = window.matchMedia('(pointer: coarse) and (not (any-pointer: fine))').matches;
  const isWanted = {
    always: true,
    visitor: !isSignedIn,
    member: isSignedIn,
    touch: isTouchOnly,
  };

  // Step 3: the page's own path, without a language in front ("/ro/help" is "/help"), and the first
  // address pattern that fits it.
  const path = window.location.pathname;
  const pagePath =
    path.replace(new RegExp('^/(' + list.languages.join('|') + ')(?=/|$)'), '') || '/';
  const page = list.pages.find(function fits(candidate) {
    return new RegExp(candidate.address).test(pagePath);
  });

  // Step 4: gather the sets of files, each once. A language other than Romanian needs English too:
  // a text that isn't translated yet reads in English (src/lib/i18n-loading.ts).
  const language = startingLanguage(path);
  const wanted = new Set(list.texts[language]);
  if (language !== 'ro') {
    list.texts.en.forEach(function addEnglish(set) {
      wanted.add(set);
    });
  }
  const groups = page === undefined ? [] : page.groups;
  list.everyPage.concat(groups).forEach(function addGroup(group) {
    if (!isWanted[group.who]) return;
    group.sets.forEach(function addSet(set) {
      wanted.add(set);
    });
  });

  // Step 5: ask for them. The app's own files are asked for by index.html itself.
  wanted.forEach(function startDownloadingSet(set) {
    list.sets[set].split(' ').forEach(function startDownload(name) {
      const link = document.createElement('link');
      link.rel = 'modulepreload';
      link.crossOrigin = '';
      link.href = '/assets/' + name + '.js';
      document.head.appendChild(link);
    });
  });
})();
