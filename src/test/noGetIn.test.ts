/**
 * noGetIn: no interface text says "Get in" ("Intră" alone) any more (AUDIT-2).
 *
 * Why: Robert chose the boards' words on 12 Dec 2026 (decision card, 05:22 UTC): a visitor is
 * asked to "Log in" ("Intră în cont") or "Join free", replacing the one "Get in" button of
 * GETIN-1 (13 Nov 2026). This test fails the build if the old words come back in a locale file.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { describe, expect, it } from 'vitest';

/** Every text value in a locale file, with its key path. */
function textsOf(value: unknown, path: string, found: Array<[string, string]>): void {
  if (typeof value === 'string') {
    found.push([path, value]);
    return;
  }
  if (value !== null && typeof value === 'object') {
    for (const [key, inner] of Object.entries(value)) textsOf(inner, `${path}.${key}`, found);
  }
}

/** The texts of one language's locale files. */
function localeTexts(language: string): Array<[string, string]> {
  const folder = join(process.cwd(), 'src', 'locales', language);
  const found: Array<[string, string]> = [];
  for (const file of readdirSync(folder).filter((name) => name.endsWith('.json'))) {
    textsOf(JSON.parse(readFileSync(join(folder, file), 'utf8')), file, found);
  }
  return found;
}

describe('no "Get in" in the interface', () => {
  it('no English text says "Get in"', () => {
    const offenders = localeTexts('en').filter(([, text]) => /\bGet in\b/.test(text));
    expect(offenders).toEqual([]);
  });

  it('no Romanian log-in text is "Intră" alone or "Intră ca să"', () => {
    // "Intră" alone still means "go in" elsewhere (a space's Join button), so only log-in keys count.
    const isLogInKey = (path: string) => /log ?in|sign ?in/i.test(path);
    const offenders = localeTexts('ro').filter(
      ([path, text]) =>
        text.startsWith('Intră ca să') || (text.trim() === 'Intră' && isLogInKey(path)),
    );
    expect(offenders).toEqual([]);
  });
});
