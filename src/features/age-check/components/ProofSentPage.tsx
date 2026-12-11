/**
 * ProofSentPage: "Thank you. / Sent", /age-check/proof/sent (DIDIT-1b; board H22). The green done
 * circle says the proof arrived; the next lines say when we answer and when the file goes; Keep
 * reading is the way on.
 *
 * Who shows it: the router; OwnProofForm comes here after Send proof.
 * What it calls: useMyAgeCheck() for the latest deletion day. Without a proof waiting (decided
 * already, or opened by hand) it shows what ProofNeededPanel says instead.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinState } from '@/components/ui/JoinState';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { formatCalendarDate } from '@/lib/local-time';

import { useMyAgeCheck } from '../hooks/useMyAgeCheck';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { ProofBandIntro } from './ProofBandIntro';
import { isProofWaiting } from '../lib/proofState';

/**
 * The two states and Keep reading.
 *
 * @returns the card's body
 */
function SentBody({ deleteBy }: { deleteBy: string | null }) {
  const { t, i18n } = useAgeProofTranslation();
  const date = deleteBy === null ? '' : formatCalendarDate(deleteBy, i18n.language);
  return (
    <>
      <JoinState
        icon="check"
        title={t('sent.receivedTitle')}
        text={t('sent.receivedText')}
        isDone
      />
      <JoinState icon="lock" title={t('sent.fileTitle')} text={t('sent.fileText', { date })} />
      <Link to="/" className={buttonClassName({ size: 'hero' }, 'w-full')}>
        {t('sent.keepReading')}
      </Link>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the "Proof received" screen
 */
export function ProofSentPage() {
  const { t } = useAgeProofTranslation();
  const { check } = useMyAgeCheck();
  const proof = check?.proof ?? null;
  let body = <PagePlaceholder shape="text" isInsidePage />;
  if (check !== undefined && isProofWaiting(proof))
    body = <SentBody deleteBy={proof?.deleteBy ?? null} />;
  else if (check !== undefined) {
    body = (
      <Link to="/age-check" className={buttonClassName({ variant: 'secondary' }, 'self-start')}>
        {t('page.backToCheck')}
      </Link>
    );
  }
  const card = (
    <>
      <h2 className="m-0 type-title text-ink-heading">{t('sent.heading')}</h2>
      {body}
    </>
  );
  return (
    <>
      <title>{t('sent.documentTitle')}</title>
      <JoinBand
        intro={
          <ProofBandIntro lines={[t('sent.title1'), t('sent.title2')]} lead={t('sent.lead')} />
        }
        card={card}
        cardLabel={t('sent.documentTitle')}
      />
    </>
  );
}
