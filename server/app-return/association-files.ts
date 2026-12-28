/**
 * The two files in which the website says which apps are its own (story S1-E16-12).
 *
 * Apple reads /.well-known/apple-app-site-association and Android /.well-known/assetlinks.json
 * when somebody installs the app. A phone hands our return addresses only to an app these files name.
 * Who calls it: vite.config.ts, which writes them into dist/ at build time, and
 * server/security-headers.ts, which gives Apple's file its type.
 * What it calls next: nothing. The values are in src/config/appSigning.ts.
 */
import { ageCheckReturnPath, type AppSigning, appSigning } from '../../src/config/appSigning.ts';
import { appIdentifier } from '../../src/config/brand.ts';

/** Where Apple looks. The name has no ending, so the file's type is set in dist/_headers. */
export const appleFilePath = '/.well-known/apple-app-site-association';

/** Where Android looks. */
export const androidFilePath = '/.well-known/assetlinks.json';

/**
 * Apple's file. `webcredentials` lets the app's own sign-in sheet end at our address; `applinks`
 * lets iOS open the app at the age check's address. Sign-in is left out of `applinks` on purpose:
 * its address goes back to the sheet that asked and nowhere else.
 */
function appleFile(teamId: string): object {
  const app = `${teamId}.${appIdentifier}`;
  return {
    applinks: { details: [{ appIDs: [app], components: [{ '/': ageCheckReturnPath }] }] },
    webcredentials: { apps: [app] },
  };
}

/** Android's file. Which addresses open the app is in the app itself (AndroidManifest.xml). */
function androidFile(fingerprints: readonly string[]): object {
  return [
    {
      relation: ['delegate_permission/common.handle_all_urls'],
      target: {
        namespace: 'android_app',
        package_name: appIdentifier,
        sha256_cert_fingerprints: fingerprints,
      },
    },
  ];
}

/**
 * The files to publish.
 *
 * @param signing - who signs the apps; today's values unless a test passes others
 * @returns a map from path to contents; a phone whose value is empty has no file
 */
export function associationFiles(signing: AppSigning = appSigning): Map<string, string> {
  const files = new Map<string, string>();
  if (signing.appleTeamId !== '') {
    files.set(appleFilePath, JSON.stringify(appleFile(signing.appleTeamId)));
  }
  if (signing.androidFingerprints.length > 0) {
    files.set(androidFilePath, JSON.stringify(androidFile(signing.androidFingerprints)));
  }
  return files;
}
