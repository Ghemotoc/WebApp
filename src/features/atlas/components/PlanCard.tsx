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
 * lib/planRowFacts.ts for the facts, useGenres for the genre's name, timeAgo for "edited …".
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { type MetaFact, MetaLine } from '@/components/ui/MetaLine';
import { timeAgo } from '@/features/comments/lib/timeAgo';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { genreName } from '@/features/writing/api/genres';
import type { MyStory } from '@/features/writing/api/stories';
import { useGenres } from '@/features/writing/hooks/useGenres';

import type { StoryPlanSummary } from '../api/storyPlanList';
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

/**
 * The kind of story in one word: its first genre, or its category when it has none ("Poetry",
 * "Essays"), as the board's "Drafting · Mystery" line names it.
 *
 * @returns the name in the interface language
 */
function useKindName(story: MyStory): string {
  const { i18n } = useTranslation();
  const { t: tWriting } = useTranslation('writing');
  const { genres } = useGenres();
  const firstGenre = genres.find((genre) => genre.slug === story.genreSlugs[0]);
  if (firstGenre !== undefined) return genreName(firstGenre, i18n.language);
  return tWriting(`categories.${story.categorySlug}`, { defaultValue: story.categorySlug });
}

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
  line.push({
    text:
      words.kind === 'ofTarget'
        ? t('words.count', {
            written: numbers.format(words.written),
            target: numbers.format(words.target),
          })
        : t('home.wordsOnly', { count: words.written, formatted: numbers.format(words.written) }),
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
  const kindName = useKindName(story);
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
