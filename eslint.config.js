/**
 * Lint rules for the whole repository (story S1-E1-01).
 *
 * Who runs it: `npm run lint`, and CI on every pull request.
 * Why these rules: CLAUDE.md "Readable code" (decided 17 Oct 2026, 12:26). The size limits below are
 * a proposal from CLAUDE.md: complexity 10, max-depth 3, max-lines-per-function 60, max-params 4;
 * files in src/ over 300 lines get a warning (QA-5).
 * Accessibility rules (jsx-a11y) back up WCAG 2.2 AA (CLAUDE.md rule 9).
 * Prettier handles formatting, so eslint-config-prettier switches off rules that would clash with it.
 */
import js from '@eslint/js';
import prettier from 'eslint-config-prettier';
import jsxA11y from 'eslint-plugin-jsx-a11y';
import reactHooks from 'eslint-plugin-react-hooks';
import reactRefresh from 'eslint-plugin-react-refresh';
import globals from 'globals';
import tseslint from 'typescript-eslint';

export default tseslint.config(
  // Generated or third-party files are never linted.
  {
    ignores: [
      'dist',
      'coverage',
      'playwright-report',
      'test-results',
      'node_modules',
      // Design boards are a reference, never app code (design/boards/newlook/README.md).
      'design/boards',
      'src/lib/database.types.ts',
    ],
  },
  {
    files: ['**/*.{ts,tsx,js}'],
    extends: [js.configs.recommended, ...tseslint.configs.strict, prettier],
    languageOptions: {
      ecmaVersion: 2023,
      globals: { ...globals.browser, ...globals.node },
    },
    rules: {
      // Readable code limits (CLAUDE.md, proposal).
      complexity: ['error', 10],
      'max-depth': ['error', 3],
      'max-lines-per-function': ['error', { max: 60, skipBlankLines: true, skipComments: true }],
      'max-params': ['error', 4],
      // No nested ternaries (CLAUDE.md: clear over clever).
      'no-nested-ternary': 'error',
      // No `any` (Definition of Done: TypeScript strict with no `any` added).
      '@typescript-eslint/no-explicit-any': 'error',
    },
  },
  {
    files: ['src/**/*.tsx'],
    extends: [jsxA11y.flatConfigs.strict],
    plugins: { 'react-hooks': reactHooks, 'react-refresh': reactRefresh },
    rules: {
      ...reactHooks.configs.recommended.rules,
      // One component per file, so fast refresh keeps working (CLAUDE.md conventions).
      'react-refresh/only-export-components': ['error', { allowConstantExport: true }],
      // A sideways list must be reachable by keyboard so it can be scrolled with the arrow keys
      // (DoD design rules, shelves; axe "scrollable-region-focusable"). Its element is a labelled
      // role="region", so focusable regions are allowed as well as tab panels.
      'jsx-a11y/no-noninteractive-tabindex': ['error', { roles: ['tabpanel', 'region'] }],
    },
  },
  {
    // A file with over 300 lines of code is a sign it holds more than one job: a warning, not an
    // error, so the six files over it on 5 Nov 2026 (router.tsx the largest) can be split one at a
    // time (QA-5, finding R6). Comments and blank lines don't count; the generated database types
    // and the generated list of the world's languages (RTL-2) are exempt.
    files: ['src/**/*.{ts,tsx}'],
    ignores: ['src/lib/database.types.ts', 'src/lib/world-language-table.ts', '**/*.test.{ts,tsx}'],
    rules: { 'max-lines': ['warn', { max: 300, skipBlankLines: true, skipComments: true }] },
  },
  {
    // Test files describe many cases in one `describe` block, so the function length limit is off.
    files: ['**/*.test.{ts,tsx}', 'e2e/**/*.ts'],
    rules: { 'max-lines-per-function': 'off' },
  },
);
