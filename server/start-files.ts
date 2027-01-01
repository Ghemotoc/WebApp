/**
 * startFilesPlugin: tells the browser at once which files the first page needs (SPEED-2; Robert,
 * 22 Dec 2026: "The site is very slow").
 *
 * What it does, at the end of `vite build`:
 * 1. For every page in startPages, finds the built files its code ended up in, and everything those
 *    files import, leaving out what index.html already asks for.
 * 2. Finds the text of each language that every page needs (src/lib/i18n-loading.ts loads the
 *    visitor's own before the first screen).
 * 3. Writes that list into server/start-files.browser.js and publishes it as /start-files.js, which
 *    index.html loads with "async", so it never holds up the first paint. That script picks this
 *    visit's files.
 * Who calls it: vite.config.ts.
 * What to do when a page moves: change its line in startPages. The build stops with the file's
 * name when a listed file no longer exists, so the list can't quietly go stale.
 */
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { minifySync, type Plugin } from 'vite';

import { interfaceLanguages, type InterfaceLanguage } from '../src/schemas/interfaceLanguages.ts';

/** Who needs a file: everyone, only visitors, only members, or only touch-only devices. */
export type StartFileReader = 'always' | 'visitor' | 'member' | 'touch';

/** One page's code: the source file the router (or the page itself) loads on demand. */
interface StartModule {
  who: StartFileReader;
  /** The source file, from the repository's root. */
  source: string;
}

/** One kind of page: its addresses and the code it loads. */
interface StartPage {
  /** A pattern for the path without its language ("/ro/help" is matched as "/help"). */
  address: string;
  modules: StartModule[];
}

/** The part of a built file this plugin reads (Rollup's OutputChunk). */
export interface BuiltFile {
  type: string;
  fileName: string;
  isEntry?: boolean;
  /** The source file whose import() made this file, or null. */
  facadeModuleId?: string | null;
  /** The built files it imports at once. */
  imports?: string[];
}

/**
 * What the browser script reads. Every visit downloads it, so it is kept short: files that always
 * go together share one set, and pages and texts name their sets by number.
 */
export interface StartFilesList {
  /** File names without "assets/" and ".js", with a space between them. */
  sets: string[];
  languages: readonly string[];
  /** The text of each language that has files. */
  texts: Record<string, number[]>;
  everyPage: StartGroup[];
  pages: { address: string; groups: StartGroup[] }[];
}

/** Files for one kind of visitor, as numbers into the list's sets. */
interface StartGroup {
  who: StartFileReader;
  sets: number[];
}

/**
 * A module everyone needs.
 *
 * @param source - the source file
 * @returns the module
 */
function forEveryone(source: string): StartModule {
  return { who: 'always', source };
}

/** The frame of the pages that carry a language in their address (src/app/router.tsx). */
const websiteFrame = forEveryone('src/features/website/components/LocalisedWebsiteLayout.tsx');

/** What every page needs on some devices: the phone side of DesktopOnlyGate. */
export const everyPageModules: StartModule[] = [
  { who: 'touch', source: 'src/features/trial/components/TouchDeviceGate.tsx' },
];

/**
 * The pages people arrive on from a search result, a shared link or a bookmark, in the order they
 * are tried (the first that fits wins). Any other page still works; it asks for its files later.
 */
