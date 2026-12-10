/**
 * MarketingPage: /plan/s/:storySlug/marketing, a story's marketing notes in Story Atlas (story
 * S1-E17-29; redrawn by user stories bundle 6, story 6.13, board E32).
 *
 * The Story Atlas top bar and the heading, then two columns from 1024 px, as board E32 draws
 * them: on the left "The pitch" and "Getting it out" (the writer's notes, each saving by itself),
 * on the right "Back cover" (the title, logline, blurb and comparable titles) and "QR code". On
 * smaller screens the columns stack in that order. The logline and publishing route are written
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

/** The heading, the fields and the back cover, once both reads have answered. */
function MarketingBody({
  slug,
  page,
  notes,
}: {
  slug: string;
  page: StoryPlanPage;
  notes: MarketingNotes;
}) {
  const { t } = useAtlasTranslation();
  const { save } = useStoryMarketing(slug);
  // The name the back cover is signed with: the pen name, or the username without one.
  const { names } = useMyNames();
  const writerName = names?.penName ?? names?.handle ?? '';
  // "#atlas-marketing-<field>" (from a search result) brings that field into view.
  useScrollToHash(true);
  return (
    <>
      <AtlasPageHeading title={t('marketing.heading')} />
      {/* Board E32: two columns (1.2 to 1) 48 px apart from 1024 px, the sections in each
          32 px apart; one column, 32 px apart, on smaller screens. */}
      <div className="grid min-w-0 grid-cols-1 items-start gap-8 lg:gap-12 lg:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]">
        <div className="flex min-w-0 flex-col gap-8">
          <MarketingFields slug={slug} notes={notes} saveNote={save} />
        </div>
        <div className="flex min-w-0 flex-col gap-8">
          <BackCoverPreview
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
      </div>
    </>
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
    >
      <title>{title ?? t('homeDocumentTitle')}</title>
      <MarketingMessages
        isSignedIn={userId !== null}
        loadFailed={plan.loadFailed || marketing.loadFailed}
        isNotFound={isNotFound}
      />
      {plan.page && marketing.notes && (
        <MarketingBody slug={storySlug} page={plan.page} notes={marketing.notes} />
      )}
    </AtlasFrame>
  );
}
