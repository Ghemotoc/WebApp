/**
 * Build, dev server and unit test settings (story S1-E1-01).
 *
 * Who reads it: `npm run dev` and `npm run build` (Vite), `npm test` (Vitest) and Cloudflare Pages,
 * which runs `npm run build` and publishes the `dist` folder (decided 17 Oct 2026, 12:57).
 * What it does next: compiles src/main.tsx and everything it imports into dist/, fills the page
 * title in index.html from src/config/brand.ts, adds a preload link for the Supabase library, writes dist/_headers (server/security-headers.ts,
 * QA-1c), writes dist/start-files.js (the first page's own files; server/start-files.ts, SPEED-2)
 * and shrinks dist/theme-init.js (CONTRAST-1), and serves our Cloudflare Pages Functions
 * (functions/) during development and preview (server/pages-functions-plugin.ts, S1-E2-01). Drops the
 * Noto story fonts' Latin copies from the stylesheet (server/script-font-faces.ts, FONTS-SCRIPTS).
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, URL } from 'node:url';

import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import { loadEnv, minifySync, type Plugin } from 'vite';
import { defineConfig } from 'vitest/config';

import { associationFiles } from './server/app-return/association-files.ts';
import { pagesFunctionsPlugin } from './server/pages-functions-plugin.ts';
import { entryPreloadsPlugin } from './server/entry-preloads.ts';
import { dropRedundantStoryFaces } from './server/script-font-faces.ts';
import {
  cloudflareHeadersFile,
  isAdNetworkInUse,
  securityHeaders,
} from './server/security-headers.ts';
import { startFilesPlugin } from './server/start-files.ts';
import { waitingTextsPlugin } from './server/waiting-texts.ts';
import {
  NAMED_CHARACTERS,
  namedCharactersWithList,
  workerNamedCharactersPlugin,
} from './server/worker-named-characters.ts';
import { readBrand } from './src/config/brand.ts';

/**
 * The version an error report names (S1-E1-05): the first seven characters of the commit
 * Cloudflare Pages is building (it sets CF_PAGES_COMMIT_SHA), or "local" anywhere else.
 *
 * @returns for example "a1b2c3d"
 */
function appVersion(): string {
  const commit = process.env.CF_PAGES_COMMIT_SHA ?? '';
  return commit === '' ? 'local' : commit.slice(0, 7);
}

/**
 * A small Vite plugin that swaps %BRAND_PRODUCT_NAME% in index.html for the product name,
 * so the name lives only in the brand config (CLAUDE.md: names are settings, not code).
 *
 * @param productName - the name from readBrand()
 * @returns the plugin for Vite's plugin list
 */
function brandTitlePlugin(productName: string): Plugin {
  return {
    name: 'brand-title',
    transformIndexHtml: (html) => html.replaceAll('%BRAND_PRODUCT_NAME%', productName),
  };
}

/**
 * A small Vite plugin that starts downloading the Supabase library with the first scripts (the
 * reader speed fix, 24 Nov 2026). src/lib/supabase.ts imports the library on demand so it never
 * holds up the first paint, but nearly every page (the chapter reader first) asks the database for
 * something straight away, so the import happened about 700 ms into a throttled phone load, and
 * every request waited for the 209 KB file after that. A `modulepreload` link downloads the file
 * alongside the first scripts without running it; it still runs only when the import asks for it.
 * Who uses it: `npm run build` (not the dev server, which has no bundle to point at).
 *
 * @returns the plugin for Vite's plugin list
 */
function preloadSupabasePlugin(): Plugin {
  return {
    name: 'preload-supabase',
    apply: 'build',
    transformIndexHtml: {
      order: 'post',
      handler: (html, context) => {
        // Step 1: find the file the build put the Supabase library in.
        const files = Object.values(context.bundle ?? {});
        const supabaseFile = files.find(
          (file) =>
            file.type === 'chunk' &&
            Object.keys(file.modules).some((moduleId) =>
              moduleId.includes('/node_modules/@supabase/supabase-js/'),
            ),
        );
        // Step 2: no such file (the library was inlined or dropped): leave the page as it is.
        if (supabaseFile === undefined) return html;
        // Step 3: a preload link in the head, so it downloads in parallel with the app's own files.
        return [
          {
            tag: 'link',
            attrs: { rel: 'modulepreload', crossorigin: true, href: `/${supabaseFile.fileName}` },
            injectTo: 'head',
          },
        ];
      },
    },
  };
}

/**
 * A small Vite plugin that opens the connection to the database while the first files download
 * (SPEED-2): finding the address and agreeing on encryption takes about 0.1 to 0.3 seconds, and the
 * first read used to wait for it.
 *
 * @param supabaseUrl - VITE_SUPABASE_URL for this build
 * @returns the plugin for Vite's plugin list
 */