export const startPages: StartPage[] = [
  {
    address: '^/$',
    modules: [
      websiteFrame,
      forEveryone('src/features/website/components/WebsiteHomePage.tsx'),
      { who: 'member', source: 'src/features/hub/components/MemberHomePage.tsx' },
    ],
  },
  {
    // Before the other landing pages, because the first address that fits wins: About us also
    // draws its hero and its blocks from files of their own.
    address: '^/c/about/?$',
    modules: [
      websiteFrame,
      forEveryone('src/features/landing-pages/components/LandingPageScreen.tsx'),
      forEveryone('src/features/landing-pages/components/about/CoverWallHero.tsx'),
      forEveryone('src/features/landing-pages/components/about/AboutBlockView.tsx'),
    ],
  },
  {
    address: '^/c/[^/]+/?$',
    modules: [
      websiteFrame,
      forEveryone('src/features/landing-pages/components/LandingPageScreen.tsx'),
    ],
  },
  {
    address: '^/help/?$',
    modules: [websiteFrame, forEveryone('src/features/website/components/HelpCentrePage.tsx')],
  },
  {
    address: '^/help/[^/]+/?$',
    modules: [websiteFrame, forEveryone('src/features/website/components/HelpPageView.tsx')],
  },
  {
    address: '^/guides(/|$)',
    modules: [websiteFrame, forEveryone('src/features/guides/components/GuidesRoutes.tsx')],
  },
  {
    address: '^/discover/?$',
    modules: [forEveryone('src/features/discovery/components/DiscoverPage.tsx')],
  },
  {
    address: '^/discover/',
    modules: [forEveryone('src/features/discovery/components/StoryListPage.tsx')],
  },
  {
    address: '^/classics/?$',
    modules: [forEveryone('src/features/discovery/components/ClassicsPage.tsx')],
  },
  {
    address: '^/authors/[^/]+/?$',
    modules: [forEveryone('src/features/authors/components/AuthorPage.tsx')],
  },
  {
    address: '^/character-(last-)?names(/|$)',
    modules: [forEveryone('src/features/names/components/NamesRoute.tsx')],
  },
  {
    address: '^/forums/?$',
    modules: [forEveryone('src/features/forums/components/ForumsPage.tsx')],
  },
  {
    address: '^/prompts/earlier/?$',
    modules: [
      forEveryone('src/features/prompts/components/PromptsRoute.tsx'),
      forEveryone('src/features/hub/components/PromptsPage.tsx'),
    ],
  },
  {
    address: '^/prompts(/|$)',
    modules: [forEveryone('src/features/prompts/components/PromptsRoute.tsx')],
  },
  {
    address: '^/s/[^/]+/?$',
    modules: [forEveryone('src/features/reading/components/StoryPage.tsx')],
  },
  {
    address: '^/s/[^/]+/[^/]+(/[^/]+)?/?$',
    modules: [forEveryone('src/features/reading/components/ChapterReaderPage.tsx')],
  },
  {
    address: '^/u/[^/]+/?$',
    modules: [forEveryone('src/features/people/components/WriterProfilePage.tsx')],
  },
  {
    address: '^/search/?$',
    modules: [forEveryone('src/features/search/components/SearchPage.tsx')],
  },
  {
    address: '^/legal/[^/]+/?$',
    modules: [forEveryone('src/features/legal/components/LegalCentrePage.tsx')],
  },
  {
    address: '^/(sign-up|join/[^/]+)/?$',
    modules: [forEveryone('src/features/auth/components/SignUpPage.tsx')],
  },
  {
    address: '^/sign-in/?$',
    modules: [forEveryone('src/features/auth/components/SignInPage.tsx')],
  },
  {
    address: '^/library/?$',
    modules: [{ who: 'member', source: 'src/features/library/components/LibraryPage.tsx' }],
  },
  {
    address: '^/inbox/?$',
    modules: [{ who: 'member', source: 'src/features/inbox/components/InboxPage.tsx' }],
  },
];

/** The text src/lib/i18n-loading.ts loads before the first screen, one source file a language. */
export const firstTextSources: Record<InterfaceLanguage, string> = {
  en: 'src/lib/first-text/englishFirstText.ts',
  ro: 'src/lib/first-text/romanianFirstText.ts',
  sv: 'src/lib/other-languages/swedishText.ts',
  nb: 'src/lib/other-languages/norwegianText.ts',
  da: 'src/lib/other-languages/danishText.ts',
  de: 'src/lib/other-languages/germanText.ts',
  fr: 'src/lib/other-languages/frenchText.ts',
  es: 'src/lib/other-languages/spanishText.ts',
  it: 'src/lib/other-languages/italianText.ts',
  pt: 'src/lib/other-languages/portugueseText.ts',
};

/**
 * Every built file a file needs before it can run: itself and all it imports, however deep.
 *
 * @param start - the built file's name
 * @param builtFiles - every built file, by name
 * @returns the names, the file itself included
 */
function withItsImports(start: string, builtFiles: Map<string, BuiltFile>): Set<string> {
  const found = new Set<string>();
  const waiting = [start];
  while (waiting.length > 0) {
    const name = waiting.pop() ?? '';
    if (found.has(name)) continue;
    found.add(name);
    waiting.push(...(builtFiles.get(name)?.imports ?? []));
  }
  return found;
}

/** The folder and the ending every built script has; the browser script adds them back. */
const scriptAddress = /^assets\/(.+)\.js$/;

/**
 * Sorts files into sets that always go together, so each name is written only once.
 *
 * @param uses - for each use (a page's module, a language's text), the files it needs
 * @returns the sets, and for each use the numbers of its sets
 * Errors: throws for a file outside assets/, which the browser script could not find.
 */
function inSets(uses: string[][]): { sets: string[]; setsOfUse: number[][] } {
  // Step 1: for each file, which uses need it. Files with the same answer belong together.
  const together = new Map<string, string[]>();
  for (const file of new Set(uses.flat())) {
    const name = scriptAddress.exec(file)?.[1];
    if (name === undefined) throw new Error(`${file} is not a script in assets/.`);
    const neededBy = uses.flatMap((files, use) => (files.includes(file) ? [use] : [])).join(' ');
    together.set(neededBy, [...(together.get(neededBy) ?? []), name]);
  }
  // Step 2: each use names its sets by their place in the list.
  const neededByOfSets = [...together.keys()].map((neededBy) => neededBy.split(' ').map(Number));
  return {
    sets: [...together.values()].map((names) => names.join(' ')),
    setsOfUse: uses.map((_files, use) =>
      neededByOfSets.flatMap((neededBy, set) => (neededBy.includes(use) ? [set] : [])),
    ),
  };
}

