/**
 * Checks that the iPhone app offers notifications only when Apple lets it have them (S1-E16-42c).
 * Who calls it: Vitest, with the other tests of the apps' contracts.
 * What it calls next: nothing; it reads three settings files and one Kotlin file of the app.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

const apps = join(__dirname, '../../apps/kotlin');
const read = (file: string) => readFileSync(join(apps, file), 'utf8');

describe("the iPhone app's notifications", () => {
  it("are offered only by a build that has Apple's permission for them", () => {
    const isOffered = /^PUSH_NOTIFICATIONS=YES$/m.test(
      read('iosApp/Configuration/Config.xcconfig'),
    );
    const hasPermission = read('iosApp/Configuration/iosApp.entitlements').includes(
      '<key>aps-environment</key>',
    );
    expect(isOffered).toBe(hasPermission);
  });

  it('read the setting under the name that Info.plist gives it', () => {
    const source = 'shared/ui/src/iosMain/kotlin/tech/ghemotoc/ui/notifying/ApplePhoneAddress.kt';
    const key = /READY_KEY = "(\w+)"/.exec(read(source))?.[1];
    expect(read('iosApp/iosApp/Info.plist')).toContain(
      `<key>${key}</key>\n\t<string>$(PUSH_NOTIFICATIONS)</string>`,
    );
  });
});
