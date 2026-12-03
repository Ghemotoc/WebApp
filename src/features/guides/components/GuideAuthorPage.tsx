/**
 * GuideAuthorPage: /<country>/<language>/guides/authors/<name>, a guide author's short page (story
 * GUIDES-3; board A15).
 *
 * Google asks for accurate bylines and an author page. This one holds the name as the person
 * chooses to be credited, their role, a few lines on their writing and their live guides. There is
 * no photo, and never a generated one: the initial in a circle stands in. An author who isn't live
 * shows GuideMissing.
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuides, GuidesBreadcrumb, GuideCardGrid.
 */
import { useTranslation } from 'react-i18next';

import { MetaLine } from '@/components/ui/MetaLine';
import { PageContainer } from '@/components/ui/PageContainer';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides, type GuidesState } from '../hooks/useGuides';
import type { GuideAuthorEntry } from '../lib/arrangeGuides';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideCardGrid } from './GuideCard';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';

/**
 * The author's own page once they are known.
 *
 * @param props.author - the live author
 * @param props.state - every live guide and area
 * @returns the page's content
 */
function AuthorContent({ author, state }: { author: GuideAuthorEntry; state: GuidesState }) {
  const { t: tCommon } = useTranslation();
  const { t } = useGuidesTranslation();
  const name = withBrand(author.content.name);
  // Step 1: their live guides, in the Guides home's order, each with its area's name.
  const guides = state.guides.filter((guide) => guide.content.author === author.entryKey);
  const areaTitles = new Map(state.areas.map((area) => [area.entryKey, area.content.title]));
  const facts = [
    { text: withBrand(author.content.role) },
    { text: t('guides.guideCount', { count: guides.length }) },
  ];
  return (
    <>
      <title>{tCommon('shell.pageTitle', { title: name })}</title>
      <GuidesBreadcrumb steps={[{ label: name }]} />
      <header {...languageAttributes(author.languageCode)} className="flex flex-col gap-3">
        <span
          aria-hidden="true"
          className="grid size-16 place-items-center rounded-full bg-tint font-heading type-heading font-bold text-ink-heading"
        >
          {name.charAt(0).toUpperCase()}
        </span>
        <h1 className="m-0 page-title text-ink-heading">{name}</h1>
        <MetaLine facts={facts} />
        <p className="m-0 type-long text-ink">{withBrand(author.content.bio)}</p>
      </header>
      {guides.length > 0 && (
        <section aria-labelledby="guide-author-guides" className="flex flex-col gap-4">
          <h2
            id="guide-author-guides"
            className="m-0 font-heading type-heading font-bold text-ink-heading"
          >
            {t('guides.authorGuides')}
          </h2>
          <GuideCardGrid guides={guides} columns={2} areaTitles={areaTitles} />
        </section>
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @param props.authorKey - the author's address, from GuidesRoutes
 * @returns the author page, GuideMissing, or nothing while it loads
 */
export function GuideAuthorPage({ authorKey }: { authorKey: string }) {
  const state = useGuides();
  const author = state.authors.find((candidate) => candidate.entryKey === authorKey);
  return (
    <PageContainer narrow className="flex flex-col gap-8 pt-8 pb-16">
      {author !== undefined && <AuthorContent author={author} state={state} />}
      {author === undefined && (state.readFailed || state.isLoaded) && (
        <GuideMissing readFailed={state.readFailed} />
      )}
    </PageContainer>
  );
}