function preconnectDatabasePlugin(supabaseUrl: string): Plugin {
  return {
    name: 'preconnect-database',
    apply: 'build',
    // A build without the database's address (a preview without its settings) gets no link.
    transformIndexHtml: () =>
      supabaseUrl === ''
        ? []
        : [
            {
              tag: 'link',
              attrs: { rel: 'preconnect', crossorigin: true, href: new URL(supabaseUrl).origin },
              injectTo: 'head-prepend',
            },
          ],
  };
}

/**
 * A small Vite plugin that writes the files in which the website names its own apps (S1-E16-12).
 * It writes nothing while src/config/appSigning.ts is empty.
 *
 * @returns the plugin for Vite's plugin list
 */
function appAssociationPlugin(): Plugin {
  return {
    name: 'app-association',
    generateBundle() {
      for (const [path, source] of associationFiles()) {
        this.emitFile({ type: 'asset', fileName: path.slice(1), source });
      }
    },
  };
}

/**
 * A small Vite plugin for the security headers (QA-1c, finding X1): it writes dist/_headers, which
 * Cloudflare Pages sends with every page, and sends the same headers from `vite preview`, so the
 * end-to-end tests (which run against the preview) catch anything the policy would block.
 *
 * @param supabaseUrl - VITE_SUPABASE_URL for this build
 * @returns the plugin for Vite's plugin list
 */
function securityHeadersPlugin(supabaseUrl: string): Plugin {
  // Only the preview server can be told to let the ad network in, for the advert tests; the file
  // Cloudflare reads always follows isAdNetworkInUse (SETTINGS-1, S1-E1-09).
  const previewAllowsAdNetwork =
    process.env.PREVIEW_ALLOWS_AD_NETWORK === 'true' || isAdNetworkInUse;
  const headers = securityHeaders(supabaseUrl, previewAllowsAdNetwork);
  return {
    name: 'security-headers',
    // Step 1: at build time, add _headers next to index.html in dist/.
    generateBundle() {
      this.emitFile({
        type: 'asset',
        fileName: '_headers',
        source: cloudflareHeadersFile(supabaseUrl),
      });
    },
    // Step 2: the preview server sends them on every answer. The dev server doesn't: its hot
    // reload needs inline scripts that the policy refuses.
    configurePreviewServer(server) {
      server.middlewares.use((_request, response, next) => {
        for (const [name, value] of Object.entries(headers)) response.setHeader(name, value);
        next();
      });
    },
  };
}

/** The scripts in public/ that run before the app on every page, so their size counts. */
const scriptsBeforeTheApp = ['theme-init.js', 'release-guard.js'];

/**
 * A small Vite plugin that shrinks the scripts that run before the app, after a build (bundle
 * CONTRAST-1 for theme-init.js; story S1-E1-15 for release-guard.js).
 *
 * Why: Vite copies files in public/ as they are. Their comments are for developers (CLAUDE.md,
 * Readable code) and were most of what every visitor downloaded: theme-init.js is about 3.9 KB
 * written, under 1 KB shrunk. The reader's cold-load script budget
 * (e2e/reader-performance.spec.ts) counts these files too.
 * The source files stay fully commented; the dev server serves them as written.
 *
 * @returns the plugin for Vite's plugin list
 * Errors: fails the build, naming the problem, when a file can't be read or doesn't parse; a
 *   broken first-paint script must never be published quietly.
 */
function shrinkFirstScriptsPlugin(): Plugin {
  let outputFolder = 'dist';
  return {
    name: 'shrink-first-scripts',
    apply: 'build',
    // Step 1: note where this build writes (dist, unless a command says otherwise).
    configResolved(config) {
      outputFolder = join(config.root, config.build.outDir);
    },
    // Step 2: once every file is written, replace each copied file with its shrunk version.
    closeBundle() {
      for (const fileName of scriptsBeforeTheApp) {
        const filePath = join(outputFolder, fileName);
        const shrunk = minifySync(fileName, readFileSync(filePath, 'utf8'));
        if (shrunk.errors.length > 0) {
          throw new Error(`public/${fileName} could not be shrunk: ${shrunk.errors[0]?.message}`);
        }
        writeFileSync(filePath, shrunk.code);
      }
    },
  };
}

