/**
 * IconTilesBlock: "Our promises" on the About us page (ABOUT-3, board v5.8): up to four promises,
 * each a 32 px line icon on a 64 px tile in the card tints, a title and a few words.
 * Who draws it: AboutBlockView. What it calls: parseIconTiles(), AboutIcon and AboutSectionHeading.
 */
import { AboutIcon } from '@/components/icons/AboutIcon';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { parseIconTiles } from '../../lib/aboutLines';
import { aboutTintOf } from '../../lib/aboutTints';
import { wordsOf } from '../../lib/blocks';

import { AboutSectionHeading } from './AboutSectionHeading';

/**
 * Renders the section.
 *
 * @returns the section
 */
export function IconTilesBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <section className="flex flex-col">
      <AboutSectionHeading heading={wordsOf(block, language, 'heading')} />
      <ul className="m-0 mt-10 grid list-none gap-6 p-0 min-[600px]:grid-cols-2 lg:grid-cols-4">
        {parseIconTiles(wordsOf(block, language, 'tiles')).map((tile, position) => (
          <li key={tile.title} className="flex flex-col gap-3">
            <span
              className={`flex size-16 items-center justify-center rounded-card text-on-card ${aboutTintOf(position)}`}
            >
              <AboutIcon name={tile.icon} size={32} />
            </span>
            <h3 className="m-0 type-subheading text-ink-heading">{tile.title}</h3>
            <p className="m-0 type-body text-ink-muted">{tile.words}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}
