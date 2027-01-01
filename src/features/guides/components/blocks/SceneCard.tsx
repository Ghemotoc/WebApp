/**
 * SceneCard: one card of the scenes block (story S1-E11-126; boards A13n-Guide and A13n-GuideBlocks).
 *
 * Two looks. Scenes that stand beside each other are cards of story paper: a title, a fine line, the
 * scene and its source. When a card of the block explains something around its scene (a line before it,
 * a crossed-out line or points in time), all of its cards are plain boxes with the scene on a piece of
 * story paper inside. A crossed-out line starts with the hidden word "Slip" for screen readers.
 * Who shows it: ScenesBlock. What it calls: GuideWords and LineInTime.
 */
import type { NumberedPhrase } from '@/features/website/lib/markPhrases';
import { withBrand } from '@/features/website/lib/brandText';

import type { GuideSceneCard } from '../../lib/guideBlockLayout';
import { useGuidePageTranslation } from '../../registerGuidePageTranslations';
import { GuideWords } from './GuideWords';
import { LineInTime } from './LineInTime';

/** What a card needs. */
interface SceneCardProps {
  card: GuideSceneCard;
  language: string;
  /** The phrases to mark; empty while the answers are closed. */
  phrases: readonly NumberedPhrase[];
}

/** The book and chapter a scene comes from. */
function SceneSource({ card, language }: Pick<SceneCardProps, 'card' | 'language'>) {
  if (!card.source) return null;
  return <GuideWords markdown={card.source} language={language} look="source" />;
}

/**
 * A scene on its own paper.
 *
 * @param props.card - the card
 * @param props.language - the guide's language
 * @param props.phrases - what to mark
 * @returns the card
 */
export function PaperSceneCard({ card, language, phrases }: SceneCardProps) {
  return (
    <div className="flex h-full min-w-0 flex-col gap-4 rounded-card border border-border bg-guide-paper p-5 md:p-6">
      <h3 className="m-0 border-b border-border pb-3 type-card-title wrap-anywhere text-ink-heading">
        {withBrand(card.title)}
      </h3>
      <GuideWords markdown={card.scene} language={language} look="story" phrases={phrases} />
      <SceneSource card={card} language={language} />
    </div>
  );
}

/**
 * A scene with what explains it.
 *
 * @param props.card - the card
 * @param props.language - the guide's language
 * @param props.phrases - what to mark
 * @returns the card
 */
export function ExplainedSceneCard({ card, language, phrases }: SceneCardProps) {
  const { t } = useGuidePageTranslation();
  const paper = 'rounded-field bg-guide-paper p-4 md:px-5';
  const points = card.timePoints ?? [];
  return (
    <div className="flex h-full min-w-0 flex-col gap-4 rounded-card bg-surface p-5 md:p-6">
      <h3 className="m-0 type-subheading wrap-anywhere text-ink-heading">
        {withBrand(card.title)}
      </h3>
      {points.length > 0 && <LineInTime points={points} language={language} isNarrow />}
      {card.crossedOutLine && (
        <div className={paper}>
          <del className="text-ink-muted">
            <span className="sr-only">{`${t('guidePage.slip')}: `}</span>
            <GuideWords markdown={card.crossedOutLine} language={language} look="story" />
          </del>
        </div>
      )}
      {card.lineBefore && (
        <GuideWords markdown={card.lineBefore} language={language} look="plain" />
      )}
      <div className={paper}>
        <GuideWords markdown={card.scene} language={language} look="story" phrases={phrases} />
      </div>
      <SceneSource card={card} language={language} />
    </div>
  );
}
