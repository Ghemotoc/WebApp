/**
 * Tests for enabledSocialProviders() (SOCIAL-1): which provider buttons show for a set of switches.
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import { enabledSocialProviders } from './socialSignIn';

/**
 * Builds a flag reader from the names that are on.
 *
 * @param onFlags - the flags switched on
 * @returns a reader like useFeatureFlags().isOn with a safe default of off
 */
function flagsOn(...onFlags: string[]) {
  return (flagKey: string) => onFlags.includes(flagKey);
}

describe('enabledSocialProviders', () => {
  it('shows no provider while social_login is off, whatever their own switches say', () => {
    expect(enabledSocialProviders(flagsOn('social_login_google', 'social_login_apple'))).toEqual(
      [],
    );
  });

  it('shows only Google when social_login and Google are on', () => {
    expect(enabledSocialProviders(flagsOn('social_login', 'social_login_google'))).toEqual([
      'google',
    ]);
  });

  it('keeps the board order: Google, Apple, Microsoft', () => {
    const everything = flagsOn(
      'social_login',
      'social_login_microsoft',
      'social_login_apple',
      'social_login_google',
    );
    expect(enabledSocialProviders(everything)).toEqual(['google', 'apple', 'azure']);
  });

  it('shows nothing when social_login is on but no provider is', () => {
    expect(enabledSocialProviders(flagsOn('social_login'))).toEqual([]);
  });

  it('puts Discord after Microsoft, and shows it only while its own switch is on (SOCIAL-2)', () => {
    const withoutDiscord = flagsOn('social_login', 'social_login_google');
    expect(enabledSocialProviders(withoutDiscord)).toEqual(['google']);
    const withDiscord = flagsOn(
      'social_login',
      'social_login_discord',
      'social_login_google',
      'social_login_microsoft',
    );
    expect(enabledSocialProviders(withDiscord)).toEqual(['google', 'azure', 'discord']);
  });
});
