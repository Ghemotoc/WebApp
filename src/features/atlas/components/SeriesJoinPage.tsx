/**
 * SeriesJoinPage: /plan/series/:seriesSlug/add/:storySlug, "What <book> brings" when a book joins
 * a series (story PREMIUM-2c, board E41 "A book joins the series").
 *
 * "Story Atlas / The Salt Mine books", the line "Adding book 2 to The Salt Mine books", the title
 * "What The Lake Under Turda brings" and the lead, then the choices (SeriesJoinForm). Make a
 * series sends the writer through each of its books in turn (?next=), and Add a story sends them
 * here for the story they added; a book with nothing of its own to bring is skipped. Nothing is
 * merged or moved until Add to the series.
 * Who calls it: src/app/router.tsx. What it calls: useSeriesJoin → series_join_choices() and
 * apply_series_join(), SeriesJoinForm, PremiumTestNotice and lib/seriesJoin.ts.
 */
import { useEffect } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';

import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { SeriesJoinChoices } from '../api/seriesJoin';
import { useSeriesJoin } from '../hooks/useSeriesJoin';
import { bringsAnything, nextJoinAddress } from '../lib/seriesJoin';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesJoinForm } from './SeriesJoinForm';

/** The page's header: breadcrumb, the line naming the series, the title and the lead. */
function SeriesJoinHeader({ choices }: { choices: SeriesJoinChoices }) {
  const { t } = useAtlasTranslation();
  const { series, book } = choices;
  return (
    <header className="flex flex-col gap-4">
      <Breadcrumb
        label={t('breadcrumb.label')}
        steps={[
          { label: t('home.heading'), to: '/plan' },
          { label: series.name, to: `/plan/series/${series.slug}` },
          { label: book.title },
        ]}
      />
      <div className="max-w-3xl">
        <p className="m-0 type-label font-semibold text-ink-muted">
          {t('series.join.eyebrow', { number: book.number, name: series.name })}
        </p>
        <h1 className="m-0 mt-2 type-title break-words text-ink-heading lg:type-display">
          {t('series.join.heading', { title: book.title })}
        </h1>
        <p className="m-0 mt-2 type-body text-ink-muted">{t('series.join.lead')}</p>
      </div>
      <PremiumTestNotice sentence={t('series.premiumSentence')} />
    </header>
  );
}

/**
 * What keeps the page from showing the choices, in plain words.
 *
 * @returns the messages that apply, or nothing
 */
function JoinProblems({
  isSignedOut,
  loadFailed,
  isNotFound,
}: {
  isSignedOut: boolean;
  loadFailed: boolean;
  isNotFound: boolean;
}) {
  const { t } = useAtlasTranslation();
  return (
    <>
      {isSignedOut && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {isNotFound && <Notice tone="error">{t('series.join.notFound')}</Notice>}
    </>
  );
}

/**
 * The books still to go after this one (?next= from Make a series) and where to go next.
 *
 * @param seriesSlug - the series' address
 * @returns the address of the next book, or of the series Atlas
 */
function useNextAddress(seriesSlug: string): string {
  const [searchParams] = useSearchParams();
  const nextSlugs = (searchParams.get('next') ?? '').split(',').filter((slug) => slug !== '');
  return nextJoinAddress(seriesSlug, nextSlugs);
}

/**
 * Renders the page.
 *
 * @returns the choices, a wait or a plain message
 */
export function SeriesJoinPage() {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const { seriesSlug = '', storySlug = '' } = useParams();
  const { userId, isKnown } = useSession();
  const { choices, loadFailed, apply } = useSeriesJoin(seriesSlug, storySlug);
  const nextAddress = useNextAddress(seriesSlug);
  // Step 1: the loaded choices, or null while loading, when not found or when there is nothing.
  const found = choices ?? null;
  const hasNothing = found !== null && !bringsAnything(found);
  const shown = hasNothing ? null : found;

  // Step 2: a book with nothing of its own to bring needs no choices: go straight on.
  useEffect(() => {
    if (hasNothing) void navigate(nextAddress, { replace: true });
  }, [hasNothing, navigate, nextAddress]);

  if (!isKnown) return <PagePlaceholder shape="text" />;
  return (
    <PageContainer className="tmc-rise flex flex-col gap-12 pt-8 pb-12">
      <JoinProblems
        isSignedOut={userId === null}
        loadFailed={loadFailed}
        isNotFound={choices === null}
      />
      {shown !== null && (
        <>
          <title>{t('series.join.documentTitle', { title: shown.book.title })}</title>
          <SeriesJoinHeader choices={shown} />
          <SeriesJoinForm
            key={`${seriesSlug}/${storySlug}`}
            choices={shown}
            apply={apply}
            onDone={() => void navigate(nextAddress)}
          />
        </>
      )}
    </PageContainer>
  );
}
