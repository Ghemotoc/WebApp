/**
 * FirstStoryGuides: "Guides for a first story" on an empty Write page (board D04, user story 5.4;
 * GUIDES-6).
 *
 * Plain rows under a 24/30 heading, a hairline between them: the guide's title as a link to its
 * page, a meta line with its kind and minutes ("Guide · 6 min"), then its card line in the muted
 * ink. The rows are the writing guides staff picked for the Write page in Staff › Website ›
 * Guides ("Also show on: Write page"; the three Start guides that were the first-story help
 * pages until GUIDES-6). While the guides load nothing shows; with no guide picked the section is
 * left out, so an empty heading never sits on the page.
 * Who shows it: WriteEmptyState. What it calls: usePickedGuides (the guides, their addresses at
 * the visitor's place), withBrand and MetaLine.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { usePickedGuides, type PickedGuide } from '@/features/guides/hooks/usePickedGuides';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

/** How many guides the Write page lists (board D04 draws three). */
const writePageGuides = 3;

/** One guide: the title link, its kind and minutes, then its line. */
function GuideRow({ guide }: { guide: PickedGuide }) {
  const { t, i18n } = useTranslation('writing');
  // A guide shown in another language (the English fallback) says so to screen readers.
  const lang = guide.languageCode === i18n.language ? undefined : guide.languageCode;
  return (
    <li {...languageAttributes(lang)} className="flex flex-col gap-1 border-t border-hairline py-3">
      <Link
        to={guide.href}
        className="w-fit type-label font-semibold text-ink-heading no-underline hover:underline"
      >
        {withBrand(guide.title)}
      </Link>
      <MetaLine
        facts={[
          { text: t('writeEmpty.guides.kind') },
          { text: t('writeEmpty.guides.minutes', { count: guide.minutes }) },
        ]}
      />
      {guide.summary !== '' && (
        <p className="m-0 type-body text-ink-muted">{withBrand(guide.summary)}</p>
      )}
    </li>
  );
}

/**
 * Renders the guides.
 *
 * @returns the section, or nothing while the guides load or when none is picked
 */
export function FirstStoryGuides() {
  const { t } = useTranslation('writing');
  const { guides, isLoaded } = usePickedGuides('write', writePageGuides);
  if (!isLoaded || guides.length === 0) return null;
  return (
    <section aria-labelledby="write-empty-guides" className="flex flex-col gap-4">
      <h2 id="write-empty-guides" className="m-0 type-heading text-ink-heading">
        {t('writeEmpty.guides.heading')}
      </h2>
      <ul className="m-0 list-none p-0">
        {guides.map((guide) => (
          <GuideRow key={guide.key} guide={guide} />
        ))}
      </ul>
    </section>
  );
}
