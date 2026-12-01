/**
 * StaffAccessRefused: what a visitor or a member sees at any /staff address (story S1-E11-01).
 *
 * Who shows it: StaffLayout, instead of the staff frame, when the signed-in person holds no staff
 * role or nobody is signed in. The server has already refused everything on its own
 * (architecture 1.8.1); this page only says so in plain words and offers the way back.
 * Signed out, it also offers "Continue with Google": a team member's first Google sign-in on the
 * staff domain makes their staff account, and the return page brings them back to /staff
 * (S1-E2-07c; Robert, 1 Dec 2026). The ordinary log-in link stays for the March sign-in.
 * What it calls: startSocialLogIn() from the auth feature.
 * Plain components, no doodles (CLAUDE.md, Designs: staff screens).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { PageContainer } from '@/components/ui/PageContainer';
import { startSocialLogIn } from '@/features/auth/api/socialSignIn';
import { SocialButtons } from '@/features/auth/components/SocialButtons';
import { getSupabaseClient } from '@/lib/supabase';

/** Why the person is refused. */
export type RefusalReason = 'signed_out' | 'not_staff';

/**
 * The Google button for team members, with a plain line when Google can't be reached.
 *
 * @returns the hint, the button and, after a failure, the error line
 */
function StaffGoogleSignIn() {
  const { t } = useTranslation('staff');
  const [isBusy, setIsBusy] = useState(false);
  const [hasFailed, setHasFailed] = useState(false);

  /** Leaves for Google; the return page decides where the person lands. */
  async function goToGoogle() {
    setIsBusy(true);
    setHasFailed(false);
    try {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('No database settings.');
      await startSocialLogIn(client, 'google');
    } catch {
      // Google or Supabase Auth refused to start; say so plainly and let the person try again.
      setHasFailed(true);
      setIsBusy(false);
    }
  }

  return (
    <>
      <p className="m-0 text-ink-muted">{t('refused.googleHint')}</p>
      <div className="max-w-[360px]">
        <SocialButtons
          groupLabel={t('refused.googleGroup')}
          providers={['google']}
          isBusy={isBusy}
          onChoose={() => void goToGoogle()}
        />
      </div>
      {hasFailed ? (
        <p role="alert" className="m-0 text-ink-muted">
          {t('refused.googleFailed')}
        </p>
      ) : null}
    </>
  );
}

/**
 * Renders the refusal page.
 *
 * @param props.reason - signed out, or signed in without a staff role
 * @returns the page
 */
export function StaffAccessRefused({ reason }: { reason: RefusalReason }) {
  const { t } = useTranslation('staff');
  const isSignedOut = reason === 'signed_out';
  return (
    <div className="min-h-dvh bg-paper text-ink">
      <main id="main" tabIndex={-1} className="focus:outline-none">
        <PageContainer className="flex max-w-[720px] flex-col gap-4 pt-16 pb-12">
          <title>{t('refused.documentTitle')}</title>
          <Eyebrow>{t('shell.eyebrow')}</Eyebrow>
          <h1 className="m-0 type-title text-ink-heading">{t('refused.heading')}</h1>
          <p className="m-0 text-ink-muted">{t(`refused.${reason}`)}</p>
          {isSignedOut ? <StaffGoogleSignIn /> : null}
          <p className="m-0">
            <Link to={isSignedOut ? '/sign-in' : '/'} className="font-semibold text-link underline">
              {t(isSignedOut ? 'refused.signIn' : 'refused.goHome')}
            </Link>
          </p>
        </PageContainer>
      </main>
    </div>
  );
}
