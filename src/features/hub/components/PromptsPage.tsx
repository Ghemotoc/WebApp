/**
 * PromptsPage: every weekly and campaign prompt that has started and the stories written from it, at
 * /prompts/earlier and in each other language (/ro/prompts/earlier) (S1-E11-107; /prompts itself is
 * the library since S1-E11-129). Robert, 24 Dec 2026, 13:12 UTC: "they should create a specific area
 * where people can see all the stories that were part of this prompt thing"; board "Prompts page
 * (proposed)", A21-Prompts and A21b-PromptsEmpty.
 *
 * The breadcrumb "Read › Stories from prompts", the title and one line; then this week's prompt,
 * the campaign and the earlier ones, newest first; "Help with writing" beside them. Anyone can
 * read it. "/prompts/earlier#<ID>" opens it on one prompt: the tag on a story and "View more" on the
 * Writers' hub lead there.
 * Who shows it: EarlierPrompts (src/features/prompts). What it calls: usePromptsPage →
 * prompts_page(), WeekPromptSection for this week's prompt and PromptSection for the others.
 */
import { useEffect } from 'react';
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageHeader } from '@/components/ui/PageHeader';
import { SearchTitle } from '@/components/ui/SearchTitle';

import type { PromptOnPage } from '../api/promptsPage';
import { usePromptsPage } from '../hooks/usePromptsPage';
import { useHubTranslation } from '../registerHubTranslations';

import { PromptsHelpBox } from './PromptsHelpBox';
import { PromptSection } from './PromptSection';
import { earlierPromptsId, WeekPromptSection } from './WeekPromptSection';

/**
 * The breadcrumb, the title and the line under it.
 *
 * @returns the page's header
 */
function PromptsHeader() {
  const { t } = useHubTranslation();
  const { t: tCommon } = useTranslation();
  const steps = [
    { label: tCommon('nav.read'), to: '/discover' },
    { label: t('promptsPage.pageTitle') },
  ];
  return (
    <PageHeader
      path={<Breadcrumb label={tCommon('website.help.breadcrumb')} steps={steps} />}
      title={t('promptsPage.pageTitle')}
      line={t('promptsPage.intro')}
    />
  );
}

/**
 * Moves to the prompt the address names ("/prompts/earlier#<ID>"), once the prompts are on the page: the
 * browser looked for it before they were there.
 *
 * @param isLoaded - true once the prompts are drawn
 */
function useLinkedPrompt(isLoaded: boolean) {
  const { hash } = useLocation();
  useEffect(() => {
    if (!isLoaded || hash === '') return;
    document.getElementById(hash.slice(1))?.scrollIntoView();
  }, [isLoaded, hash]);
}

/**
 * The prompts, one under the other: this week's and the campaign, then "Earlier prompts" over the
 * ones that are over (S1-E20-02, board R4-SmallNumbers).
 *
 * @param props.prompts - the prompts in the page's order
 * @returns the sections, or one line before the first prompt has started
 */
function PromptList({ prompts }: { prompts: PromptOnPage[] }) {
  const { t } = useHubTranslation();
  const now = new Date();
  if (prompts.length === 0) return <p className="m-0 text-ink-muted">{t('hub.prompt.empty')}</p>;
  // One prompt a view has the main button: the newest weekly one that still runs.
  const thisWeek = prompts.find((prompt) => prompt.isCurrent && prompt.kind === 'weekly');
  const earlier = prompts.filter((prompt) => !prompt.isCurrent);
  /** One prompt's section; this week's has the box and the link to the earlier ones. */
  const sectionFor = (prompt: PromptOnPage) => {
    // A prompt from before the short names (S1-E11-105) is called by what it is.
    const name =
      prompt.tagName ?? t(prompt.isCurrent ? 'hub.prompt.eyebrow' : 'hub.prompt.earlierEyebrow');
    if (prompt !== thisWeek) {
      return <PromptSection key={prompt.promptId} prompt={prompt} name={name} now={now} />;
    }
    return (
      <WeekPromptSection
        key={prompt.promptId}
        prompt={prompt}
        name={name}
        now={now}
        hasEarlier={earlier.length > 0}
      />
    );
  };
  return (
    <>
      {prompts.filter((prompt) => prompt.isCurrent).map(sectionFor)}
      {earlier.length > 0 && (
        <h2 id={earlierPromptsId} className="-mb-4 scroll-mt-6 type-h2">
          {t('promptsPage.earlier')}
        </h2>
      )}
      {earlier.map(sectionFor)}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the header, the prompts with their stories and the box beside them
 */
export function PromptsPage() {
  const { t } = useHubTranslation();
  const { data: prompts, isError } = usePromptsPage();
  useLinkedPrompt(prompts !== undefined);
  return (
    <PageContainer className="pt-10 pb-12">
      <SearchTitle title={t('promptsPage.searchTitle')} />
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          <PromptsHeader />
          {isError && <Notice tone="error">{t('hub.prompt.loadFailed')}</Notice>}
          {/* While it loads the column keeps a screen's height, so the box under it on a phone
              doesn't jump. */}
          {prompts === undefined && !isError && <div aria-hidden="true" className="min-h-screen" />}
          {prompts !== undefined && <PromptList prompts={prompts} />}
        </div>
        <PromptsHelpBox />
      </div>
    </PageContainer>
  );
}
