/**
 * WhoCanReadCard: the choice a writer makes when publishing, drawn as the editor shows it (Public,
 * Unlisted or Private, the first one picked), in the white card of a page's opening (S1-E20-22,
 * Where to post).
 *
 * It is a picture, not a control: one image for screen readers, named by the description staff
 * write (showcase_alt), so nobody tries to press a choice that does nothing. Its words come from
 * the hero's showcase fields: the title, one choice a line and what the picked one means.
 * Who shows it: LandingHero, inside SideCardHero. What it calls: wordsOf and planLines.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { planLines } from '../../lib/planBlocks';

/**
 * Renders the card.
 *
 * @returns the picture
 */
export function WhoCanReadCard({
  hero,
  language,
}: {
  hero: LandingBlock;
  language: LandingLanguage;
}) {
  const choices = planLines(wordsOf(hero, language, 'showcase_lines'));
  return (
    <div
      role="img"
      aria-label={wordsOf(hero, language, 'showcase_alt')}
      data-showcase="who_can_read"
      className="flex min-w-0 flex-col gap-4 rounded-card bg-(--surface-box-inner) p-5 sm:p-8"
    >
      <span className="font-heading type-subheading text-ink-heading">
        {wordsOf(hero, language, 'showcase_title')}
      </span>
      <span className="flex flex-wrap gap-2">
        {choices.map((choice, place) => (
          <span
            key={choice}
            className={cn(
              'inline-flex min-h-9 items-center gap-1 rounded-field border px-3 type-meta font-semibold',
              place === 0
                ? 'border-transparent bg-(--chip-on) text-(--chip-on-text)'
                : 'border-control-border text-ink-heading',
            )}
          >
            {place === 0 && <CheckIcon />}
            {choice}
          </span>
        ))}
      </span>
      <span className="type-body text-ink">{wordsOf(hero, language, 'showcase_text')}</span>
    </div>
  );
}
