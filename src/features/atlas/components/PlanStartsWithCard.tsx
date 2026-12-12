/**
 * PlanStartsWithCard and SharedWithReadersCard: the right column of a book of poems' At a glance
 * (NEWLOOK-8a-2, board E38).
 *
 * "What a plan starts with": a white box with its note ("Set by the category picked in New story.
 * Any section can be added later.") and one row a category, a fine line between rows (DoD: label
 * and value lists): Fiction, Poetry, Plays and Non-fiction with the areas each starts with. Then
 * the sky "Shared with readers" card: "Nothing yet. Turn an area on under Readers…" while the
 * plan is private, otherwise how many areas are on, with Readers named as the place to change it.
 * Who uses it: GlanceAside (books of poems). What it calls: useAtlasSectionCounts (how many areas
 * readers see).
 */
import { useAtlasSectionCounts } from '../hooks/useAtlasSectionCounts';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFlatSection } from './AtlasFlatSection';

/** The categories in the board's order, with their locale keys. */
const categoryRows = ['fiction', 'poetry', 'plays', 'nonfiction'] as const;

/**
 * Renders "What a plan starts with".
 *
 * @returns the white box with one row a category
 */
export function PlanStartsWithCard() {
  const { t } = useAtlasTranslation();
  return (
    <AtlasFlatSection
      headingId="atlas-starts-with-heading"
      heading={t('poetry.startsWith.heading')}
      note={t('poetry.startsWith.note')}
      look="box"
    >
      <dl className="m-0 flex flex-col">
        {categoryRows.map((category) => (
          <div
            key={category}
            className="flex flex-col gap-1 border-b border-border py-3 first:pt-0 last:border-b-0 last:pb-0"
          >
            <dt className="type-label font-semibold text-ink-heading">
              {t(`poetry.startsWith.${category}`)}
            </dt>
            <dd className="m-0 type-body text-ink">{t(`poetry.startsWith.${category}Areas`)}</dd>
          </div>
        ))}
      </dl>
    </AtlasFlatSection>
  );
}

/**
 * Renders "Shared with readers".
 *
 * @param props.slug - the story's address
 * @returns the sky card
 */
export function SharedWithReadersCard({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const counts = useAtlasSectionCounts(slug);
  const areasOn = counts?.readers ?? 0;
  return (
    <section
      aria-labelledby="atlas-shared-heading"
      className="flex min-w-0 flex-col gap-2 rounded-card bg-card-sky p-5 text-on-card"
    >
      <h2 id="atlas-shared-heading" className="m-0 eyebrow text-on-card">
        {t('poetry.shared.heading')}
      </h2>
      <p className="m-0 type-body text-on-card">
        {areasOn === 0 ? t('poetry.shared.none') : t('poetry.shared.some', { count: areasOn })}
      </p>
    </section>
  );
}
