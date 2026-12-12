/**
 * PlanCardsBlock: the Plans page's cards, Free, Pro and Premium side by side (bundle PLANS-1,
 * board A10b of the website new look, canvas V61, V67 and V68).
 *
 * Board rules: each card's title is the plan's name and its state ("Coming soon") sits on its own
 * line under it; Pro and Premium open with "Everything in Free, plus:" and "Everything in Pro,
 * plus:"; the last card (Premium) is lilac with a plum edge (kit .plcard.on). No prices and no Buy
 * buttons (Robert, 12 Dec 2026). The words come from the CMS block (CLAUDE.md rule 4).
 * Who shows it: LandingBlockView, for a block of kind plan_cards.
 * What it calls: parsePlanCards (lib/planBlocks.ts) and CheckIcon.
 */
import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { parsePlanCards, type PlanCard } from '../lib/planBlocks';

/** What the block needs: the block and the language the visitor reads. */
interface PlanCardsBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * One card: the name, the state, the opening line and the list with a tick before each line.
 *
 * @returns the list item
 */
function PlanCardItem({ card, isHighlighted }: { card: PlanCard; isHighlighted: boolean }) {
  return (
    <li
      className={cn(
        'flex min-w-0 flex-col gap-4 rounded-card p-8',
        // Board A10b: the last card lilac with a plum edge, the others the box surface.
        isHighlighted ? 'border-2 border-chip-on bg-hero' : 'box-surface border',
      )}
    >
      <div className="flex flex-col gap-1">
        <h3 className="m-0 type-heading text-ink-heading wrap-anywhere">{card.name}</h3>
        {card.state !== '' && (
          <p className="m-0 type-meta font-semibold text-ink-muted">{card.state}</p>
        )}
      </div>
      {card.opening !== '' && (
        <p className="m-0 type-label font-semibold text-ink-heading">{card.opening}</p>
      )}
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {card.lines.map((line, position) => (
          <li key={`${String(position)}-${line}`} className="flex items-start gap-3 type-body">
            {/* The tick is decoration: the line itself says what the plan gives. */}
            <span className="mt-1 inline-flex shrink-0 text-chip-on">
              <CheckIcon size={16} />
            </span>
            <span className="min-w-0 wrap-anywhere">{line}</span>
          </li>
        ))}
      </ul>
    </li>
  );
}

/**
 * Renders the heading and the cards.
 *
 * @returns the section
 */
export function PlanCardsBlock({ block, language }: PlanCardsBlockProps) {
  const cards = parsePlanCards(wordsOf(block, language, 'plans'));
  return (
    <section className="flex flex-col gap-8">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      {/* One card a row on phones; side by side from 768 px (board A10b draws three across). */}
      <ul className="m-0 grid list-none gap-6 p-0 md:grid-cols-[repeat(auto-fit,minmax(200px,1fr))]">
        {cards.map((card, position) => (
          <PlanCardItem
            key={`${String(position)}-${card.name}`}
            card={card}
            isHighlighted={position === cards.length - 1}
          />
        ))}
      </ul>
    </section>
  );
}