/**
 * Lets the grey start-up page draw at once (SPEED-2; Robert, 22 Dec 2026: "The site is very slow").
 * index.html's placeholder carries its own style so that it can show on the very first paint, but
 * a style sheet in the <head> holds back every paint until it has downloaded. So the built page
 * asks for the style sheet in the <head> (a preload, so it arrives just as early) and applies it
 * at the end of <body>, after the placeholder. The app still never draws unstyled: the browser
 * runs no module script while a style sheet before it is loading.
 *
 * @returns the plugin; build only
 */
function styleSheetAfterPlaceholderPlugin(): Plugin {
  return {
    name: 'style-sheet-after-placeholder',
    apply: 'build',
    transformIndexHtml: {
      order: 'post',
      handler: (html) => {
        // Step 1: the app's one style sheet, as Vite writes it into the head.
        const [link, address] =
          /<link rel="stylesheet" crossorigin href="([^"]+)">/.exec(html) ?? [];
        if (link === undefined || address === undefined) {
          throw new Error('The built index.html has no style sheet link to move.');
        }
        // Step 2: a preload in its place, and the style sheet itself after the placeholder.
        const preload = `<link rel="preload" as="style" crossorigin href="${address}">`;
        return html.replace(link, preload).replace('</body>', `  ${link}\n  </body>`);
      },
    },
  };
}

export default defineConfig(({ command, mode }) => {
  // Read the VITE_ variables for this mode (from .env files and the shell), as the app will see them.
  const environment = loadEnv(mode, process.cwd(), 'VITE_');
  const brand = readBrand(environment);

  return {
    // pagesFunctionsPlugin serves functions/ (Cloudflare Pages Functions) locally (S1-E2-01).
    // securityHeadersPlugin writes dist/_headers and sends them from the preview server (QA-1c).
    // shrinkFirstScriptsPlugin strips the comments from the scripts before the app (CONTRAST-1).
    plugins: [
      // A text still waiting for its translation reads in English (S1-E19-04).
      waitingTextsPlugin(fileURLToPath(new URL('./src/locales', import.meta.url))),
      react(),
      tailwindcss(),
      brandTitlePlugin(brand.productName),
      // Starts the Supabase library's download with the first scripts (the reader speed fix).
      preloadSupabasePlugin(),
      // The grey start-up page draws before the style sheet has arrived (SPEED-2).
      styleSheetAfterPlaceholderPlugin(),
      preconnectDatabasePlugin(environment.VITE_SUPABASE_URL ?? ''),
      // Before the functions plugin, so its answers (the /s/ link previews) get the headers too.
      appAssociationPlugin(),
      securityHeadersPlugin(environment.VITE_SUPABASE_URL ?? ''),
      pagesFunctionsPlugin(),
      // Tells the browser at once which files the first page needs (SPEED-2).
      startFilesPlugin(),
      // Leaves the files every page already has out of each page's own list (SPEED-3).
      entryPreloadsPlugin(),
      shrinkFirstScriptsPlugin(),
    ],
    // The Noto story fonts keep only their own script's faces; Literata draws the Latin letters
    // (server/script-font-faces.ts, FONTS-SCRIPTS).
    css: { postcss: { plugins: [dropRedundantStoryFaces()] } },
    // The build's version, read by src/config/appVersion.ts for error reports (S1-E1-05).
    define: { 'import.meta.env.VITE_APP_VERSION': JSON.stringify(appVersion()) },
    resolve: {
      // "@/..." means "src/...", so imports don't need long ../../ chains.
      alias: {
        '@': fileURLToPath(new URL('./src', import.meta.url)),
        // While developing, pages and workers share their packages, so both get the form that also
        // works in a worker (server/worker-named-characters.ts).
        ...(command === 'serve' ? { [NAMED_CHARACTERS]: namedCharactersWithList } : {}),
      },
    },
    build: {
      // Cloudflare Pages publishes this folder; keep it in step with the Pages project settings.
      outDir: 'dist',
    },
    // The worker that makes a classic's file loads its parts only when needed, which takes modules
    // (src/lib/book-file/bookFileWorker.ts, S1-E5-31).
    worker: { format: 'es', plugins: () => [workerNamedCharactersPlugin()] },
    test: {
      projects: [
        {
          // App code (src/) runs in a simulated browser (jsdom), like it does for real readers.
          extends: true,
          test: {
            name: 'app',
            environment: 'jsdom',
            setupFiles: ['./src/test/setup.ts'],
            include: ['src/**/*.test.{ts,tsx}'],
          },
        },
        {
          // Repository checks (scripts/), server code and Edge Function logic run in plain Node.
          extends: true,
          test: {
            name: 'scripts',
            environment: 'node',
            include: [
              'scripts/**/*.test.ts',
              'server/**/*.test.ts',
              'supabase/functions/**/*.test.ts',
            ],
          },
        },
      ],
    },
  };
});
