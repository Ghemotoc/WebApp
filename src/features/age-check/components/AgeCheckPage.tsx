/**
 * AgeCheckPage: "Confirm your age", screen 2.3 (story S1-E2-08, part 08a; board
 * AgeCheck.dc.html).
 *
 * Who shows it: the router, at /age-check. AgeCheckNotice and the return page link here.
 * What it shows: the line being checked (13 or 18, from my_age_check()), the selfie, what we
 * keep and "Continue with Didit" (AgeCheckStartPanel) in the card of the lilac joining band (board
 * H09, NEWLOOK-11), with "One quick check." and the three steps at the left. A check
 * already done shows its result instead, after the way to send a document when staff asked for one
 * (S1-E2-28); with nothing to check it says so. Signed out, it asks
 * the person to log in. After a check that didn't work, ManualCheckPanel offers a manual check
 * (part 08b).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { brand } from '@/config/brand';
import { useSession } from '@/features/auth/hooks/useSession';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { MyAgeCheck } from '../api/ageCheck';
import { useMyAgeCheck } from '../hooks/useMyAgeCheck';

import { AgeCheckResultSummary } from './AgeCheckResultSummary';
import { AgeCheckStartPanel } from './AgeCheckStartPanel';
import { AgeCheckSteps } from './AgeCheckSteps';
import { ManualCheckPanel } from './ManualCheckPanel';

/** The class of a link drawn as a secondary button. */
const linkButtonClass =
  'inline-flex h-11 items-center self-start rounded-full button-glass px-4 type-body font-semibold no-underline';

/**
 * What a check that can't start shows: its result when there is one, otherwise "nothing to do"
 * with the way to the year of birth in Settings.
 *
 * @param props.check - the person's check
 * @returns the block
 */
function NoCheckToDo({ check }: { check: MyAgeCheck }) {
  const { t } = useTranslation('account');
  if (check.proof?.canSend === true) return <ManualCheckPanel check={check} />;
  if (check.result === '18_or_over' || check.result === '13_or_over') {
    return <AgeCheckResultSummary check={check} />;
  }
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 text-ink-muted">{t('ageCheck.nothingToDo')}</p>
      <p className="m-0 text-ink-muted">{t('ageCheck.birthYearInSettings')}</p>
      <Link to="/settings" className={linkButtonClass}>
        {t('ageCheck.openSettings')}
      </Link>
    </div>
  );
}

/**
 * The card's body: a wait, the signed-out line, an error, the result or the start panel.
 *
 * @returns the body
 */
function AgeCheckCardBody() {
  const { t } = useTranslation('account');
  const { userId, isKnown } = useSession();
  const { check, loadFailed } = useMyAgeCheck();
  if (!isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  if (userId === null) {
    return (
      <div className="flex flex-col gap-3">
        <p className="m-0 text-ink-muted">{t('ageCheck.signedOut')}</p>
        <Link to="/sign-in" className={linkButtonClass}>
          {t('ageCheck.logIn')}
        </Link>
      </div>
    );
  }
  if (loadFailed) return <Notice tone="error">{t('ageCheck.loadFailed')}</Notice>;
  if (check === undefined) return null;
  if (check === null) return <p className="m-0 text-ink-muted">{t('ageCheck.nothingToDo')}</p>;
  if (!check.canStart) return <NoCheckToDo check={check} />;
  return (
    <>
      <AgeCheckStartPanel />
      <ManualCheckPanel check={check} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the age check screen
 */
export function AgeCheckPage() {
  const { t } = useTranslation('account');
  const { check } = useMyAgeCheck();
  // The 18 line is checked when the year of birth says 18 or over; otherwise the 13 line.
  const cardIntro = check?.threshold === 18 ? t('ageCheck.intro18') : t('ageCheck.intro13');

  // Board H09 (NEWLOOK-11): the lilac band, "One quick check." and the lead at the left with
  // the three steps under them, and the card with the selfie at the right.
  const intro = (
    <>
      <JoinBandTitle
        lines={[t('ageCheck.band.title1'), t('ageCheck.band.title2')]}
        lead={t('ageCheck.band.lead', { productName: brand.productName })}
      />
      <AgeCheckSteps />
    </>
  );
  const card = (
    <>
      <div className="flex flex-col gap-2">
        <h2 className="m-0 type-title text-ink-heading">{t('ageCheck.heading')}</h2>
        <p className="m-0 type-body text-ink-muted">{cardIntro}</p>
      </div>
      <AgeCheckCardBody />
      <p className="m-0 type-body text-ink-muted">{t('ageCheck.byDidit')}</p>
    </>
  );
  return (
    <>
      <title>{t('ageCheck.documentTitle')}</title>
      <JoinBand intro={intro} card={card} cardLabel={t('ageCheck.heading')} />
    </>
  );
}
