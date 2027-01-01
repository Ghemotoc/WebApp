/**
 * PublicPlanStoryCard: the story beside its public plan, in the right column (NEWLOOK-8b, boards
 * E35 to E37: "the story with the reader's place and Keep reading in the side column").
 *
 * A white box, as the boards draw it: the story's cover beside its title and "<pen name> ·
 * <rating> · <N> chapters"; under them the reader's place, "Reading chapter 14 · The register",
 * with "Characters and places from later chapters stay hidden until then." and Keep reading (the
 * page's one main button), which opens the reader where they stopped. A reader with no place yet
 * (a visitor, or the writer in the preview) gets Start reading to the first chapter instead; a
 * visitor who came from a chapter gets Keep reading, back to it (S1-E21-05).
 * The cover goes through StoryCoverArt, so an uploaded picture shows only once its check has
 * passed (CLAUDE.md rule 19); it is decoration here, as the title is beside it as text.
 * Who uses it: PublicPlanPage and PlanPreviewPage. What it calls: useStoryPage (the rating and
 * the chapters), useStoryLibraryState (the reader's place), continueAddress, chapterHeading,
 * StoryCoverArt and DrawnCover.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { resolveCoverChoice } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import type { StoryPlace } from '@/features/library/api/library';
import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';
import { continueAddress } from '@/features/library/lib/places';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';
import type { StoryPageData } from '@/features/reading/api/storyPage';
import { useStoryPage } from '@/features/reading/hooks/useStoryPage';
import { chapterKeptForVisitor } from '@/features/reading/lib/placeBeforeSignIn';
import { chapterHeading } from '@/lib/chapter-kinds';
import { headingInSentence } from '@/lib/wordInSentence';

import type { PublicPlan } from '../api/publicPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The cover's width: the boards' 72 px. */
const coverWidth = 'w-18';

/** The main button's look: raspberry, 44 px, the field corner. */
const mainButton =
  'inline-flex h-11 items-center self-start rounded-field button-main px-5 type-label font-semibold no-underline';

/** The story's cover, small, beside the words. */
function CardCover({ plan }: { plan: PublicPlan }) {
  const choice = resolveCoverChoice({
    id: plan.storyId,
    coverKind: plan.coverKind,
    drawnCover: plan.drawnCover,
    coverStyle: plan.coverStyle,
    titleFont: plan.titleFont,
  });
  return (
    <div className="flex-none" data-testid="atlas-public-cover">
      <StoryCoverArt
        story={{ slug: plan.storySlug, coverKind: plan.coverKind }}
        className={coverWidth}
        drawn={
          <DrawnCover
            title={plan.storyTitle}
            penName={plan.writerName}
            choice={choice}
            size="tile"
            isDecorative
            className={coverWidth}
          />
        }
      />
    </div>
  );
}

/** "<pen name> · <rating> · <N> chapters", the rating and count once the story page answers. */
function useFactsLine(plan: PublicPlan, story: StoryPageData | null): string {
  const { t } = useAtlasTranslation();
  const { t: tWriting } = useTranslation('writing');
  if (story === null) return plan.writerName;
  const published = story.chapters.filter((chapter) => chapter.status === 'published').length;
  return [
    plan.writerName,
    tWriting(`rating.${story.labels.rating}`),
    t('publicPlan.storyCard.chapters', { count: published }),
  ].join(' · ');
}

/** "Reading chapter 14 · The register", the line on what stays hidden and Keep reading. */
function ReaderPlace({
  plan,
  story,
  place,
}: {
  plan: PublicPlan;
  story: StoryPageData | null;
  place: StoryPlace;
}) {
  const { t, i18n } = useAtlasTranslation();
  // "Chapter 14" becomes "chapter 14" inside the sentence ("Reading chapter 14").
  const heading = chapterHeading(t, place.kindPlace);
  const inSentence = headingInSentence(heading, i18n.language);
  const chapterTitle =
    story?.chapters.find((chapter) => chapter.code === place.chapterCode)?.title ?? '';
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 type-body text-ink">
        <b className="font-semibold text-ink-heading">
          {t('publicPlan.storyCard.reading', { chapter: inSentence })}
        </b>
        {chapterTitle !== '' && ` · ${chapterTitle}`}
      </p>
      <p className="m-0 type-meta text-ink-muted">{t('publicPlan.storyCard.hiddenNote')}</p>
      <Link to={continueAddress(plan.storySlug, place)} className={`${mainButton} mt-2`}>
        {t('publicPlan.storyCard.keepReading')}
      </Link>
    </div>
  );
}

/**
 * For a reader with no place in the database yet: Keep reading, back to the chapter a visitor was
 * in (kept in this browser only, S1-E21-05), or Start reading, to the first published chapter.
 */
function StartReading({ plan, story }: { plan: PublicPlan; story: StoryPageData | null }) {
  const { t } = useAtlasTranslation();
  const published = story?.chapters.filter((chapter) => chapter.status === 'published') ?? [];
  // The kept chapter counts only while readers can still open it.
  const keptCode = chapterKeptForVisitor(plan.storySlug);
  const kept = published.find((chapter) => chapter.code === keptCode);
  const target = kept ?? published[0];
  if (target === undefined) return null;
  const words = kept === undefined ? 'startReading' : 'keepReading';
  return (
    <Link to={`/s/${plan.storySlug}/${target.code}`} className={mainButton}>
      {t(`publicPlan.storyCard.${words}`)}
    </Link>
  );
}

/**
 * Renders the card.
 *
 * @param props.plan - the public plan (the story's title, cover and writer)
 * @returns the white box with the story and the reader's place
 */
export function PublicPlanStoryCard({ plan }: { plan: PublicPlan }) {
  const { t } = useAtlasTranslation();
  const { story } = useStoryPage(plan.storySlug);
  const { state } = useStoryLibraryState(plan.storySlug);
  const factsLine = useFactsLine(plan, story);
  const place = state?.place ?? null;
  return (
    <section
      aria-label={t('publicPlan.storyCard.label')}
      className="flex flex-col gap-4 rounded-card border border-border bg-editor-paper p-6"
    >
      <div className="flex min-w-0 items-start gap-4">
        <CardCover plan={plan} />
        <div className="flex min-w-0 flex-col gap-1">
          <Link
            to={`/s/${plan.storySlug}`}
            className="type-label font-semibold break-words text-ink-heading no-underline hover:underline"
          >
            {plan.storyTitle}
          </Link>
          <span className="type-meta break-words text-ink-muted">{factsLine}</span>
        </div>
      </div>
      {place === null ? (
        <StartReading plan={plan} story={story} />
      ) : (
        <ReaderPlace plan={plan} story={story} place={place} />
      )}
    </section>
  );
}
