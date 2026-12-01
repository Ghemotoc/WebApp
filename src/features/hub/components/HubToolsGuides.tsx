/**
 * HubToolsGuides: the right of "Tools for the next chapter" on the Home page (board A01, Robert's
 * review of 25 Nov 2026): three quiet rows on the dark band, each a writing guide's title over one
 * line such as "Guide · 6 min · Start late, end early, and give readers one question to carry.",
 * and, when a live session is coming up, a last row "Live: <title>" over "Workshop · Thursday
 * 18:00 · <place>". With no guide and no session the column is left out (GUIDES-5).
 *
 * Where the words come from, so staff change them without an engineer:
 * - the guides are writing guides staff picked for Home (admin site › Guides, "Also show on",
 *   GUIDES-5): the title, the minutes to read and the card line; never a help page;
 * - the live session is the next one staff listed (admin site › Writers' hub › Live sessions),
 *   shown only to members old enough for it (GAPS-12h; the server filters).
 * Who shows it: HubToolsSection. What it calls: usePickedGuides (the guides feature),
 * useHubSessions and sessionStartParts.
 */
import { Link } from 'react-router';

import { usePickedGuides } from '@/features/guides/hooks/usePickedGuides';
import { withBrand } from '@/features/website/lib/brandText';

import { useHubSessions } from '../hooks/useHubSessions';
import { sessionStartParts } from '../lib/sessionTime';
import { useHubTranslation } from '../registerHubTranslations';
import { languageAttributes } from '@/lib/text-direction';

/** Three staff-picked guides (GUIDES-5), then the next live session when there is one. */
const guidesShown = 3;

/** One row's words and where it leads. */
interface ToolRow {
  key: string;
  title: string;
  line: string;
  href: string;
  /** True for a session's join address, which opens outside the site. */
  isOutside: boolean;
  lang?: string;
}

/** A quiet tinted row on the dark band, its edge a little lighter than its fill. */
const rowClasses =
  'flex flex-col gap-1 rounded-card border border-on-primary/16 bg-on-primary/8 px-4 py-3 text-on-primary no-underline hover:underline';

/**
 * The guides as rows: title, then "Guide · N min · summary".
 *
 * @returns the rows, empty while the guides load or when there are none
 */
function useGuideRows(): { rows: ToolRow[]; isLoaded: boolean } {
  const { t } = useHubTranslation();
  const picks = usePickedGuides('home', guidesShown);
  const rows = picks.guides.map((guide) => {
    // Step 1: the kind and the minutes to read, then the card line staff wrote.
    const parts = [t('hub.guides.kind'), t('hub.guides.minutesShort', { count: guide.minutes })];
    if (guide.summary !== '') parts.push(withBrand(guide.summary));
    return {
      key: guide.key,
      title: withBrand(guide.title),
      line: parts.join(' · '),
      href: guide.href,
      isOutside: false,
      lang: guide.languageCode,
    };
  });
  return { rows, isLoaded: picks.isLoaded };
}

/**
 * The next live session as a row, or null when none is coming up or it has no join address yet.
 *
 * @returns the row or null
 */
function useSessionRow(): ToolRow | null {
  const { t, i18n } = useHubTranslation();
  const { sessions } = useHubSessions();
  const next = sessions[0];
  if (next === undefined) return null;
  // Step 1: the words in the interface language, and the day and time on this device's clock.
  const isRomanian = i18n.language === 'ro';
  const title = isRomanian ? next.titleRo : next.titleEn;
  const place = isRomanian ? next.placeRo : next.placeEn;
  const start = sessionStartParts(next.startsAt, i18n.language);
  const parts = [t('hub.sessions.kind'), start.weekdayAndTime];
  if (place !== '') parts.push(place);
  return {
    key: next.id,
    title: t('hub.sessions.liveTitle', { title }),
    line: parts.join(' · '),
    // Without a join address the row opens the hub's list, where Remind me is.
    href: next.linkUrl ?? '/hub#hub-sessions',
    isOutside: next.linkUrl !== null,
  };
}

/**
 * Renders the rows.
 *
 * @returns the section, or nothing until the guides have loaded or when there is nothing to list
 */
export function HubToolsGuides() {
  const { t } = useHubTranslation();
  const guides = useGuideRows();
  const session = useSessionRow();
  if (!guides.isLoaded) return null;
  // Step 1: the guides first, then the session when there is one; nothing at all is left out.
  const rows = session === null ? guides.rows : [...guides.rows, session];
  if (rows.length === 0) return null;
  return (
    <section aria-labelledby="hub-guides" className="flex flex-col">
      {/* The section's name for screen readers; the visible heading is the tools section's. */}
      <h3 id="hub-guides" className="sr-only">
        {t('hub.guides.eyebrow')}
      </h3>
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {rows.map((row) => (
          <li key={row.key} {...languageAttributes(row.lang)}>
            <ToolRowLink row={row} />
          </li>
        ))}
      </ul>
    </section>
  );
}

/**
 * One row as a link: inside the site through the router, a session's address in a new tab.
 *
 * @param props.row - the row
 * @returns the link
 */
function ToolRowLink({ row }: { row: ToolRow }) {
  const { t } = useHubTranslation();
  const content = (
    <>
      <span className="font-semibold">{row.title}</span>
      <span className="type-meta text-on-primary">{row.line}</span>
    </>
  );
  if (!row.isOutside) {
    return (
      <Link to={row.href} className={rowClasses}>
        {content}
      </Link>
    );
  }
  return (
    <a
      href={row.href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={t('hub.sessions.openLabel', { title: row.title })}
      className={rowClasses}
    >
      {content}
    </a>
  );
}
