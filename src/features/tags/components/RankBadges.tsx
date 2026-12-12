/**
 * RankBadges: "Ranked", where a story stands, on the story page (CMS-1g, Robert, 30 Oct 2026;
 * redrawn to board B01 in NEWLOOK-5a, kit `.ranks`): one row per rank, "#3 in Mystery" semibold on
 * the left and "of 412" in the meta colour on the right, a fine line under each.
 *
 * First the story's 3 best ranks in its tags, or the 3 its writer picked, each a link to the tag
 * page with "out of N stories" after it; then its place in its category (S1-E15-05, shown up to
 * place 100), a link to the category page. Ranks use the tag page's popular order and count only
 * the stories this reader may see, so the number always matches the tag page.
 * Who shows it: StoryPage, in the row under the columns, after Tags. What it calls: useTagRanks() → story_tag_ranks(),
 * useRankingPlace() → story_ranking_place(), and useTagCatalogue() for the tag's name in the
 * interface language. Shows nothing while loading, on an error or with no rank.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { useRankingPlace } from '@/features/reading/hooks/useRankingPlace';

import { useTagCatalogue } from '../hooks/useTagCatalogue';
import { useTagRanks } from '../hooks/useTagRanks';

/** One rank row (kit `.ranks a`): a link across the row, the line under it. */
const rankRow =
  'flex items-baseline justify-between gap-3 border-b border-border py-2 font-semibold text-ink no-underline hover:underline';

/**
 * The tag ranks the story shows, best first.
 *
 * @returns the ranks, empty while loading or when there are none
 */
function useShownTagRanks(slug: string) {
  const ranks = useTagRanks(slug);
  const shown = (ranks.data ?? []).filter((entry) => entry.isBadge);
  shown.sort((first, second) => (first.rank ?? 0) - (second.rank ?? 0));
  return shown;
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's public address
 * @returns the labelled list, or nothing
 */
export function RankBadges({ slug }: { slug: string }) {
  const { t, i18n } = useTranslation('reading');
  const { showTag } = useTagCatalogue();
  const tagRanks = useShownTagRanks(slug);
  const place = useRankingPlace(slug);
  if (tagRanks.length === 0 && place === null) return null;
  const whole = new Intl.NumberFormat(i18n.language);
  return (
    <section aria-labelledby="story-ranked-heading" className="grid content-start gap-4">
      <h2 id="story-ranked-heading" className="m-0 type-heading text-ink-heading">
        {t('storyPage.rankedHeading')}
      </h2>
      <ul aria-label={t('storyPage.rankBadges')} className="m-0 grid list-none p-0">
        {/* Step 1: each tag rank, a link to the tag page, then how many stories the tag holds. */}
        {tagRanks.map((entry) => (
          <li key={entry.tagName}>
            <Link to={listAddress(plainList('tag', entry.tagName))} className={rankRow}>
              {t('storyPage.rankBadge', { rank: entry.rank, tag: showTag(entry.tagName) })}
              <span className="type-meta font-normal text-ink-muted">
                {t('storyPage.rankOf', { value: whole.format(entry.outOf ?? 0) })}
              </span>
            </Link>
          </li>
        ))}
        {/* Step 2: the place in the category, a link to the category page. */}
        {place !== null && (
          <li>
            <Link to={listAddress(plainList('category', place.categorySlug))} className={rankRow}>
              {t('storyPage.rankingPlace', {
                place: place.place,
                category: t(`categories.${place.categorySlug}`, {
                  ns: 'writing',
                  defaultValue: place.categorySlug,
                }),
              })}
            </Link>
          </li>
        )}
      </ul>
    </section>
  );
}
