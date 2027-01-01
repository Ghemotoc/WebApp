/**
 * FilledCardBlock: a card with a name and rows already filled in, such as the page a writer keeps for
 * one character (story S1-E11-126; boards A13n-Guide and A13n-GuideBlocks).
 *
 * Short rows stand two by two from 768 px and the last of an odd number takes the full width; when one
 * row is long or holds a list, each takes the full width with its label beside it
 * (guideBlockLayout.ts).
 * Who shows it: GuideBlockView. What it calls: GuideWords.
 */
import { withBrand } from '@/features/website/lib/brandText';
import { cn } from '@/lib/utils';
import type { GuideBlock } from '@/schemas/guideBlocks';

import { areRowsInPairs, type GuideCardRow } from '../../lib/guideBlockLayout';
import { useGuidePageTranslation } from '../../registerGuidePageTranslations';
import { GuideWords } from './GuideWords';

/** One row: its label, its text and the chapter it comes from. */
function CardRow(props: { row: GuideCardRow; language: string; isInPairs: boolean }) {
  const { t } = useGuidePageTranslation();
  const { row, language, isInPairs } = props;
  const chapter = (row.chapter ?? '').trim();
  return (
    <div
      className={cn(
        // Each row draws the line above it, and the first of a pair the line between the two.
        'flex flex-col gap-1 border-t border-border bg-surface-inner px-5 py-4 md:px-6',
        isInPairs
          ? 'md:odd:border-e md:last:odd:col-span-2 md:last:odd:border-e-0'
          : 'md:flex-row md:gap-4',
      )}
    >
      <dt
        className={cn(
          'type-body font-semibold wrap-anywhere text-ink-heading',
          !isInPairs && 'md:w-[200px] md:shrink-0',
        )}
      >
        {withBrand(row.label)}
      </dt>
      <dd className="m-0 flex min-w-0 flex-col gap-1">
        <GuideWords markdown={row.text} language={language} look="plain" />
        {chapter !== '' && (
          <p className="m-0 type-meta font-semibold">{t('guidePage.chapter', { chapter })}</p>
        )}
      </dd>
    </div>
  );
}

/**
 * Renders the card.
 *
 * @param props.block - the name, the line under it and the rows
 * @param props.language - the guide's language
 * @returns the card
 */
export function FilledCardBlock(props: {
  block: Extract<GuideBlock, { type: 'filledCard' }>;
  language: string;
}) {
  const { block, language } = props;
  const isInPairs = areRowsInPairs(block.rows);
  const line = (block.line ?? '').trim();
  return (
    <div className="overflow-clip rounded-card border border-border">
      <div className="flex flex-col gap-2 bg-hero px-5 py-5 md:px-6">
        <h3 className="m-0 type-subheading wrap-anywhere text-ink-heading">
          {withBrand(block.name)}
        </h3>
        {line !== '' && <GuideWords markdown={line} language={language} look="plain" />}
      </div>
      <dl className={cn('m-0 grid grid-cols-1', isInPairs && 'md:grid-cols-2')}>
        {block.rows.map((row, index) => (
          <CardRow
            key={`${index}-${row.label}`}
            row={row}
            language={language}
            isInPairs={isInPairs}
          />
        ))}
      </dl>
    </div>
  );
}
