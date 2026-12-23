/**
 * OtherWaysToLogIn: the end of the log-in card, "or log in with" and one centred row of the
 * Google, Apple and Microsoft tiles with "Use a passkey" at its end (story S1-E2-09; board H05,
 * NEWLOOK-11: the email form comes first).
 *
 * Each part shows only while its flag is on: social_login for the providers, passkey_login for
 * the passkey (both off in March). With both off, nothing shows and the page is the S1-E2-05 form.
 * Who shows it: SignInPage.
 * What it calls: api/socialSignIn.ts. A provider log-in leaves for the provider and comes back to
 * /auth/social-return; a passkey log-in happens here and calls onSignedIn.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { getSupabaseClient } from '@/lib/supabase';

import { signInWithPasskey, startSocialLogIn, type SocialProvider } from '../api/socialSignIn';

import { useSocialProviders } from '../hooks/useSocialProviders';

import { OrDivider } from './OrDivider';
import { SocialButtons } from './SocialButtons';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** What went wrong, as a message key in auth.json. */
type Problem = 'social.logInFailed' | 'passkey.failed' | 'passkey.cancelled';

/**
 * The two actions and their state.
 *
 * @param onSignedIn - called after a passkey log-in
 * @returns logInWith, logInWithPasskey, isBusy and the problem to show
 */
function useOtherWays(onSignedIn: () => void) {
  const [isBusy, setIsBusy] = useState(false);
  const [problem, setProblem] = useState<Problem | null>(null);

  /** Leaves for the provider; on a failure to start, says so here. */
  async function logInWith(provider: SocialProvider) {
    setIsBusy(true);
    setProblem(null);
    try {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      await startSocialLogIn(client, provider);
    } catch {
      setProblem('social.logInFailed');
      setIsBusy(false);
    }
  }

  /** Asks the browser for a passkey, then goes on as after any log-in. */
  async function logInWithPasskey() {
    setIsBusy(true);
    setProblem(null);
    const client = await getSupabaseClient();
    const outcome = client === null ? 'failed' : await signInWithPasskey(client);
    setIsBusy(false);
    if (outcome === 'signed_in') onSignedIn();
    else setProblem(outcome === 'cancelled' ? 'passkey.cancelled' : 'passkey.failed');
  }

  return { logInWith, logInWithPasskey, isBusy, problem };
}

/**
 * Renders the other ways, or nothing while both flags are off.
 *
 * @param props.onSignedIn - what happens after a passkey log-in (SignInPage goes home)
 * @returns the "or log in with" divider and the buttons
 */
export function OtherWaysToLogIn({ onSignedIn }: { onSignedIn: () => void }) {
  const { t, i18n } = useAuthTranslation();
  const flags = useFeatureFlags();
  // Only providers that are set up and switched on count (SOCIAL-1).
  const providers = useSocialProviders();
  const isSocialLoginOn = providers.length > 0;
  const isPasskeyLoginOn = flags.isOn('passkey_login', false);
  const ways = useOtherWays(onSignedIn);
  if (!isSocialLoginOn && !isPasskeyLoginOn) return null;

  const passkey = isPasskeyLoginOn && (
    <Button
      variant="secondary"
      className="h-12"
      disabled={ways.isBusy}
      onClick={() => void ways.logInWithPasskey()}
    >
      <ActionIcon name="lock" size={20} />
      {t('passkey.use')}
    </Button>
  );
  // The row is named after the buttons it really shows: "Google, Microsoft, or Discord".
  const providerNames = new Intl.ListFormat(i18n.language, { type: 'disjunction' }).format(
    providers.map((provider) => t(`social.providerNames.${provider}`)),
  );
  // Board H05 (NEWLOOK-11): after the email form, "or log in with" and one centred row of the
  // providers' tiles, with the passkey at its end.
  return (
    <>
      <OrDivider label={t('social.orLogInWith')} />
      <div role="group" aria-label={t('social.logInGroup')} className="flex flex-col gap-3">
        {isSocialLoginOn ? (
          <SocialButtons
            look="row"
            groupLabel={providerNames}
            isBusy={ways.isBusy}
            onChoose={(provider) => void ways.logInWith(provider)}
          >
            {passkey}
          </SocialButtons>
        ) : (
          <div className="flex justify-center">{passkey}</div>
        )}
      </div>
      {ways.problem !== null && <Notice tone="error">{t(ways.problem)}</Notice>}
    </>
  );
}
