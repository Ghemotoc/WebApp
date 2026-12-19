/**
 * MissionValuesBlock: "Mission, vision and values" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 15:36 UTC): the mission on sky and the vision on lilac side by side, then
 * three value cards, each with a credited photo fading into the Isabelline card behind its words.
 * The photos are decoration (the words carry the meaning), so they have no alt text; each credit
 * sits under its card's words.
 * Who draws it: AboutBlockView. What it calls: parseValues() and AboutSectionHeading.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { parseValues } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutSectionHeading } from './AboutSectionHeading';

/** Where each photo's subject sits, so the crop keeps it (the board's background positions). */
const photoPositions: Record<string, string> = {
  notebook: 'center',
  journal: '60% 70%',
  road: 'center 60%',
};

/**
 * One of the two big statements.
 *
 * @returns the box
 */
function Statement({ label, words, tint }: { label: string; words: string; tint: string }) {
  return (
    <div className={`flex flex-col gap-3 rounded-card p-6 text-on-card sm:p-10 ${tint}`}>
      <p className="m-0 type-label font-semibold text-link">{label}</p>
      <p className="m-0 font-heading type-subheading text-ink-heading sm:type-h2">{words}</p>
    </div>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function MissionValuesBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const words = (field: string) => wordsOf(block, language, field);
  return (
    <section className="flex flex-col gap-6">
      <AboutSectionHeading heading={words('heading')} />
      <div className="mt-4 grid gap-6 lg:grid-cols-2">
        <Statement label={words('mission_label')} words={words('mission')} tint="bg-card-sky" />
        <Statement label={words('vision_label')} words={words('vision')} tint="bg-card-lilac" />
      </div>
      <ul className="m-0 grid list-none gap-6 p-0 lg:grid-cols-3">
        {parseValues(words('values')).map((value) => (
          <li key={value.title} className="box-surface flex flex-col overflow-hidden rounded-card">
            {/* The photo fades into the card at its foot, as the board draws it. */}
            <div
              aria-hidden="true"
              className="relative h-60 bg-cover after:absolute after:inset-0 after:bg-linear-to-b after:from-transparent after:from-35% after:to-(--surface-box)"
              style={{
                backgroundImage: `url(/about/${value.photo}.webp)`,
                backgroundPosition: photoPositions[value.photo],
              }}
            />
            <div className="flex flex-col gap-2 p-6">
              <h3 className="m-0 type-heading text-ink-heading">{value.title}</h3>
              <p className="m-0 type-long text-ink">{value.words}</p>
              {value.credit !== '' && (
                <p className="m-0 mt-1 type-kicker text-ink-muted">{value.credit}</p>
              )}
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
