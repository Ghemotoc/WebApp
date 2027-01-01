/**
 * NamesState: what a names page shows while it has no names: a wait, an error or "This page isn't
 * here" (S1-E3-28).
 *
 * Who shows it: NamesPage and NamesListPage. What it calls: NotFoundPage, Notice and
 * PagePlaceholder.
 */
import { useTranslation } from 'react-i18next';

import { NotFoundPage } from '@/app/shell/NotFoundPage';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

/**
 * Renders the state.
 *
 * @param props.isError - the names couldn't be loaded
 * @param props.isMissing - the database has no such page
 * @returns the state
 */
export function NamesState({ isError, isMissing }: { isError: boolean; isMissing: boolean }) {
  const { t } = useTranslation();
  if (isMissing) return <NotFoundPage />;
  if (!isError) return <PagePlaceholder shape="story" />;
  return (
    <PageContainer className="pt-8 pb-16">
      <Notice tone="error">{t('website.readFailed')}</Notice>
    </PageContainer>
  );
}
