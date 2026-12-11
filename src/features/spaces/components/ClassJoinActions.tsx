/**
 * ClassJoinActions: the buttons under a class invite (story S1-E8-11 criterion 5; board
 * G02-ClassInvite, user story 8.2).
 *
 * Who shows it: ClassInvitePanel, once the code is known to work.
 * What it shows: for a signed-in pupil, "Join the class" (the main button) and "Not now" (a quiet
 * button back to Together); joining opens the class when the pupil can read it. For a visitor,
 * Join free, which opens sign-up at /join/<code> so the class code joins the class as the account
 * is made (IDEAS-3c), and Log in (NEWLOOK-10; open sign-up, Robert, 2 Dec 2026).
 * What it calls: useJoinClass's join() (held by the panel, so its answer outlives the preview),
 * useSession.
 */
import { Link, useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';

import type { useJoinClass } from '../hooks/useClassSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/** Joining, as useJoinClass() gives it. */
type Joining = ReturnType<typeof useJoinClass>;

/** Where "Not now" goes: Together, the forums page (user story 8.2). */
const togetherAddress = '/forums';

/**
 * Join free and Log in for a signed-out visitor (board G02 note, NEWLOOK-10: sign-up is open, so
 * the line about joining by invitation is gone).
 *
 * @param props.code - the code from the link
 * @returns the two ways in
 */
function SignedOutJoin({ code }: { code: string }) {
  const { t } = useSpacesTranslation();
  return (
    <ButtonRow>
      {/* The code goes with the new account, so it joins the class straight away (IDEAS-3c). */}
      <Link to={`/join/${encodeURIComponent(code)}`} className={buttonClassName({ size: 'lg' })}>
        {t('joinClass.joinFree')}
      </Link>
      <Link to="/sign-in" className={buttonClassName({ variant: 'secondary', size: 'lg' })}>
        {t('joinClass.logIn')}
      </Link>
    </ButtonRow>
  );
}

/**
 * Renders the buttons for the person looking.
 *
 * @param props.code - the code from the link
 * @param props.joining - the join call
 * @returns "Join the class" and "Not now", or the ways in for a visitor
 */
export function ClassJoinActions({ code, joining }: { code: string; joining: Joining }) {
  const { t } = useSpacesTranslation();
  const { userId } = useSession();
  const navigate = useNavigate();

  /** Joins, then opens the class when the pupil can already read it. */
  async function join() {
    const joined = await joining.join(code).catch(() => null);
    if (joined?.canRead === true) void navigate(`/spaces/${joined.slug}`);
  }

  if (userId === null) return <SignedOutJoin code={code} />;
  return (
    <>
      <ButtonRow>
        <Button type="button" size="lg" disabled={joining.isRunning} onClick={join}>
          {t('joinClass.join')}
        </Button>
        <Link
          to={togetherAddress}
          className={buttonClassName({ variant: 'secondary', size: 'lg' })}
        >
          {t('joinClass.notNow')}
        </Link>
      </ButtonRow>
      <div aria-live="polite">
        {joining.failure !== null && (
          <Notice tone="error">{t(`classInvite.failures.${joining.failure.failure}`)}</Notice>
        )}
      </div>
    </>
  );
}
