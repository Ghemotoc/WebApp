/**
 * AgeProofPage: "Send proof of age", /age-check/proof (DIDIT-1b; boards H20 and H20b). A private
 * page on the joining band: "Whose ID" first, then the member's own document (OwnProofForm) or a
 * link for a parent or guardian (GuardianLinkForm).
 *
 * Who shows it: the router. Send proof on the age check pages (ProofNeededPanel), the
 * proof-of-age ticket and the notice on Home lead here.
 * What it calls: useMyAgeCheck() for the proof state; after a document is sent it reads the check
 * again and moves on to /age-check/proof/sent (ProofSentPage). Signed out, or with no proof
 * needed, it says so with the way back to the age check.
 */
import { useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { Link, useNavigate } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinBand } from '@/components/ui/JoinBand';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { useSession } from '@/features/auth/hooks/useSession';

import { myAgeCheckQueryKey, type MyAgeCheck } from '../api/ageCheck';
import { useMyAgeCheck } from '../hooks/useMyAgeCheck';
import { useAgeProofTranslation } from '../registerAgeProofTranslations';

import { GuardianLinkForm } from './GuardianLinkForm';
import { OwnProofForm } from './OwnProofForm';
import { ProofBandIntro } from './ProofBandIntro';
import { WhoseIdChoice, type ProofRoute } from './WhoseIdChoice';

/** Where the page goes after a document is sent. */
export const proofSentPath = '/age-check/proof/sent';

/**
 * The card's body when the page can't take proof: a wait, an error or "not needed".
 *
 * @returns the block, or null when the forms can show
 */
function NotReady({
  check,
  loadFailed,
}: {
  check: MyAgeCheck | null | undefined;
  loadFailed: boolean;
}) {
  const { t } = useAgeProofTranslation();
  const { isKnown, userId } = useSession();
  if (!isKnown || (userId !== null && check === undefined && !loadFailed)) {
    return <PagePlaceholder shape="text" isInsidePage />;
  }
  if (loadFailed) return <Notice tone="error">{t('page.loadFailed')}</Notice>;
  return (
    <>
      <p className="m-0 type-body text-ink-muted">{t('page.notNeeded')}</p>
      <Link to="/age-check" className={buttonClassName({ variant: 'secondary' }, 'self-start')}>
        {t('page.backToCheck')}
      </Link>
    </>
  );
}

/**
 * The card with the choice and the chosen form.
 *
 * @returns the card's contents
 */
function ProofCard({
  check,
  route,
  onRoute,
}: {
  check: MyAgeCheck;
  route: ProofRoute;
  onRoute: (route: ProofRoute) => void;
}) {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const navigate = useNavigate();
  const readAgain = () => queryClient.invalidateQueries({ queryKey: myAgeCheckQueryKey(userId) });
  return (
    <>
      <WhoseIdChoice value={route} onChange={onRoute} />
      {route === 'own' ? (
        <OwnProofForm
          onSent={async () => {
            await readAgain();
            await navigate(proofSentPath);
          }}
        />
      ) : (
        <GuardianLinkForm guardian={check.proof?.guardian ?? null} onSent={readAgain} />
      )}
    </>
  );
}

/**
 * The band's left side: the member's own title (H20) or the parent-or-guardian one (H20b).
 *
 * @returns the intro
 */
function ProofPageIntro({ isGuardian }: { isGuardian: boolean }) {
  const { t } = useAgeProofTranslation();
  if (isGuardian) {
    return (
      <ProofBandIntro
        lines={[t('page.guardianTitle1'), t('page.guardianTitle2')]}
        lead={t('page.guardianLead')}
      />
    );
  }
  return <ProofBandIntro lines={[t('page.title1'), t('page.title2')]} lead={t('page.lead')} />;
}

/**
 * Renders the page.
 *
 * @returns the proof-of-age screen
 */
export function AgeProofPage() {
  const { t } = useAgeProofTranslation();
  const { check, loadFailed } = useMyAgeCheck();
  // A link already waiting opens the page on the parent or guardian route.
  const [chosen, setChosen] = useState<ProofRoute | null>(null);
  const route = chosen ?? (check?.proof?.guardian?.status === 'sent' ? 'guardian' : 'own');
  const readyCheck = check?.proof?.canSend === true ? check : null;
  const card = (
    <>
      <div className="flex flex-col gap-2">
        <h2 className="m-0 type-title text-ink-heading">{t('page.heading')}</h2>
        <p className="m-0 type-body text-ink-muted">{t('page.intro')}</p>
      </div>
      {readyCheck === null ? (
        <NotReady check={check} loadFailed={loadFailed} />
      ) : (
        <ProofCard check={readyCheck} route={route} onRoute={setChosen} />
      )}
    </>
  );
  return (
    <>
      <title>{t('page.documentTitle')}</title>
      <JoinBand
        intro={<ProofPageIntro isGuardian={route === 'guardian'} />}
        card={card}
        cardLabel={t('page.heading')}
      />
    </>
  );
}
