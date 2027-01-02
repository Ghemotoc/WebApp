/**
 * NoticeStrip: the notice banner at the top of every page (story S1-E11-10).
 *
 * Which notice: the live notices for the visitor's market (with the fallbacks of
 * website_content()), those for every page plus, on "/", those for the home page; when several
 * fit, the one with the latest "show from" date (criterion 4). A notice for members only shows to
 * signed-in people, and only once the session is known, so a visitor never sees it flash
 * (NOTICE-1; Robert, 22 Dec 2026). The text is in the visitor's
 * language from the notice's texts. Its colours come from the info-pill tokens per type, it is a
 * labelled region, it never moves focus and never animates (criterion 5). Closing it hides it
 * for good on this device (closedNotices; criterion 6; Robert, 1 Jan 2027), and a later notice
 * shows again. Following its link doesn't close it. Notices carry no
 * sponsor names or logos: text and one link to our own pages only.
 * Layout (NOTICE-1): like the offer strip above the header (OfferBanner), the words and the link
 * are centred across the whole page and the × sits at the far edge.
 * Who shows it: AppLayout, above <main>. What it calls: useWebsiteContent('notice'), useSession.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { useSession } from '@/features/auth/hooks/useSession';
import { pathWithoutPlace } from '@/lib/websitePlace';
import type { NoticeContent, NoticeType } from '@/schemas/websiteContent';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { withBrand } from '../lib/brandText';
import { isNoticeClosed, rememberNoticeClosed } from '../lib/closedNotices';
import { noticeCheck } from '../lib/readNotice';
import { languageAttributes } from '@/lib/text-direction';

/** The pill colours per type: plum for news, gold for contests, blush for important. */
const toneClasses: Record<NoticeType, string> = {
  news: 'bg-(--pill-plum-bg) text-(--pill-plum-text) border-(--pill-plum-border)',
  contest: 'bg-(--pill-gold-bg) text-(--pill-gold-text) border-(--pill-gold-border)',
  important: 'bg-(--pill-blush-bg) text-(--pill-blush-text) border-(--pill-blush-border)',
};

/**
 * Picks the notice to show on this page.
 *
 * @param notices - the live notices
 * @param isHomePage - whether this is the home page ("/se/sv", LOCALISE-1)
 * @param isMember - whether someone is signed in; false while that isn't known yet
 * @returns the latest one that fits, or undefined
 */
function noticeForPage(
  notices: ParsedEntry<NoticeContent>[],
  isHomePage: boolean,
  isMember: boolean,
) {
  // Step 1: the notices for this page that this person may see.
  const fitting = notices.filter(
    ({ content }) =>
      (content.showOn === 'all' || isHomePage) && (content.audience === 'everyone' || isMember),
  );
  // Step 2: the newest of them.
  return fitting.sort((first, second) => second.showFrom.localeCompare(first.showFrom))[0];
}

/**
 * Renders the strip, or nothing.
 *
 * @returns the notice region or null
 */
export function NoticeStrip() {
  const { t } = useTranslation();
  const location = useLocation();
  const { entries } = useWebsiteContent('notice', noticeCheck);
  const { userId, isKnown } = useSession();
  const [closedNow, setClosedNow] = useState<string | null>(null);
  const notice = noticeForPage(
    entries,
    pathWithoutPlace(location.pathname) === '/',
    isKnown && userId !== null,
  );
  if (notice === undefined) return null;
  const closeKey = `${notice.marketCode}:${notice.entryKey}:${notice.showFrom}`;
  if (closedNow === closeKey || isNoticeClosed(closeKey)) return null;
  const text = notice.content.texts[notice.languageCode] ?? '';
  if (text === '') return null;

  /** Hides the notice for good on this device. */
  function close() {
    rememberNoticeClosed(closeKey);
    setClosedNow(closeKey);
  }

  return (
    <section
      aria-label={t('website.noticeLabel')}
      {...languageAttributes(notice.languageCode)}
      className={`relative flex min-h-12 flex-wrap items-center justify-center gap-x-4 gap-y-1 border-b py-2 ps-4 pe-12 text-center type-body sm:px-16 ${toneClasses[notice.content.noticeType]}`}
    >
      {/* The base paragraph rule stops a line at 66 characters; a notice runs the full width. */}
      <p className="m-0 max-w-none min-w-0 break-words">{withBrand(text)}</p>
      {notice.content.link !== null && notice.content.link !== '' && (
        <Link
          to={notice.content.link}
          className="inline-flex min-h-6 items-center font-semibold underline"
        >
          {t('website.noticeMore')}
        </Link>
      )}
      <button
        type="button"
        onClick={close}
        aria-label={t('website.noticeClose')}
        className="absolute end-2 top-1/2 inline-flex size-8 -translate-y-1/2 items-center justify-center rounded-field hover:bg-surface sm:end-6"
      >
        <CrossIcon size={16} />
      </button>
    </section>
  );
}
