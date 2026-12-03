/**
 * HelpPageView: /help/:slug, one help page (story S1-E11-12 criteria 8 and 9; the glass look in
 * G5b, board HelpArticle).
 *
 * A breadcrumb (Help / section / title) sits above one glass card holding the page: its title is
 * the page's one h1, a quiet line says when this version went live and how long it takes to read,
 * and the body's headings start at h2 (CmsMarkdown). An address with no live page says so plainly,
 * with a link back to Help. A help page that became a writing guide (GUIDES-6) forwards to the
 * guide, keeping the visitor's place; the server does the same with a 301.
 * Who shows it: the router for "/help/:slug". What it calls: useWebsiteContent('help_page'),
 * readingMinutes and formatLocalDate.
 */
import { useTranslation } from 'react-i18next';
import { Navigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { formatCalendarDate } from '@/lib/local-time';
import type { HelpPageContent } from '@/schemas/websiteContent';
import { helpPageContentSchema } from '@/schemas/websiteContent';

import { guidePathOfMovedHelpPage } from '@/features/guides/lib/movedHelpPages';

import { useWebsiteContent, type ParsedEntry } from '../hooks/useWebsiteContent';
import { useWebsiteLink } from '../hooks/useWebsitePlace';
import { withBrand } from '../lib/brandText';
import { readingMinutes } from '../lib/cmsPlainText';
import { WebsiteLink } from './WebsiteLink';

import { CmsMarkdown } from './CmsMarkdown';
import { languageAttributes } from '@/lib/text-direction';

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
 * The page itself in its glass card.
 *
 * @param props.page - the live help page
 * @returns the article
 */
function HelpArticle({ page }: { page: ParsedEntry<HelpPageContent> }) {
  const { t, i18n } = useTranslation();
  const title = withBrand(page.content.title);
  // "Updated 4 November 2026 · 3 min read": the date this version went live (its "show from").
  const updated = formatCalendarDate(page.showFrom, i18n.language);
  const minutes = readingMinutes(page.content.body);
  return (
    <>
      {/* The search title when staff gave one (S1-E11-37), as server/website-head.ts writes it. */}
      <title>{t('shell.pageTitle', { title: page.content.search?.title.trim() || title })}</title>
      <HelpBreadcrumb title={title} section={withBrand(page.content.section)} />
      <article
        {...languageAttributes(page.languageCode)}
        className="flex flex-col gap-4 rounded-card border border-border bg-surface p-6 shadow-card sm:p-8 lg:px-12 lg:py-12"
      >
        <h1 className="m-0 type-title text-ink-heading">{title}</h1>
        <p className="m-0 type-body text-ink-muted" {...languageAttributes(i18n.language)}>
          {t('website.help.updatedLine', { date: updated, count: minutes })}
        </p>
        <div className="mt-3 max-w-[720px]">
          <CmsMarkdown markdown={page.content.body} language={page.languageCode} />
        </div>
      </article>
    </>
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
    // Board J26: the breadcrumb and the article sit on the page's left edge, at most 960 px wide.
    <PageContainer className="flex flex-col items-start gap-4 pt-8 pb-16 [&>*]:w-full [&>*]:max-w-[960px]">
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
