/**
 * SuggestionShelf: one suggestion row with "Why am I seeing this?" (story S1-E15-06, bundle
 * ANALYTICS-1c; criterion 4).
 *
 * The row is the shared Shelf (one scrolling line, at most 20 stories, CLAUDE.md rule 20; the
 * database sends at most 20, so there is never a "View more" card), with the story cards every
 * shelf uses. Above the row, "Why am I seeing this?" opens one sentence in place saying where the
 * row comes from, like "Why this ad?" (S1-E12-01). An empty row draws nothing.
 * "Because you read" on Home and Read (boards A01 and A04 of the website new look, NEWLOOK-4)
 * draws the reason as one quiet line under the row instead, with an info icon ("Why this row? …"),
 * and its cards carry the writer alone, with no pills, as the boards draw them. The sentence stays
 * the true one (at least 5 readers finished both): the boards' "follows the genres and tags" is
 * not how the row is made (docs/board-fixes.md).
 * Who uses it: StorySuggestions and BecauseYouReadShelf. What it calls: Shelf, ListedStoryCard.
 */
import { useId, useState } from 'react';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { Shelf } from '@/components/ui/Shelf';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { ListedStoryCard } from '@/features/discovery/components/ListedStoryCard';
import { useDiscoveryTranslation } from '@/features/discovery/registerDiscoveryTranslations';

/** What a row needs. */
export interface SuggestionShelfProps {
  title: string;
  /** The one sentence behind "Why am I seeing this?". */
  why: string;
  stories: ListedStory[];
  /** The section's id, for tests and links ("more-by-writer"). */
  anchorId: string;
  /**
   * 'toggle' (the default): "Why am I seeing this?" above the row opens the sentence. 'line':
   * the sentence always shows under the row, after "Why this row?" (boards A01 and A04).
   */
  whyStyle?: 'toggle' | 'line';
}

/**
 * The always-shown reason under the row (kit `.why-line`: an info icon, then the words, 16 px
 * below the covers in the meta type; the board's 14 px rounds to the 16 px step).
 *
 * @param props.why - the sentence
 * @returns the line
 */
function WhyLine({ why }: { why: string }) {
  const { t } = useDiscoveryTranslation();
  return (
    <p className="m-0 flex max-w-none items-start gap-2 type-meta text-ink-muted">
      <ActionIcon name="info" size={16} className="mt-px shrink-0" />
      <span>
        {t('suggestions.whyRow')} {why}
      </span>
    </p>
  );
}

/**
 * "Why am I seeing this?" and its sentence, which opens and closes in place.
 *
 * @param props.why - the sentence
 * @returns the button and, when open, the sentence
 */
function WhyThisRow({ why }: { why: string }) {
  const { t } = useDiscoveryTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const sentenceId = useId();
  return (
    <div className="flex flex-col gap-1">
      <button
        type="button"
        aria-expanded={isOpen}
        aria-controls={sentenceId}
        onClick={() => setIsOpen((open) => !open)}
        className="inline-flex min-h-11 items-center self-start border-0 bg-transparent p-0 type-body font-semibold text-link"
      >
        {t('suggestions.why')}
      </button>
      <p
        id={sentenceId}
        hidden={!isOpen}
        className="m-0 max-w-[60ch] rounded-field border border-border bg-surface px-4 py-3 type-body leading-relaxed text-ink"
      >
        {why}
      </p>
    </div>
  );
}

/**
 * Renders the row, or nothing when it has no stories.
 *
 * @returns the shelf section or null
 */
export function SuggestionShelf({
  title,
  why,
  stories,
  anchorId,
  whyStyle = 'toggle',
}: SuggestionShelfProps) {
  // Step 1: an empty row isn't drawn, so a page never shows a row with nothing in it.
  if (stories.length === 0) return null;
  // Step 2: the cards, with the cover designs spread along the row as on every shelf.
  const covers = designsForRow(stories);
  return (
    <Shelf
      title={title}
      anchorId={anchorId}
      toolbar={whyStyle === 'line' ? <WhyLine why={why} /> : <WhyThisRow why={why} />}
      toolbarPlacement={whyStyle === 'line' ? 'below' : 'above'}
      items={stories.map((story, index) => ({
        key: story.slug,
        content: (
          <ListedStoryCard
            story={story}
            cover={covers[index] ?? resolveCoverChoice(story)}
            {...(whyStyle === 'line'
              ? { metaLine: story.writer.displayName, pillSet: 'none' as const }
              : {})}
          />
        ),
      }))}
    />
  );
}
