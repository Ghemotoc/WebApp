/**
 * StoryWorldLinks: "From the Story Atlas" on a story's page, one soft card for each part of the plan
 * its writer shares (story S1-E17-33; redrawn to board R8-StoryPage in S1-E20-13; approved by
 * Robert, 31 Dec 2026).
 *
 * Nothing shows while nothing is shared, or for a reader the story's rules keep out (the database
 * answers the same for both). Each card has a small drawing (AtlasCardPicture), the part's name, one
 * line and one quiet button. The line of Characters and Story world names the first three ("Ana,
 * Teo, Mrs Dobre and 6 more"); the other parts say what they hold. The names come from the public
 * plan, so the database has already left out everything the writer keeps private or this reader
 * hasn't reached.
 * The same parts open from inside a chapter through ContentsWorldLinks (S1-E21-05).
 * Who uses it: StoryMainColumn. What it calls: usePublicPlan (get_public_story_plan()) and
 * lib/publicPlanAreas.ts from src/features/atlas, TintCard and AtlasCardPicture.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { TintCard, type CardTint } from '@/components/ui/TintCard';
import type { PlanArea, PublicPlan } from '@/features/atlas/api/publicPlan';
import { usePublicPlan } from '@/features/atlas/hooks/usePublicPlan';
import { areaPaths, readerPlanBase } from '@/features/atlas/lib/publicPlanAreas';

import type { StoryPageData } from '../api/storyPage';
import { namesInArea, NAMES_ON_A_CARD } from '../lib/atlasCardNames';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';

import { AtlasCardPicture } from './AtlasCardPicture';

/** Each part's color: fixed, so a part looks the same in every story. Neighbors always differ. */
const AREA_TINTS: Record<PlanArea, CardTint> = {
  characters: 'pink',
  relationship_map: 'sky',
  family_tree: 'yellow',
  bible: 'lilac',
  timeline: 'pink',
};

/**
 * The line on a card: the first three names and how many more there are, or what the part holds.
 * One name more than three is written out, so the line never says "1 more".
 *
 * @param area - the part of the plan
 * @param names - the names in it; empty for a part without names
 * @returns the words
 */
function useCardLine(area: PlanArea, names: string[]): string {
  const { t, i18n } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  if (names.length === 0) return t(`storyPage.world.areaNotes.${area}`);
  const isShort = names.length <= NAMES_ON_A_CARD + 1;
  const shown = isShort ? names : names.slice(0, NAMES_ON_A_CARD);
  const value = new Intl.NumberFormat(i18n.language).format(names.length - shown.length);
  const parts = isShort ? shown : [...shown, pageText('atlas.more', { value })];
  return new Intl.ListFormat(i18n.language, { style: 'long', type: 'conjunction' }).format(parts);
}

/**
 * One part of the plan as a card.
 *
 * @returns the card
 */
function AtlasCard({ plan, area }: { plan: PublicPlan; area: PlanArea }) {
  const { t } = useTranslation('reading');
  const { t: pageText } = useStoryPageTranslation();
  const line = useCardLine(area, namesInArea(plan, area));
  return (
    <TintCard
      tint={AREA_TINTS[area]}
      picture={<AtlasCardPicture plan={plan} area={area} />}
      title={t(`storyPage.world.areas.${area}`)}
      line={line}
      action={
        <Link
          to={`${readerPlanBase(plan.storySlug)}/${areaPaths[area]}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {pageText(`atlas.open.${area}`)}
        </Link>
      }
      className="w-full"
    />
  );
}

/**
 * Renders the section, or nothing.
 *
 * @param props.story - the story the page shows
 * @returns the section, or null while nothing is shared
 */
export function StoryWorldLinks({ story }: { story: StoryPageData }) {
  const { t: pageText } = useStoryPageTranslation();
  const { plan } = usePublicPlan(story.slug);
  if (!plan || plan.areas.length === 0) return null;
  return (
    <section aria-labelledby="story-world-heading" className="flex flex-col gap-4">
      <div className="flex flex-col gap-1">
        <h2 id="story-world-heading" className="m-0 type-h2 text-ink-heading">
          {pageText('atlas.heading')}
        </h2>
        <p className="m-0 type-body wrap-anywhere text-ink">
          {pageText('atlas.line', { name: story.writer.displayName })}
        </p>
      </div>
      {/* As many to a row as fit at 240 px; a card alone in the last row takes its whole width. */}
      <ul className="m-0 flex list-none flex-wrap gap-4 p-0">
        {plan.areas.map((area) => (
          <li key={area} className="flex min-w-0 flex-[1_1_240px]">
            <AtlasCard plan={plan} area={area} />
          </li>
        ))}
      </ul>
    </section>
  );
}
