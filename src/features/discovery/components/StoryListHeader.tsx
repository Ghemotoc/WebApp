/**
 * StoryListHeader: the top of a story list page: breadcrumb, title and one line naming the list
 * with "24 stories" (story S1-E5-09; board 3.10; user story 1.5, board A05-ReadList, which drops
 * the eyebrow above the title).
 *
 * Every list, a genre page included, has its breadcrumb and a large title on the page (board A06,
 * user story 1.6; until then a genre page always opened in a deep band of its colour). An admin
 * can still choose a band colour for a genre or a tag page in Staff › Website › Genre and tag
 * pages (bundle G12b; useListPageBackground); the breadcrumb, title and line then sit inside it
 * in white (the genre-band utility in index.css). The count is announced politely when a filter
 * changes it. On a genre or tag page the Follow button and the tag links follow (TopicFollowBar;
 * BOOKS-A06, BOOKS-A09). A sponsored category says "Sponsored by" under its heading (bundle SPONSORS-b3;
 * S1-E12-02 criterion 3), with or without a band.
 * Under the title, the lead (board A05, NEWLOOK-4b): the list's own sentence, or the line staff
 * wrote for the genre or tag (useListPageLine; BOOKS-A06, BOOKS-A09), then "4,812 stories." (the
 * rating rule moved to "Hidden by age" in the filters, canvas Version 41). The breadcrumb is board A05's: muted 13 px words
 * with a chevron.
 * Who uses it: StoryListPage. What it calls: useListPageBackground, useListPageLine,
 * TopicFollowBar and SponsoredByLine.
 */
import { Link } from 'react-router';

import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { SponsoredByLine } from '@/features/ads/components/SponsoredByLine';
import { cn } from '@/lib/utils';

import type { ListRequest } from '../api/storyLists';
import { useListPageBackground } from '../hooks/useListPageBackground';
import { useListPageLine } from '../hooks/useListPageLine';
import type { ListTitle } from '../hooks/useListTitle';
import { accentDeepBandClasses } from '../lib/categoryAccents';
import { TopicFollowBar } from './TopicFollowBar';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';
import { languageAttributes } from '@/lib/text-direction';
import { MoodIcon } from '@/components/icons/MoodIcon';

/** What the header needs. */
export interface StoryListHeaderProps {
  request: ListRequest;
  heading: ListTitle;
  /** How many stories the list holds, or null while it loads. */
  total: number | null;
  /** The mood a mood or saved-search page fixes, drawn as its line icon by the heading (MOODS-1). */
  moodIconSlug?: string | null;
}

/**
 * Read › the list, as board A05 draws it (NEWLOOK-4b): small muted words, the way back underlined,
 * a chevron between, and the page's own name in the heading colour.
 *
 * @param props.title - the list's title
 * @returns the breadcrumb
 */
function ListBreadcrumb({ title }: { title: string }) {
  const { t } = useDiscoveryTranslation();
  return (
    <nav aria-label={t('seeAll.breadcrumb')}>
      <ol className="m-0 flex list-none flex-wrap items-center gap-2 p-0 type-meta text-ink-muted">
        <li>
          <Link
            to="/discover"
            className="inline-flex min-h-6 items-center text-ink-muted underline underline-offset-[3px]"
          >
            {t('seeAll.discover')}
          </Link>
        </li>
        {/* max-w-full and min-w-0 let one long word wrap inside a phone screen (GAPS-6 break test). */}
        <li className="flex max-w-full min-w-0 items-center gap-2">
          <ChevronRightIcon size={14} />
          <span aria-current="page" className="min-w-0 font-semibold break-words text-ink-heading">
            {title}
          </span>
        </li>
      </ol>
    </nav>
  );
}

/**
 * The lead under the title (board A05's `.lead`, Inter 18/30): what the list holds and how many
 * stories it has. Rule 18's sentence sits in the filters' "Hidden by age" tip since Version 41.
 *
 * @param props - the list, its words and its total
 * @returns the paragraph
 */
