/**
 * Tests for the app text generator (APPS-2b): how locale files become Compose resources and the
 * iPhone shell's string catalog, and that staff texts never reach an app (Robert, 1 Dec 2026).
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import {
  androidLibraryFiles,
  androidResourcesFolder,
  appFiles,
  appTextFiles,
  buildAppTextFiles,
  entryXml,
  eachLanguageTexts,
  escapeResourceText,
  flattenGroup,
  iosPermissionCatalog,
  iosStringCatalog,
  placeholderOrder,
  positionalPlaceholders,
  resourceName,
  staleAppTextFiles,
  websiteOnlyFiles,
  type AppText,
} from './app-texts';
import { isStaffPath, staffFiles } from './staff-texts';

const root = process.cwd();

describe('app texts', () => {
  it("puts our own word for closing a window in place of the Android library's", () => {
    const files = androidLibraryFiles(root, ['en', 'de', 'pt']);
    const closeIn = (folder: string) =>
      /name="close_sheet">([^<]*)</.exec(
        files.get(`${androidResourcesFolder}/${folder}/text_library.xml`) ?? '',
      )?.[1];

    expect(closeIn('values')).toBe('Close');
    expect(closeIn('values-de')).toBe('Schließen');
    // The library has words for Portugal too, which would win over ours for Portuguese.
    expect(closeIn('values-pt-rPT')).toBe('Fechar');
  });

  it('gives every locale file exactly one list, so a new file never reaches the apps unseen', () => {
    const files = readdirSync(join(root, 'src/locales/en')).map((name) =>
      name.replace(/\.json$/, ''),
    );
    const listed = [...appFiles, ...staffFiles, ...websiteOnlyFiles];
    expect(new Set(listed).size).toBe(listed.length);
    expect([...files].sort()).toEqual([...listed].sort());
  });

  it('refuses a locale file that is in no list', () => {
    expect(() => appTextFiles(['common', 'brandNewThing'])).toThrow(/brandNewThing/);
  });

  it('leaves staff and website-only files out', () => {
    expect(appTextFiles(['common', 'staff', 'seo'])).toEqual(['common']);
  });

  it('drops staff and admin subtrees inside a member file', () => {
    const output: AppText[] = [];
    flattenGroup(
      { title: 'Data', staff: { queue: 'Queue' }, adminNote: 'x' },
      ['dataRequests'],
      output,
    );
    expect(output.map((entry) => entry.name)).toEqual(['dataRequests__title']);
  });

  it('joins key parts with two underscores so similar keys never collide', () => {
    expect(resourceName(['common', 'a', 'b_c'])).not.toBe(resourceName(['common', 'a_b', 'c']));
    expect(resourceName(['common', 'nav', 'home'])).toBe('common__nav__home');
  });

  it('turns i18next plurals into one plurals entry and keeps the zero form as its own string', () => {
    const output: AppText[] = [];
    flattenGroup(
      { found_zero: 'None', found_one: 'One', found_other: '{{count}} found' },
      ['search'],
      output,
    );
    expect(output).toContainEqual({
      kind: 'plurals',
      name: 'search__found',
      forms: { zero: 'None', one: 'One', other: '{{count}} found' },
    });
    expect(output).toContainEqual({ kind: 'string', name: 'search__found_zero', text: 'None' });
  });

  it('keeps keys that only look like plurals as plain texts', () => {
    const output: AppText[] = [];
    flattenGroup({ how_many: 'How many?' }, ['common'], output);
    expect(output).toEqual([{ kind: 'string', name: 'common__how_many', text: 'How many?' }]);
  });

  it('gives a placeholder the same number in a language that puts the words in another order', () => {
    const english = { kind: 'string', name: 'killed', text: '{{from}} killed {{to}}' } as const;
    const romanian = { ...english, text: '{{to}} a fost ucis de {{from}}' };
    expect(entryXml(romanian, placeholderOrder(english))).toEqual([
      '    <!-- %1 = from, %2 = to -->',
      '    <string name="killed">%2$s a fost ucis de %1$s</string>',
    ]);
  });

  it('numbers placeholders in the order they first appear', () => {
    const order: string[] = [];
    expect(positionalPlaceholders('{{name}} has {{count}}, {{name}}', order)).toBe(
      '%1$s has %2$s, %1$s',
    );
    expect(order).toEqual(['name', 'count']);
  });

  it('escapes XML and backslashes but keeps apostrophes as Compose reads them', () => {
    expect(escapeResourceText("Couldn't <save> & \\ retry\nnow")).toBe(
      "Couldn't &lt;save&gt; &amp; \\\\ retry\\nnow",
    );
  });

  it('names the placeholders in a comment above the text', () => {
    expect(entryXml({ kind: 'string', name: 'common__year', text: '{{year}} BC' })).toEqual([
      '    <!-- %1 = year -->',
      '    <string name="common__year">%1$s BC</string>',
    ]);
  });

  it('writes English as the default folder, the other languages beside it and the iPhone catalog', () => {
    const files = buildAppTextFiles(root);
    const paths = [...files.keys()];
    expect(paths.some((path) => path.endsWith('/values/text_common.xml'))).toBe(true);
    expect(paths.some((path) => path.endsWith('/values-ro/text_common.xml'))).toBe(true);
    expect(paths.some((path) => path.endsWith('/values-nb/text_common.xml'))).toBe(true);
    expect(paths.some((path) => /text_(staff|moderation|websiteAdmin)\.xml$/.test(path))).toBe(
      false,
    );
    const catalog = JSON.parse(files.get(iosStringCatalog) ?? '{}');
    expect(catalog.sourceLanguage).toBe('en');
    expect(catalog.strings['common:nav.home'].localizations.en.stringUnit.value).toBe('Home');
  });

  it('gives iOS the reason for saving a picture in each language, the same as in Info.plist (S1-E16-39)', () => {
    const catalog = JSON.parse(buildAppTextFiles(root).get(iosPermissionCatalog) ?? '{}');
    const sentences = catalog.strings.NSPhotoLibraryAddUsageDescription.localizations;
    expect(Object.keys(sentences)).toHaveLength(10);
    const infoList = readFileSync(join(root, 'apps/kotlin/iosApp/iosApp/Info.plist'), 'utf8');
    expect(infoList).toContain(`<string>${sentences.en.stringUnit.value}</string>`);
  });

  it('gives every app the words of a certificate in Romanian and in English (S1-E16-25)', () => {
    const texts = eachLanguageTexts(root, ['en', 'ro']);
    const names = texts.map((text) => text.name);
    expect(names).toContain('eachLanguage__en__certificates__sheet__didWinner');
    expect(names).toContain('eachLanguage__ro__certificates__sheet__didWinner');
    expect(names).toContain('eachLanguage__ro__appSignIn__months__january');
  });

  it('matches the committed files', () => {
    expect(staleAppTextFiles(root)).toEqual([]);
  });

  it('drops staff texts inside member files by their key path (APPS-2e)', () => {
    expect(isStaffPath(['hub', 'hubStaff', 'title'])).toBe(true);
    expect(isStaffPath(['dataRequests', 'page', 'title'])).toBe(true);
    expect(isStaffPath(['common', 'maintenance', 'staffSignIn'])).toBe(true);
    expect(isStaffPath(['common', 'admin', 'title'])).toBe(true);
  });

  it('keeps member texts that only mention staff (APPS-2e)', () => {
    expect(isStaffPath(['notifications', 'what', 'pictureOpenedByStaff'])).toBe(false);
    expect(isStaffPath(['account', 'teacherBadge', 'settings', 'waitingForStaff'])).toBe(false);
    expect(isStaffPath(['dataRequests', 'pageTitle'])).toBe(false);
  });

  it('treats the staff Settings page as a staff file (APPS-2e)', () => {
    expect(staffFiles).toContain('settings');
    expect(appFiles).not.toContain('settings');
  });
});
