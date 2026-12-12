/**
 * MarketingPage: /plan/s/:storySlug/marketing, a story's marketing notes in Story Atlas (story
 * S1-E17-29; redrawn by user stories bundle 6, story 6.13, board E32).
 *
 * The Story Atlas top bar and the heading, then, as board E32 draws them (NEWLOOK-8b), "The
 * pitch" and "Getting it out" on the paper (the writer's notes, each saving by itself) and, in
 * AtlasFrame's side column, the plum "Back cover" and the "QR code" box. Below 1440 px the side
 * column sits under the paper. The logline and publishing route are written
 * on At a glance and the genre and audience in the story's settings, so they are only read here,
 * for the back cover. Only the writer sees any of it.
 * Who calls it: src/app/router.tsx (loaded only when a writer opens it). What it calls:
 * useStoryPlan → story_plan() (the title and logline); useStoryMarketing → story_marketing() and
 * update_story_marketing(); MarketingFields, BackCoverPreview (signed with the writer's name from
 * useMyNames) and StoryQrCard; useScrollToHash for a field opened from a search result;
 * useMyStories for the top bar.
 */
import { useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import type { MarketingNotes } from '../api/marketing';
import type { StoryPlanPage } from '../api/storyPlans';
import { useScrollToHash } from '../hooks/useScrollToHash';
import { useStoryMarketing } from '../hooks/useStoryMarketing';
import { useStoryPlan } from '../hooks/useStoryPlan';
import { writeAddressFor } from '../lib/writeAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasPageHeading } from './AtlasPageHeading';
import { AtlasFrame } from './AtlasFrame';
import { BackCoverPreview } from './BackCoverPreview';
import { MarketingFields } from './MarketingFields';
import { StoryQrCard } from './StoryQrCard';

/**
 * The paper's content: the heading and the two groups of fields (board E32).
 *
 * @returns the heading and MarketingFields
 */
function MarketingBody({ slug, notes }: { slug: string; notes: MarketingNotes }) {
  const { t } = useAtlasTranslation();
  const { save } = useStoryMarketing(slug);
  // "#atlas-marketing-<field>" (from a search result) brings that field into view.
  useScrollToHash(true);
  return (
    <>
      <AtlasPageHeading title={t('marketing.heading')} />
      <MarketingFields slug={slug} notes={notes} saveNote={save} />
    </>
  );
}

/**
 * The side column (board E32, NEWLOOK-8b): the back cover as it would print, then the QR code
 * box, 16 px apart. AtlasFrame puts it beside the paper from 1440 px and under it below that.
 *
 * @returns BackCoverPreview and StoryQrCard
 */
function MarketingSide({
  slug,
  page,
  notes,
}: {
  slug: string;
  page: StoryPlanPage;
  notes: MarketingNotes;
}) {
  // The name the back cover is signed with: the pen name, or the username without one.
  const { names } = useMyNames();
  const writerName = names?.penName ?? names?.handle ?? '';
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <BackCoverPreview
        slug={slug}
        text={{
          title: page.story.title,
          logline: page.plan.logline,
          blurb: notes.back_cover_blurb,
          comparableTitles: notes.comparable_titles,
          writerName,
        }}
      />
      <StoryQrCard slug={slug} />
    </div>
  );
}

/** The plain messages: signed out, a failed read or a story that isn't the writer's. */
function MarketingMessages({
  isSignedIn,
  loadFailed,
  isNotFound,
}: {
  isSignedIn: boolean;
  loadFailed: boolean;
  isNotFound: boolean;
}) {
  const { t } = useAtlasTranslation();
  return (
    <>
      {!isSignedIn && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {isNotFound && <Notice tone="error">{t('notFound')}</Notice>}
    </>
  );
}

/**
 * The side column once both reads have answered, else nothing.
 *
 * @returns MarketingSide, or undefined while the plan or the notes are missing
 */
function marketingSideFor(
  slug: string,
  page: StoryPlanPage | null | undefined,
  notes: MarketingNotes | null | undefined,
) {
  if (!page || !notes) return undefined;
  return <MarketingSide slug={slug} page={page} notes={notes} />;
}

/**
 * Renders the page.
 *
 * @returns the Marketing page, a wait or a plain message
 */
export function MarketingPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '' } = useParams();
  const { userId, isKnown } = useSession();
  const plan = useStoryPlan(storySlug);
  const marketing = useStoryMarketing(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);
  // The page needs both reads; either one saying "not the writer's" means not found.
  const isNotFound = plan.page === null || marketing.notes === null;
  const title = plan.page ? t('marketing.documentTitle', { title: plan.page.story.title }) : null;

  if (!isKnown) return <PagePlaceholder />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="marketing"
      showsChrome={userId !== null}
      aside={marketingSideFor(storySlug, plan.page, marketing.notes)}
    >
      <title>{title ?? t('homeDocumentTitle')}</title>
      <MarketingMessages
        isSignedIn={userId !== null}
        loadFailed={plan.loadFailed || marketing.loadFailed}
        isNotFound={isNotFound}
      />
      {plan.page && marketing.notes && <MarketingBody slug={storySlug} notes={marketing.notes} />}
    </AtlasFrame>
  );
}
