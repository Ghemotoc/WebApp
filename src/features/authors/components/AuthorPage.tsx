/**
 * AuthorPage: /authors/:authorSlug, the page of a classic writer (story S1-E5-17; board A20,
 * approved by Robert, 22 Dec 2026).
 *
 * From the top: the hero band (AuthorHero), the facts with the main button (AuthorFacts), the life
 * and the fun fact (AuthorLife), the work to start with (AuthorStartHere), one grid of the other
 * works (AuthorWorks) and the classics' ad. A writer without a biography keeps the facts and the
 * works; nothing stands in for the missing text. The database decides who has a page: three
 * different works this reader may open (Robert, 26 Dec 2026).
 * Who calls it: src/app/router.tsx. What it calls: useAuthorPage → classic_author_page().
 */
import { Navigate, useLocation, useParams } from 'react-router';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { useFooterPageValues } from '@/app/shell/useFooterPageValues';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { classicAuthorHeadFacts } from '@/lib/classicAuthorTexts';
import { classicAuthorPageHeadWords } from '@/lib/pageHeadWords';

import type { AuthorPageData } from '../api/authorPage';
import { useAuthorPage } from '../hooks/useAuthorPage';
import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

import { AuthorFacts } from './AuthorFacts';
import { AuthorHero } from './AuthorHero';
import { AuthorLife } from './AuthorLife';
import { AuthorStartHere } from './AuthorStartHere';
import { AuthorWorks } from './AuthorWorks';

/**
 * The page of a writer who has one.
 *
 * @param props.author - the page
 * @returns the page, with the <title> the server also writes (server/author-head.ts)
 */
function AuthorPageBody({ author }: { author: AuthorPageData }) {
  const { i18n } = useAuthorPagesTranslation();
  // The footer under a writer's page is the classics' one.
  useFooterPageValues({});
  const promise = { ...author, bestTitle: author.best.title };
  const head = classicAuthorPageHeadWords(
    i18n.language,
    classicAuthorHeadFacts(promise, i18n.language),
  );
  return (
    <div className="tmc-rise">
      <title>{head.title}</title>
      <AuthorHero author={author} />
      <AuthorFacts author={author} />
      <PageContainer className="grid grid-cols-[minmax(0,1fr)] gap-12 pt-10 pb-20 min-[761px]:gap-16">
        <AuthorLife author={author} />
        <AuthorStartHere best={author.best} />
        <AuthorWorks author={author} />
        <PageAdSlot pageKey="classics" position={1} context={{ language: i18n.language }} />
      </PageContainer>
    </div>
  );
}

/**
 * The address under a new name, in the language the old address had ("/ro/authors/old").
 *
 * @param pathname - the address now
 * @param newSlug - the writer's new address name
 * @returns the new address
 */
function movedPath(pathname: string, newSlug: string): string {
  return pathname.replace(/\/authors\/[^/]+\/?$/, `/authors/${encodeURIComponent(newSlug)}`);
}

/**
 * Renders the page, or what stands in its place.
 *
 * @returns the page, a wait, an error, a forward to the new address, or "This page isn't here"
 */
export function AuthorPage() {
  const { t } = useAuthorPagesTranslation();
  const { authorSlug = '' } = useParams();
  const { pathname, search } = useLocation();
  const { data, isError } = useAuthorPage(authorSlug);
  if (isError) {
    return (
      <PageContainer className="pt-8 pb-16">
        <Notice tone="error">{t('loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (data === undefined) return <PagePlaceholder shape="story" />;
  if (data === null) return <NotFoundPage />;
  if ('movedTo' in data)
    return <Navigate replace to={movedPath(pathname, data.movedTo) + search} />;
  // The key starts the kind filter and the biography's language afresh for another writer.
  return <AuthorPageBody key={data.id} author={data} />;
}
