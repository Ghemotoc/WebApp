/**
 * GuideByline: "By Robert · updated 28 November 2026 · 5 min read" under a guide's title (story
 * GUIDES-2; board A13).
 *
 * The author's initial sits in a 32 px yellow circle (board A13 .av.s; no photo, and never a
 * generated one: board A15), hidden from screen readers because the name follows it. The name is
 * the board's .lk link: raspberry, 600 and underlined. The name links to the author's
 * page (GUIDES-3) when the author is live; the date is the day this version went live.
 * Who shows it: GuidePage. What it calls: WebsiteLink, formatCalendarDate.
 */
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { firstLetterOf } from '@/lib/first-letter';
import { formatCalendarDate } from '@/lib/local-time';

import type { GuideAuthorEntry } from '../lib/arrangeGuides';
import { guideAuthorPath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** What the byline needs. */
interface GuideBylineProps {
  /** The live author, or undefined when the credited author was taken down. */
  author: GuideAuthorEntry | undefined;
  /** The day this version went live, "YYYY-MM-DD". */
  updatedOn: string;
  minutes: number;
}

/**
 * Renders the byline.
 *
 * @param props.author - the guide's author
 * @param props.updatedOn - the day the version went live
 * @param props.minutes - the reading time
 * @returns the line
 */
export function GuideByline({ author, updatedOn, minutes }: GuideBylineProps) {
  const { t, i18n } = useGuidesTranslation();
  const name = author === undefined ? '' : withBrand(author.content.name);
  const updated = t('guides.updated', { date: formatCalendarDate(updatedOn, i18n.language) });
  return (
    <div className="flex items-center gap-2">
      {name !== '' && (
        <span
          aria-hidden="true"
          className="grid size-8 shrink-0 place-items-center rounded-full bg-card-yellow type-meta font-semibold text-on-card"
        >
          {firstLetterOf(name).toUpperCase()}
        </span>
      )}
      <p className="m-0 type-meta text-ink-muted">
        {author !== undefined && (
          <>
            {`${t('guides.by')} `}
            <WebsiteLink
              to={guideAuthorPath(author.entryKey)}
              className="inline-flex min-h-6 items-center font-semibold text-link underline underline-offset-3"
            >
              {name}
            </WebsiteLink>
            {' · '}
          </>
        )}
        {`${updated} · ${t('guides.minutes', { count: minutes })}`}
      </p>
    </div>
  );
}
