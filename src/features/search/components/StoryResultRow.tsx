/**
 * StoryResultRow: one story a search found, as a row (bundle CALM-7c; user story 1.8; since
 * NEWLOOK-4c board A08 of the website new look): a 96 px cover, the title in the heading type
 * with the searched words marked, one meta line (the pen name, the genre, the reads and the
 * chapters), one bold line for its state ("Completed today", "Ongoing", or "Updated last week"
 * for a story still being written with no new chapter this week), then the blurb, its matches
 * marked too.
 *
 * The title's link covers the whole row, so the row opens the story page and is one stop for the
 * keyboard. A classic writer with a page gets a second link, on the name (S1-E5-17). The cover is
 * decorative because the title sits right beside it as text (DoD covers).
 * Who uses it: StoryRows (SearchStoriesTab). What it calls: StoryCoverArt and DrawnCover for the
 * cover, MarkedText for the matches and Intl.RelativeTimeFormat for the day words.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { authorPagePath } from '@/features/authors/lib/authorAddress';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import { hasSome } from '@/lib/publicCounts';

import { useSearchTranslation } from '../registerSearchTranslations';

import { MarkedText } from './MarkedText';

/** A day in milliseconds, for the day words. */
const dayLength = 24 * 60 * 60 * 1000;

/** An ongoing story with a chapter in the last week counts as "Ongoing" (builder's reading). */
const recentDays = 7;

/**
 * How long ago a moment was, in the words board A08 uses: "today", "yesterday", "3 days ago",
 * "last week", "2 months ago".
 *
 * @param moment - the moment, as an ISO date
 * @param language - the interface language
 * @returns the words, and the whole days since the moment
 */
function dayWords(moment: string, language: string): { words: string; days: number } {
  const days = Math.max(0, Math.floor((Date.now() - new Date(moment).getTime()) / dayLength));
  const format = new Intl.RelativeTimeFormat(language, { numeric: 'auto' });
  // Step by step from days to weeks to months, so a long gap reads as a few words.
  if (days < 7) return { words: format.format(-days, 'day'), days };
  if (days < 31) return { words: format.format(-Math.floor(days / 7), 'week'), days };
  if (days < 365) return { words: format.format(-Math.floor(days / 30), 'month'), days };
  return { words: format.format(-Math.floor(days / 365), 'year'), days };
}

/**
 * The bold state line: "Completed today", "Ongoing" or "Updated last week".
 *
 * @param story - the story
 * @param t - the search translation
 * @param language - the interface language
 * @returns the line
 */
function stateLine(
  story: ListedStory,
  t: ReturnType<typeof useSearchTranslation>['t'],
  language: string,
): string {
  const lastOut = story.lastChapterPublishedAt;
  if (lastOut === null) return t(`results.state.${story.completionStatus}`);
  const since = dayWords(lastOut, language);
  if (story.completionStatus === 'completed') {
    return t('results.state.completedWhen', { when: since.words });
  }
  if (since.days < recentDays) return t('results.state.ongoing');
  return t('results.state.updatedWhen', { when: since.words });
}

/**
 * The meta line: the pen name, the genre, the reads and the chapters (board A08: "inkwolf ·
 * Mystery · 18k reads · 15 chapters").
 *
 * @param story - the story
 * @param t - the search translation
 * @param tWriting - the writing namespace, where the genre words live
 * @param language - the interface language, for the short number
 * @returns the facts, in reading order
 */
function storyFacts(
  story: ListedStory,
  t: ReturnType<typeof useSearchTranslation>['t'],
  tWriting: TFunction<'writing'>,
  language: string,
): MetaFact[] {
  // A classic writer's name leads to the writer's page, when there is one (S1-E5-17).
  const authorSlug = story.classicAuthorSlug ?? null;
  const facts: MetaFact[] = [
    {
      text: story.writer.displayName,
      to: authorSlug === null ? undefined : authorPagePath(authorSlug),
    },
  ];
  facts.push({
    text: tWriting(`categories.${story.categorySlug}`, { defaultValue: story.categorySlug }),
  });
  // "18K" rather than "18,000", as the story page shows it; shown from the first read on
  // (S1-E20-02).
  if (hasSome(story.reads)) {
    const shortNumber = new Intl.NumberFormat(language, { notation: 'compact' });
    facts.push({
      text: t('results.reads', { count: story.reads, value: shortNumber.format(story.reads) }),
    });
  }
  facts.push({ text: t('results.chapters', { count: story.chapterCount }) });
  return facts;
}

/** What a row needs. */
export interface StoryResultRowProps {
  /** The story. */
  story: ListedStory;
  /** The automatic cover this list gives it. */
  cover: DrawnCoverChoice;
  /** What the reader searched for, marked in the title and the blurb. */
  term: string;
}

/**
 * Renders the row.
 *
 * @param props.story - the story
 * @param props.cover - the automatic cover this list gives it
 * @param props.term - the search term
 * @returns one list item
 */
export function StoryResultRow({ story, cover, term }: StoryResultRowProps) {
  const { t, i18n } = useSearchTranslation();
  const { t: tWriting } = useTranslation('writing');
  return (
    <li className="border-b border-border">
      <div className="relative flex items-start gap-6 py-5 text-ink-muted hover:bg-tint">
        <StoryCoverArt
          story={story}
          className="w-24 shrink-0"
          drawn={
            <DrawnCover
              title={story.title}
              choice={cover}
              size="card"
              isDecorative
              className="w-24 shrink-0"
            />
          }
        />
        <span className="flex min-w-0 flex-1 flex-col gap-1">
          <Link
            to={`/s/${story.slug}`}
            className="type-subheading break-words text-ink-heading no-underline after:absolute after:inset-0 after:content-['']"
          >
            <MarkedText text={story.title} term={term} />
          </Link>
          <MetaLine facts={storyFacts(story, t, tWriting, i18n.language)} />
          <span className="mt-1 type-meta font-semibold text-ink-heading">
            {stateLine(story, t, i18n.language)}
          </span>
          {story.blurb !== '' && (
            <span className="mt-1 line-clamp-2 max-w-[66ch] type-body break-words text-ink">
              <MarkedText text={story.blurb} term={term} />
            </span>
          )}
        </span>
      </div>
    </li>
  );
}
