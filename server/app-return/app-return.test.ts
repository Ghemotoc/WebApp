/**
 * Coming back into the apps through our own website (story S1-E16-12). Who runs it: `npm test`.
 * The settings are empty today, so the tests pass made-up values where a phone would need them.
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { ageCheckReturnPath, appSigning, signInReturnPath } from '../../src/config/appSigning';
import { appIdentifier } from '../../src/config/brand';

import { androidFilePath, appleFilePath, associationFiles } from './association-files';
import { androidAppAddress, signInReturnPage } from './sign-in-return';

const site = 'https://site.example';
const fingerprint = Array.from({ length: 32 }, () => 'AB').join(':');
const androidPhone = 'Mozilla/5.0 (Linux; Android 16) Chrome/143.0 Mobile';

/** The end of the button's address: this app and no other. */
const onlyOurApp = `#Intent;scheme=${appIdentifier};package=${appIdentifier};end`;

/** The Kotlin folders of the apps: their identifier without its last word. */
const appFolder = appIdentifier.split('.').slice(0, 2).join('/');

/** A file of the app projects, as text. */
const appFile = (path: string) => readFileSync(`apps/kotlin/${path}`, 'utf8');

describe('the files that name our own apps', () => {
  it('has no file for a phone whose value is empty', () => {
    expect(associationFiles({ appleTeamId: '', androidFingerprints: [] }).size).toBe(0);
  });

  it('tells an iPhone which app may take sign-in and the age check', () => {
    const files = associationFiles({ appleTeamId: 'A1B2C3D4E5', androidFingerprints: [] });
    expect([...files.keys()]).toEqual([appleFilePath]);
    expect(JSON.parse(files.get(appleFilePath) ?? '')).toEqual({
      applinks: {
        details: [
          {
            appIDs: [`A1B2C3D4E5.${appIdentifier}`],
            components: [{ '/': '/age-check/app-return' }],
          },
        ],
      },
      webcredentials: { apps: [`A1B2C3D4E5.${appIdentifier}`] },
    });
  });

  it('tells Android which app may open our return addresses', () => {
    const files = associationFiles({ appleTeamId: '', androidFingerprints: [fingerprint] });
    expect([...files.keys()]).toEqual([androidFilePath]);
    expect(JSON.parse(files.get(androidFilePath) ?? '')).toEqual([
      {
        relation: ['delegate_permission/common.handle_all_urls'],
        target: {
          namespace: 'android_app',
          package_name: appIdentifier,
          sha256_cert_fingerprints: [fingerprint],
        },
      },
    ]);
  });

  it('holds only values the phones can read', () => {
    expect(appSigning.appleTeamId).toMatch(/^([A-Z0-9]{10})?$/);
    for (const print of appSigning.androidFingerprints) {
      expect(print).toMatch(/^([0-9A-F]{2}:){31}[0-9A-F]{2}$/);
    }
  });
});

describe('the addresses in the apps', () => {
  it('are the website’s own, on Android and on an iPhone', () => {
    const manifest = appFile('androidApp/src/main/AndroidManifest.xml');
    const signIn = appFile(`shared/data/src/commonMain/kotlin/${appFolder}/data/CompanySignIn.kt`);
    const ageCheck = appFile(
      `shared/ui/src/commonMain/kotlin/${appFolder}/ui/platform/AgeCheckPage.kt`,
    );
    expect(manifest).toContain(`android:path="${signInReturnPath}"`);
    expect(manifest).toContain(`android:path="${ageCheckReturnPath}"`);
    expect(signIn).toContain(`"${signInReturnPath}"`);
    expect(ageCheck).toContain(`${ageCheckReturnPath}"`);
  });
});

describe('the page a phone sees when it couldn’t check the address', () => {
  /** The page as [userAgent] gets it, with [answer] behind its address. */
  const pageFor = (userAgent: string, answer: string) =>
    signInReturnPage(
      new Request(`${site}${signInReturnPath}${answer}`, {
        headers: { 'User-Agent': userAgent, 'Accept-Language': 'en' },
      }),
    );

  it('names our app in the button, so Android gives the code to no other one', async () => {
    const html = await pageFor(androidPhone, '?code=abc-123').text();
    expect(html).toContain(`<a href="intent://sign-in?code=abc-123${onlyOurApp}">Open the app</a>`);
  });

  it('passes on only what Supabase Auth says, and lets nothing change the app it names', () => {
    const address = androidAppAddress(
      new URL(`${site}/?code=a%23Intent;package=other;end&next=x&error=access_denied`),
    );
    expect(address).toBe(
      `intent://sign-in?code=a%23Intent%3Bpackage%3Dother%3Bend&error=access_denied${onlyOurApp}`,
    );
  });

  it('writes nothing from the address into the page as HTML', async () => {
    const html = await pageFor(
      androidPhone,
      '?code=%22%3E%3Cscript%3Ealert(1)%3C/script%3E',
    ).text();
    expect(html).not.toContain('<script');
  });

  it('has no button on a phone without such an address, and shows no code', async () => {
    const html = await pageFor('Mozilla/5.0 (iPhone)', '?code=abc-123').text();
    expect(html).not.toContain('<a ');
    expect(html).not.toContain('abc-123');
  });

  it('is kept by no cache and shown by no search engine', () => {
    const { headers } = pageFor(androidPhone, '');
    expect(headers.get('Cache-Control')).toBe('no-store');
    expect(headers.get('X-Robots-Tag')).toBe('noindex');
  });
});
