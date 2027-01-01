/**
 * Tests for the list of the apps' languages (S1-E18-15).
 * Apple's two lists are changed by hand, so these tests compare them with the one list.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

import { interfaceLanguages } from '../../src/schemas/interfaceLanguages';
import { appLanguages, buildLanguageFiles, defaultLanguage } from './app-languages';

const root = process.cwd();
const iosFolder = join(root, 'apps/kotlin/iosApp');

describe("the apps' languages", () => {
  it('are languages the website knows, in the same order, with the default among them', () => {
    const known = interfaceLanguages.filter((code) => appLanguages.includes(code));
    expect(appLanguages).toEqual(known);
    expect(appLanguages).toContain(defaultLanguage);
  });

  it("are the languages in the iPhone app's Info.plist", () => {
    const plist = readFileSync(join(iosFolder, 'iosApp/Info.plist'), 'utf8');
    const list = /<key>CFBundleLocalizations<\/key>\s*<array>([\s\S]*?)<\/array>/.exec(plist);
    const codes = [...(list?.[1] ?? '').matchAll(/<string>(\w+)<\/string>/g)].map(
      ([, code]) => code,
    );
    expect(codes).toEqual(appLanguages);
  });

  it('are the languages in the Xcode project', () => {
    const project = readFileSync(join(iosFolder, 'iosApp.xcodeproj/project.pbxproj'), 'utf8');
    const list = /knownRegions = \(([\s\S]*?)\);/.exec(project)?.[1] ?? '';
    const codes = list.split(',').map((code) => code.trim());
    expect(codes.filter((code) => code !== '' && code !== 'Base')).toEqual(appLanguages);
    expect(project).toContain(`developmentRegion = ${defaultLanguage};`);
  });

  it('are the languages Android keeps in the package, with the one for Portugal', () => {
    const build = readFileSync(join(root, 'apps/kotlin/androidApp/build.gradle.kts'), 'utf8');
    const list = /localeFilters \+= listOf\(([^)]*)\)/.exec(build)?.[1] ?? '';
    const codes = [...list.matchAll(/"([\w-]+)"/g)].map(([, code]) => code);
    expect(codes).toEqual([...appLanguages, 'pt-rPT']);
  });

  it("are written into Android's own list and the shared code", () => {
    for (const contents of buildLanguageFiles().values()) {
      for (const code of appLanguages) expect(contents).toContain(`"${code}"`);
    }
  });
});
