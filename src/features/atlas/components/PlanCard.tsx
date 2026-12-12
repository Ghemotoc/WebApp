/**
 * PlanCard: one story's plan on /plan, as a white card on its coloured shelf (board E20, kit
 * `.plan`; NEWLOOK-8a, replacing StoryPlanRow).
 *
 * As drawn: an 80 px cover, then the title in the card-title type, the writer's own writing
 * status in bold with the genre ("Drafting · Mystery"), a meter of the words against the target,
 * a meta line ("9,400 of 30,000 words · 6 chapters out · edited Monday") and the logline. The
 * whole card opens the story's plan on At a glance: the title is the link, and its ::after
 * stretches over the card, so a screen reader hears the title alone and a click anywhere works.
 * Who uses it: PlanShelf. What it calls: StoryCoverArt and DrawnCover for the cover, MetaLine,
 * lib/planRowFacts.ts for the facts, useStoryKindName for the genre's name, timeAgo for "edited …".
 */
import { Link } from 'react-router';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { type MetaFact, MetaLine } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import type { MyStory } from '@/features/writing/api/stories';

import type { StoryPlanSummary } from '../api/storyPlanList';
import { useStoryKindName } from '../hooks/useStoryKindName';
import { atlasEntryAddress } from '../lib/atlasSections';
import { type PlanCardFacts, planCardFacts } from '../lib/planRowFacts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What one card needs. */
export interface PlanCardProps {
  /** The story, from the writer's own list (title, category, genres, cover). */
  story: MyStory;
  /** Its plan's summary, from my_story_plans(). */
  plan: StoryPlanSummary;
  /** The drawn cover to show when there is no uploaded one. */
  cover: DrawnCoverChoice;
}

/** The locale keys that put a count in each unit into words. */
const unitKeys = {
  words: { ofTarget: 'words.count', only: 'home.wordsOnly' },
  poems: { ofTarget: 'words.countPoems', only: 'home.poemsOnly' },
  lines: { ofTarget: 'words.countLines', only: 'home.linesOnly' },
} as const;

/**
 * Puts the words, the published parts and the edit into the meta line's facts.
 *
 * @param facts - the card's facts from planCardFacts
 * @returns the facts in words, in the board's order
 */
function useNumbersLine(facts: PlanCardFacts): MetaFact[] {
  const { t, i18n } = useAtlasTranslation();
  const numbers = new Intl.NumberFormat(i18n.language);
  const line: MetaFact[] = [];
  // Step 1: "31,640 of 40,000 words", or "14,800 words" once finished.
  const { words } = facts;
  // A target in poems or lines says so ("8 of 30 poems", NEWLOOK-8a-2, board E38).
  const unitWord = unitKeys[words.unit];
  line.push({
    text:
      words.kind === 'ofTarget'
        ? t(unitWord.ofTarget, {
            written: numbers.format(words.written),
            target: numbers.format(words.target),
          })
        : t(unitWord.only, { count: words.written, formatted: numbers.format(words.written) }),
  });
  // Step 2: the published parts, or "not published".
  const { published } = facts;
  if (published !== null) {
    line.push({
      text:
        published.kind === 'notPublished'
          ? t('home.notPublished')
          : t(`home.${published.kind}`, { count: published.count }),
    });
  }
  // Step 3: when a plan in progress was last edited.
  if (facts.editedAt !== null) {
    line.push({ text: t('home.edited', { when: timeAgo(facts.editedAt, i18n.language) }) });
  }
  return line;
}

/**
 * The meter of the words against the target (kit `.meter`): a 6 px line, the written share in ink.
 *
 * @param percent - how far towards the target, 0 to 100
 * @returns the meter, as one picture with its share in words
 */
function WordsMeter({ percent }: { percent: number }) {
  const { t } = useAtlasTranslation();
  return (
    <span
      role="img"
      aria-label={t('words.percent', { percent })}
      className="mt-2 mb-1 block h-1.5 overflow-hidden rounded-cover bg-hairline"
    >
      <span
        className="block h-full rounded-cover bg-ink-heading"
        style={{ width: `${percent}%` }}
      />
    </span>
  );
}

/**
 * Renders the card.
 *
 * @returns one list item
 */
export function PlanCard({ story, plan, cover }: PlanCardProps) {
  const { t } = useAtlasTranslation();
  const facts = planCardFacts(plan, story.categorySlug);
  const kindName = useStoryKindName(story);
  const numbersLine = useNumbersLine(facts);
  return (
    <li className="relative grid grid-cols-[80px_minmax(0,1fr)] items-start gap-4 rounded-field bg-paper p-4">
      {/* The cover repeats the title beside it, so it is hidden from screen readers. */}
      <StoryCoverArt
        story={story}
        className="w-20"
        drawn={
          <DrawnCover
            title={story.title}
            choice={cover}
            size="tile"
            isDecorative
            className="w-20"
          />
        }
      />
      <div className="flex min-w-0 flex-col">
        <h3 className="m-0 type-card-title break-words">
          <Link
            to={atlasEntryAddress(story.slug)}
            className="text-ink-heading no-underline after:absolute after:inset-0 after:rounded-field hover:underline"
          >
            {story.title}
          </Link>
        </h3>
        <MetaLine
          facts={[
            { text: t(`writingStatus.${plan.writingStatus}`), kind: 'state' },
            { text: kindName },
          ]}
        />
        {facts.percent !== null && <WordsMeter percent={facts.percent} />}
        <MetaLine facts={numbersLine} />
        {plan.logline !== '' && (
          <p className="m-0 mt-2 type-meta break-words text-ink">{plan.logline}</p>
        )}
      </div>
    </li>
  );
}