function ListLead({ request, heading, total }: StoryListHeaderProps) {
  const { t, i18n } = useDiscoveryTranslation();
  // Board A06: "Maps, magic and long journeys. 4,812 stories…": the line staff wrote leads in place
  // of the list's own sentence.
  const pageLine = useListPageLine(request);
  const formatted = total === null ? '' : new Intl.NumberFormat(i18n.language).format(total);
  return (
    <p className="m-0 type-lead text-ink">
      {pageLine !== null && (
        // lang marks an English line shown on a Romanian page (WCAG 3.1.2).
        <span {...languageAttributes(pageLine.language)}>{pageLine.line} </span>
      )}
      {pageLine === null && heading.lead !== null && <>{heading.lead} </>}
      <span aria-live="polite">
        {total === null ? '' : t('seeAll.countSentence', { count: total, formatted })}
      </span>
    </p>
  );
}

/**
 * The title and the lead.
 *
 * @param props - the list, its words and its total
 * @returns the block
 */
function ListHeading(props: StoryListHeaderProps) {
  return (
    <div className="flex flex-col gap-3">
      <h1 className="m-0 type-title lg:type-display break-words text-ink-heading">
        {/* MOODS-1: a mood page's line icon, 24 px, beside its name (hidden from screen readers). */}
        {props.moodIconSlug != null && (
          <MoodIcon moodSlug={props.moodIconSlug} className="mr-3 inline-block align-middle" />
        )}
        {props.heading.title}
      </h1>
      <ListLead {...props} />
    </div>
  );
}

/**
 * The Follow button and tag links, on a genre or tag page only (boards A06 and A09).
 *
 * @param props.request - the list
 * @param props.title - the page's title
 * @returns the bar, or null on any other list
 */
function TopicBar({ request, title }: { request: ListRequest; title: string }) {
  if (request.kind !== 'category' && request.kind !== 'tag') return null;
  return <TopicFollowBar topicKind={request.kind} topicKey={request.key ?? ''} title={title} />;
}

/**
 * Renders the header: the deep band on a category page, the plain heading on any other list.
 *
 * @returns the header
 */
export function StoryListHeader({ request, heading, total, moodIconSlug }: StoryListHeaderProps) {
  // Step 1: the band colour an admin chose for this genre or tag, if any (G12b).
  const chosenTone = useListPageBackground(request);
  // Step 2: with no chosen band, every list keeps the plain heading; a genre page too since
  // user story 1.6 (board A06 draws Fantasy on the page, not in a band).
  const isCategory = request.kind === 'category';
  if (chosenTone === null) {
    return (
      <header className="flex flex-col gap-3">
        <ListBreadcrumb title={heading.title} />
        <ListHeading
          request={request}
          heading={heading}
          total={total}
          moodIconSlug={moodIconSlug}
        />
        {isCategory && <SponsoredByLine kind="category" slug={request.key ?? ''} />}
        <TopicBar request={request} title={heading.title} />
      </header>
    );
  }
  // Step 3: the band, in the colour an admin chose (G12b).
  const listKey = request.key ?? '';
  const bandTone = chosenTone;
  return (
    <header
      className={cn(
        'genre-band relative flex flex-col gap-4 overflow-hidden rounded-card px-6 lg:px-12 py-6 lg:py-12 shadow-card',
        accentDeepBandClasses[bandTone],
      )}
      data-band-tone={bandTone}
    >
      {/* No soft light in the corner: the band is one flat colour (no gradients, 23 Nov 2026). */}
      <div className="relative flex flex-col gap-4">
        <ListBreadcrumb title={heading.title} />
        <ListHeading
          request={request}
          heading={heading}
          total={total}
          moodIconSlug={moodIconSlug}
        />
        {isCategory && <SponsoredByLine kind="category" slug={listKey} />}
        <TopicBar request={request} title={heading.title} />
      </div>
    </header>
  );
}
