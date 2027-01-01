/**
 * ThreeCardsSection: the three kinds of card and their states on /design (story S1-E20-08a), so a
 * builder can pick one and compare it with board R6-Cards.
 * Who uses it: DesignPage. What it calls: BoxCard, TintCardRow, LinkRows, CardLoading, CardEmpty
 * and CardFailed.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { BoxCard } from '@/components/ui/BoxCard';
import { Button } from '@/components/ui/Button';
import { CardEmpty } from '@/components/ui/CardEmpty';
import { CardFailed } from '@/components/ui/CardFailed';
import { CardLoading } from '@/components/ui/CardLoading';
import { LinkRows } from '@/components/ui/LinkRows';
import { TintCardRow } from '@/components/ui/TintCardRow';

import { DesignSection } from './DesignSection';

/** How long the failed card's button spins when it is pressed here, in milliseconds. */
const sampleTryAgainMs = 1000;

/**
 * The three kinds, as the board fills them.
 *
 * @returns the Box and the Row side by side, and a row of Tints
 */
function CardKinds() {
  const { t } = useTranslation('design');
  const guideButton = <Button variant="secondary">{t('threeCards.tintAction')}</Button>;
  const tint = {
    title: t('threeCards.tintTitle'),
    fact: t('threeCards.tintFact'),
    line: t('threeCards.tintLine'),
    action: guideButton,
  };
  return (
    <>
      <div className="grid gap-6 md:grid-cols-2">
        <BoxCard
          title={t('threeCards.boxTitle')}
          headingLevel={3}
          action={<Button variant="text">{t('threeCards.boxAction')}</Button>}
        >
          <p className="m-0">{t('threeCards.boxText')}</p>
        </BoxCard>
        <LinkRows
          rows={[
            { to: '/design?row=1', label: t('threeCards.rowOne') },
            { to: '/design?row=2', label: t('threeCards.rowTwo') },
            { to: '/design?row=3', label: t('threeCards.rowThree') },
          ]}
        />
      </div>
      <TintCardRow
        cards={[
          { id: 'first', ...tint },
          { id: 'second', ...tint },
          { id: 'third', ...tint },
        ]}
      />
    </>
  );
}

/**
 * The states: waiting, empty and not loaded.
 *
 * @returns the states side by side
 */
function CardStates() {
  const { t } = useTranslation('design');
  const [isTryingAgain, setIsTryingAgain] = useState(false);
  /** Spins the button for a second, as a real second read would. */
  function tryAgain() {
    setIsTryingAgain(true);
    window.setTimeout(() => setIsTryingAgain(false), sampleTryAgainMs);
  }
  return (
    <div className="grid items-start gap-6 md:grid-cols-2">
      <CardLoading />
      <CardLoading kind="rows" />
      <CardEmpty
        title={t('threeCards.emptyTitle')}
        sentence={t('threeCards.emptySentence')}
        action={<Button variant="secondary">{t('threeCards.emptyAction')}</Button>}
        headingLevel={3}
      />
      <CardFailed onTryAgain={tryAgain} isTryingAgain={isTryingAgain} headingLevel={3} />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function ThreeCardsSection() {
  const { t } = useTranslation('design');
  return (
    <DesignSection id="three-cards" title={t('sections.threeCards')}>
      <CardKinds />
      <CardStates />
    </DesignSection>
  );
}
