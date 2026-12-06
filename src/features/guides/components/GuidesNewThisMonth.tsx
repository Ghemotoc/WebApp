/**
 * GuidesNewThisMonth: "New this month" on the Guides home (NEWLOOK-4d, board A11 of the website
 * new look): the guides that came out this month as a list in words, two columns from 768 px, a
 * line under each, every row one link with the title in bold and "Start · 6 min · added 2
 * December" under it, and a chevron at the end.
 *
 * Which guides: newThisMonth() (lib/guidesHome.ts). Nothing shows in a month with no new guide.
 * Who shows it: GuidesHomePage. What it calls: WebsiteLink and Intl.DateTimeFormat for the day (British order in English,
 * dateLocaleFor).
 */
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { dateLocaleFor } from '@/lib/romania-time';
import { languageAttributes } from '@/lib/text-direction';

import type { GuideEntry } from '../lib/arrangeGuides';
import { guidePath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/**
 * "2 December" in the interface language, from the "YYYY-MM-DD" the CMS stores.
 *
 * @param showFrom - the day the version went live
 * @param language - the interface language
 * @returns the day and month in words
 */
function dayInWords(showFrom: string, language: string): string {
  // Read the parts as local calendar numbers, so the day never shifts with the time zone.
  const [year = 1970, month = 1, day = 1] = showFrom.slice(0, 10).split('-').map(Number);
  return new Intl.DateTimeFormat(dateLocaleFor(language), { day: 'numeric', month: 'long' }).format(
    new Date(year, month - 1, day),
  );
}

/**
 * One guide's row.
 *
 * @param props.guide - the guide
 * @param props.areaTitle - its area's name
 * @returns the list item
 */
function NewGuideRow({ guide, areaTitle }: { guide: GuideEntry; areaTitle: string }) {
  const { t, i18n } = useGuidesTranslation();
  // Step 1: "Start · 6 min · added 2 December".
  const facts = [
    withBrand(areaTitle),
    t('guides.minutesShort', { count: guide.content.minutes }),
    t('guides.added', { date: dayInWords(guide.showFrom, i18n.language) }),
  ].join(' · ');
  return (
    <li className="border-b border-border">
      <WebsiteLink
        to={guidePath(guide.content.area, guide.entryKey)}
        {...languageAttributes(guide.languageCode)}
        className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:underline"
      >
        <span className="flex min-w-0 flex-1 flex-col">
          <span className="type-label font-semibold text-ink-heading">
            {withBrand(guide.content.title)}
          </span>
          <span className="type-meta text-ink-muted">{facts}</span>
        </span>
        <ChevronRightIcon size={18} />
      </WebsiteLink>
    </li>
  );
}

/**
 * Renders the section, or nothing when no guide came out this month.
 *
 * @param props.guides - this month's guides, newest first
 * @param props.areaTitles - each area's name by its address
 * @returns the section, or null
 */
export function GuidesNewThisMonth({
  guides,
  areaTitles,
}: {
  guides: GuideEntry[];
  areaTitles: Map<string, string>;
}) {
  const { t } = useGuidesTranslation();
  if (guides.length === 0) return null;
  return (
    <section aria-labelledby="guides-new" className="flex flex-col gap-4">
      <h2 id="guides-new" className="m-0 type-h2 text-ink-heading">
        {t('guides.newThisMonth')}
      </h2>
      <ul className="m-0 grid list-none grid-cols-1 border-t border-border p-0 md:grid-cols-2 md:gap-x-8">
        {guides.map((guide) => (
          <NewGuideRow
            key={guide.entryKey}
            guide={guide}
            areaTitle={areaTitles.get(guide.content.area) ?? ''}
          />
        ))}
      </ul>
    </section>
  );
}
