/**
 * HelpPageView: /help/:slug, one help page (story S1-E11-12 criteria 8 and 9; the glass look in
 * G5b, board HelpArticle).
 *
 * Board J26 (NEWLOOK-12b): the page on the left, at most 720 px wide and straight on the page, with
 * a breadcrumb (Help / section / title) above it: its title is the page's one h1, a quiet line
 * says when this version went live and how long it takes to read, and the body's headings start
 * at h2 (CmsMarkdown). At the side: "In this page" with a link to each of those headings (when
 * there are any) and the compact "Still stuck?" box. An address with no live page says so plainly,
 * with a link back to Help. A help page that became a writing guide (GUIDES-6) forwards to the
 * guide, keeping the visitor's place; the server does the same with a 301.
 * Who shows it: the router for "/help/:slug". What it calls: useWebsiteContent('help_page'),
 * readingMinutes, formatLocalDate, cmsHeadings and HelpStillStuck.
 */
import { useTranslation } from 'react-i18next';
import { Navigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { fillBrandTokens } from '@/features/legal/lib/fillBrandTokens';
import { formatCalendarDate } from '@/lib/local-time';
import { languageAttributes } from '@/lib/text-direction';
import { useSearchTitle } from '@/lib/useSearchTitle';
import type { HelpPageContent } from '@/schemas/websiteContent';
import { helpPageContentSchema } from '@/schemas/websiteContent';

import { guidePathOfMovedHelpPage } from '@/features/guides/lib/movedHelpPages';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { useWebsiteLink } from '../hooks/useWebsitePlace';
import { withBrand } from '../lib/brandText';
import { cmsHeadings } from '../lib/cmsHeadings';
import { readingMinutes } from '../lib/cmsPlainText';

import { CmsMarkdown } from './CmsMarkdown';
import { HelpStillStuck } from './HelpStillStuck';
import { WebsiteLink } from './WebsiteLink';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';

/** The breadcrumb links' look: underlined, with room for a finger. */
const crumbLinkClass = 'inline-flex min-h-6 items-center text-link underline underline-offset-3';

/**
 * Help / section / title. The section has no page of its own, so it links to Help too, as on the
 * board; the last crumb is the current page and isn't a link.
 *
 * @param props.title - the page title, brand filled
 * @param props.section - the page's section, brand filled
 * @returns the breadcrumb navigation
 */
function HelpBreadcrumb({ title, section }: { title: string; section: string }) {
  const { t } = useTranslation();
  return (
    <nav aria-label={t('website.help.breadcrumb')}>
      <ol className="m-0 flex list-none flex-wrap items-center gap-x-2 gap-y-1 p-0 type-body">
        <li>
          <WebsiteLink to="/help" className={crumbLinkClass}>
            {t('website.help.eyebrow')}
          </WebsiteLink>
        </li>
        <li aria-hidden="true" className="text-ink-muted">
          /
        </li>
        <li>
          <WebsiteLink to="/help" className={crumbLinkClass}>
            {section}
          </WebsiteLink>
        </li>
        <li aria-hidden="true" className="text-ink-muted">
          /
        </li>
        <li aria-current="page" className="text-ink-muted">
          {title}
        </li>
      </ol>
    </nav>
  );
}

/**
 * "In this page": a link to each section heading of the page (board J26, kit `.hlside .lbox`).
 *
 * @param props.page - the live help page
 * @returns the box, or nothing when the page has no section headings
 */
function InThisPage({ page }: { page: ParsedEntry<HelpPageContent> }) {
  const { t } = useTranslation();
  // The same filled text CmsMarkdown draws, so the anchors match the headings' ids.
  const headings = cmsHeadings(fillBrandTokens(page.content.body, brand));
  if (headings.length === 0) return null;
  return (
    <nav
      aria-labelledby="help-in-this-page"
      className="flex min-w-0 flex-col gap-2 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="help-in-this-page" className="m-0 font-heading type-subheading text-ink-heading">
        {t('website.help.inThisPage')}
      </h2>
      <ul
        className="m-0 flex list-none flex-col gap-1 p-0"
        {...languageAttributes(page.languageCode)}
      >
        {headings.map((heading) => (
          <li key={heading.anchor}>
            <a
              href={`#${heading.anchor}`}
              className="inline-flex min-h-6 items-center py-1 type-body font-semibold break-words text-link underline underline-offset-3"
            >
              {heading.text}
            </a>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/**
 * The page itself, straight on the page, beside its side column.
 *
 * @param props.page - the live help page
 * @returns the article and the side column
 */
function HelpArticle({ page }: { page: ParsedEntry<HelpPageContent> }) {
  const { t, i18n } = useTranslation();
  const title = withBrand(page.content.title);
  // "Updated 4 November 2026 · 3 min read": the date this version went live (its "show from").
  const updated = formatCalendarDate(page.showFrom, i18n.language);
  const minutes = readingMinutes(page.content.body);
  // The search title when staff gave one (S1-E11-37), with the words for a help page and the
  // site's name where they fit (SEO-FIX-4), as server/website-head.ts writes it.
  const searchTitle = useSearchTitle(page.content.search?.title.trim() || title, 'help_page');
  // FOOTER-SEO-1: the footer's summary names the help page.
  useFooterPageValues({ articleTitle: title });
  return (
    <div className="grid items-start gap-12 lg:grid-cols-[minmax(0,1fr)_320px] lg:gap-16">
      <title>{searchTitle}</title>
      <article
        {...languageAttributes(page.languageCode)}
        className="flex min-w-0 max-w-[720px] flex-col gap-4"
      >
        <HelpBreadcrumb title={title} section={withBrand(page.content.section)} />
        <h1 className="m-0 type-title break-words text-ink-heading lg:type-display">{title}</h1>
        <p className="m-0 type-meta text-ink-muted" {...languageAttributes(i18n.language)}>
          {t('website.help.updatedLine', { date: updated, count: minutes })}
        </p>
        <CmsMarkdown markdown={page.content.body} language={page.languageCode} />
      </article>
      <aside className="flex min-w-0 flex-col gap-4">
        <InThisPage page={page} />
        <HelpStillStuck isCompact />
      </aside>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the help page, a "not found" notice, nothing while it loads, or the forward to the
 *   guide a moved page became
 */
export function HelpPageView() {
  const { t } = useTranslation();
  const { slug } = useParams();
  const { entries, isLoaded, readFailed } = useWebsiteContent('help_page', helpPageContentSchema);
  const linkTo = useWebsiteLink();
  // A page that became a writing guide opens the guide instead (GUIDES-6).
  const movedTo = guidePathOfMovedHelpPage(slug ?? '');
  if (movedTo !== null) return <Navigate replace to={linkTo(movedTo)} />;
  const page = entries.find((entry) => entry.entryKey === slug);
  return (
    // Board J26: the article on the left, its side column at the right. At least as tall as the
    // window, so the footer doesn't show first and jump (S1-E5-46).
    <PageContainer className="flex min-h-dvh flex-col gap-4 pt-10 pb-16">
      {page !== undefined && <HelpArticle page={page} />}
      {page === undefined && readFailed && <Notice tone="error">{t('website.readFailed')}</Notice>}
      {page === undefined && isLoaded && !readFailed && (
        <>
          <h1 className="m-0 font-heading type-title font-bold text-ink-heading">
            {t('website.help.notFoundHeading')}
          </h1>
          <p className="m-0 text-ink-muted">{t('website.help.notFound')}</p>
          <WebsiteLink
            to="/help"
            className="inline-flex min-h-6 w-fit items-center text-link underline"
          >
            {t('website.help.back')}
          </WebsiteLink>
        </>
      )}
    </PageContainer>
  );
}