/**
 * Works out which built files each page starts with.
 *
 * @param bundle - the build's output files
 * @param indexHtml - the built index.html, whose own scripts and preloads are left out
 * @returns the list the browser script reads
 * Errors: throws, naming the source file, when a listed page or text has no built file.
 */
export function startFilesListOf(bundle: BuiltFile[], indexHtml: string): StartFilesList {
  const scripts = bundle.filter((file) => file.type === 'chunk');
  const builtFiles = new Map(scripts.map((file) => [file.fileName, file]));
  // Step 1: what every page has anyway: the entry with its imports, and index.html's preloads.
  const alreadyAsked = new Set<string>();
  for (const file of scripts) {
    const isPreloaded = indexHtml.includes(`"/${file.fileName}"`);
    if (!isPreloaded && file.isEntry !== true) continue;
    for (const name of withItsImports(file.fileName, builtFiles)) alreadyAsked.add(name);
  }
  // Step 2: the files of one source file, those every page has anyway left out.
  const filesOfSource = (source: string): string[] => {
    const built = scripts.find((file) => file.facadeModuleId?.endsWith(`/${source}`));
    if (built === undefined) {
      throw new Error(`${source} has no built file: update the lists in server/start-files.ts.`);
    }
    return [...withItsImports(built.fileName, builtFiles)].filter(
      (name) => !alreadyAsked.has(name),
    );
  };
  // Step 3: every page's modules and each language's text, a built file of its own, in sets.
  const sources = [
    ...everyPageModules.map(({ source }) => source),
    ...startPages.flatMap(({ modules }) => modules.map(({ source }) => source)),
    ...Object.values(firstTextSources),
  ];
  const { sets, setsOfUse } = inSets(sources.map(filesOfSource));
  const setsOf = (source: string): number[] => setsOfUse[sources.indexOf(source)] ?? [];
  const groupFor = ({ who, source }: StartModule): StartGroup => ({ who, sets: setsOf(source) });
  return {
    everyPage: everyPageModules.map(groupFor),
    pages: startPages.map(({ address, modules }) => ({ address, groups: modules.map(groupFor) })),
    texts: Object.fromEntries(
      interfaceLanguages.map((language) => [language, setsOf(firstTextSources[language])]),
    ),
    languages: interfaceLanguages,
    sets,
  };
}

/**
 * The browser script with its list filled in.
 *
 * @param list - the list from startFilesListOf()
 * @returns the script's text
 */
export function startFilesScript(list: StartFilesList): string {
  const source = readFileSync(
    fileURLToPath(new URL('./start-files.browser.js', import.meta.url)),
    'utf8',
  );
  // A function as the replacement, so no "$" in a file name is read as a pattern.
  return source.replace('list = START_FILES_LIST', () => `list = ${JSON.stringify(list)}`);
}

/** The published script's address. */
const scriptFileName = 'start-files.js';

/**
 * The script's address with a mark that changes whenever a built file's name does (S1-E1-15).
 *
 * Why: browsers keep /start-files.js for four hours (Cloudflare's setting for scripts). After a
 * release, somebody who came back asked for the older release's files, which are gone, and lost the
 * early start. A new mark makes the browser fetch the new list.
 *
 * @param fileNames - the names of the built files, in any order
 * @returns the address, for example "/start-files.js?v=1f0c9a2b"
 */
export function startFilesAddress(fileNames: string[]): string {
  const mark = createHash('sha256')
    .update([...fileNames].sort().join('\n'))
    .digest('hex');
  return `/${scriptFileName}?v=${mark.slice(0, 8)}`;
}

/**
 * The Vite plugin (see the file header).
 *
 * @returns the plugin for Vite's plugin list; it does nothing on the dev server
 * Errors: fails the build when a listed page is gone or the script can't be shrunk.
 */
export function startFilesPlugin(): Plugin {
  let outputFolder = 'dist';
  return {
    name: 'start-files',
    apply: 'build',
    // Step 1: note where this build writes (dist, unless a command says otherwise).
    configResolved(config) {
      outputFolder = join(config.root, config.build.outDir);
    },
    // Step 2: index.html asks for the script first of all, without waiting for it.
    // "post": by then every file has its name, which the address's mark is made from.
    transformIndexHtml: {
      order: 'post',
      handler: (_html, { bundle }) => [
        {
          tag: 'script',
          attrs: { async: true, src: startFilesAddress(Object.keys(bundle ?? {})) },
          injectTo: 'head-prepend',
        },
      ],
    },
    // Step 3: once every file has its final name, write the script with its list.
    writeBundle(_options, bundle) {
      const files = Object.values(bundle);
      const html = files.find((file) => file.fileName === 'index.html');
      const indexHtml = html?.type === 'asset' ? String(html.source) : '';
      const script = startFilesScript(startFilesListOf(files, indexHtml));
      const shrunk = minifySync(scriptFileName, script);
      if (shrunk.errors.length > 0) {
        throw new Error(`${scriptFileName} could not be shrunk: ${shrunk.errors[0]?.message}`);
      }
      writeFileSync(join(outputFolder, scriptFileName), shrunk.code);
    },
  };
}
