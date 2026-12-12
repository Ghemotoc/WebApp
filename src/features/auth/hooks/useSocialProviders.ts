/**
 * useSocialProviders: which of Google, Apple and Microsoft show a button right now (SOCIAL-1).
 *
 * Who calls it: SocialButtons (its default list), SignUpForm, OtherWaysToLogIn,
 * JoinPromptSocialLinks and Settings › Ways to log in (LoginMethodsSection).
 * What it calls: useFeatureFlags and enabledSocialProviders() in api/socialSignIn.ts.
 * Safe default: while the flags load or can't be read, every switch counts as off, so no button
 * leads to a provider that isn't set up yet.
 */
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { enabledSocialProviders, type SocialProvider } from '../api/socialSignIn';

/**
 * Lists the providers that are switched on.
 *
 * @returns the providers in board order; empty while social_login is off
 */
export function useSocialProviders(): SocialProvider[] {
  const flags = useFeatureFlags();
  return enabledSocialProviders((flagKey) => flags.isOn(flagKey, false));
}
