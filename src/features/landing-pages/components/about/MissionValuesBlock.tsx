/**
 * MissionValuesBlock: "Mission, vision and values" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 15:36 UTC): the mission on sky and the vision on light green side by side,
 * then three value cards. Each card is a credited photo with the words in white on it (ABOUT-5;
 * Robert, 22 Dec 2026, 20:26 UTC), on a fade in its own brand colour: raspberry, violet, blue
 * (20:41 UTC; the about-value-fade rule in AboutMotionStyles). The three cards share their row
 * lines (subgrid), so titles, words and credits line up whatever their length.
 * The photos are decoration (the words carry the meaning), so they have no alt text; each credit
 * sits under its card's words.
 * Who draws it: AboutBlockView. What it calls: parseValues() and AboutSectionHeading.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { parseValues, type AboutValue } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutMotionStyles } from './AboutMotionStyles';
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
      <p className="m-0 type-label font-semibold text-ink-heading">{label}</p>
      <p className="m-0 font-heading type-subheading text-ink-heading sm:type-h2">{words}</p>
    </div>
  );
}

/** The fades behind the values' words, in the page's order (ABOUT-5c). */
const valueFades = ['raspberry', 'violet', 'blue'] as const;

/**
 * One value: its photo filling the card, the fade over it and the words in white at its foot.
 *
 * @param props.value - the value's title, words, photo and credit
 * @param props.position - its place, which picks its fade
 * @returns the list item
 */
function ValueCard({ value, position }: { value: AboutValue; position: number }) {
  return (
    <li className="relative grid min-h-[380px] grid-rows-[minmax(130px,1fr)_auto_auto_auto] overflow-hidden rounded-card text-on-footer lg:row-span-4 lg:min-h-[440px] lg:grid-rows-subgrid lg:gap-y-0">
      <div
        aria-hidden="true"
        data-value-fade={valueFades[position % valueFades.length]}
        className="about-value-fade absolute inset-0 bg-cover"
        style={{
          backgroundImage: `url(/about/${value.photo}.webp)`,
          backgroundPosition: photoPositions[value.photo],
        }}
      />
      <h3 className="relative row-start-2 m-0 px-6 type-heading text-on-footer wrap-anywhere">
        {value.title}
      </h3>
      <p className="relative row-start-3 m-0 px-6 pt-2 type-long">{value.words}</p>
      {/* type-meta brings its own grey; on the photo every word is white. */}
      <p className="relative row-start-4 m-0 self-end px-6 pt-4 pb-6 type-meta text-on-footer">
        {value.credit}
      </p>
    </li>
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
      <AboutMotionStyles />
      <AboutSectionHeading heading={words('heading')} />
      <div className="mt-4 grid gap-6 lg:grid-cols-2">
        <Statement label={words('mission_label')} words={words('mission')} tint="bg-card-sky" />
        <Statement label={words('vision_label')} words={words('vision')} tint="bg-card-green" />
      </div>
      <ul className="m-0 grid list-none gap-6 p-0 lg:grid-cols-3 lg:grid-rows-[minmax(150px,1fr)_auto_auto_auto]">
        {parseValues(words('values')).map((value, position) => (
          <ValueCard key={value.title} value={value} position={position} />
        ))}
      </ul>
    </section>
  );
}
