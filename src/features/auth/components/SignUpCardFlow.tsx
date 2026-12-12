/**
 * SignUpCardFlow: the part of the sign-up card that changes: the invite gate, or the form and the
 * steps after it (stories S1-E2-01, S1-E2-02, S1-E2-10).
 *
 * In order of priority:
 * 1. while the invite is being checked: "Checking your invitation…";
 * 2. while invite_only is on and there is no working invitation: InviteGate;
 * 3. otherwise the "Invitation accepted" box (JoinState, board H02) (or, with sign-up
 *    open, a note that a dead link's code isn't needed, OPEN-SIGNUP), a legal-texts error if
 *    they couldn't load, and
 *    SignUpCardBody (the form, the age refusal or "Check your email").
 * Who shows it: SignUpPage, inside the card.
 */

import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';

import type { SignUpContext } from '../api/signUp';
import type { useSignUpForm } from '../hooks/useSignUpForm';

import { InviteGate, type InviteGateReason } from './InviteGate';
import { SignUpCardBody } from './SignUpCardBody';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** What the flow needs from the page. */
interface SignUpCardFlowProps {
  gateReason: InviteGateReason | 'checking' | null;
  /** The code in /join/<code>, or null on /sign-up. */
  inviteCode: string | null;
  /** True when sign-up is open and the link's code no longer works, so it was dropped. */
  isCodeIgnored: boolean;
  form: ReturnType<typeof useSignUpForm>;
  context: SignUpContext | null;
  legalFailed: boolean;
}

/**
 * Renders the gate or the form.
 *
 * @returns the card's changing part
 */
export function SignUpCardFlow(props: SignUpCardFlowProps) {
  const { t } = useAuthTranslation();
  const { gateReason, form } = props;
  if (gateReason === 'checking')
    return <p className="m-0 text-ink-muted">{t('invite.checking')}</p>;
  if (gateReason !== null) {
    return <InviteGate reason={gateReason} codeFromAddress={props.inviteCode} />;
  }
  return (
    <>
      {props.inviteCode !== null && form.sentTo === null && (
        // Board H02: the tick box with what the invitation brings and its code, read out once.
        <div role="status">
          <JoinState
            icon="check"
            title={t('invite.accepted')}
            text={t('invite.acceptedPro', { code: props.inviteCode })}
            isDone
          />
        </div>
      )}
      {props.isCodeIgnored && form.sentTo === null && (
        <Notice tone="info">{t('invite.notNeeded')}</Notice>
      )}
      {props.legalFailed && <Notice tone="error">{t('signUp.errors.legalNotLoaded')}</Notice>}
      <SignUpCardBody form={form} context={props.context} />
    </>
  );
}
