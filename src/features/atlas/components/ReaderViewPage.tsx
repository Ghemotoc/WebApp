/**
 * ReaderViewPage: /plan/s/:storySlug/readers, "What readers see" in Story Atlas (story
 * S1-E17-32; redrawn by user stories bundle 6, story 6.14, board E33; new look NEWLOOK-8b).
 *
 * The Story Atlas frame with the page on white paper, as board E33 draws it: the heading with a
 * line on how sharing works and "Preview as a reader" (the page's one main button) at its right,
 * a plain note while the story isn't published, "Areas readers see" (the five switches) and
 * "Characters" (what readers see of each). The right column, "On the story page", lists what the
 * areas that are on give readers. Only the writer sees it.
 * Who calls it: src/app/router.tsx. What it calls: usePlanVisibility, usePlanPreview (whether
 * the story is published), AtlasPageHeading, PublicAreaSwitches, ReaderCharactersList,
 * ReaderStoryPageSide and AtlasFrame.
 */
import { Link, useParams } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Notice } from '@/components/ui/Notice';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

import { usePlanPreview } from '../hooks/usePlanPreview';
import { usePlanVisibility } from '../hooks/usePlanVisibility';
import { writeAddressFor } from '../lib/writeAddress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasFrame } from './AtlasFrame';
import { AtlasPageHeading } from './AtlasPageHeading';
import { PublicAreaSwitches } from './PublicAreaSwitches';
import { ReaderCharactersList } from './ReaderCharactersList';
import { ReaderStoryPageSide } from './ReaderStoryPageSide';

/** "Preview as a reader", the page's one main button, at the heading's right (board E33). */
function PreviewLink({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  return (
    <Link
      to={`/plan/s/${slug}/preview`}
      className="inline-flex h-11 items-center gap-2 rounded-field button-main px-5 type-label font-semibold no-underline"
    >
      <ActionIcon name="eye" size={18} />
      {t('readers.previewLink')}
    </Link>
  );
}

/** The page's heading, line, switches and characters, once the settings have loaded. */
function ReaderViewBody({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const { visibility, saveAreas } = usePlanVisibility(slug);
  const { preview } = usePlanPreview(slug);
  if (!visibility) return null;
  return (
    <div className="flex min-w-0 flex-col gap-8">
      <AtlasPageHeading
        title={t('readers.heading')}
        note={t('readers.intro')}
        action={<PreviewLink slug={slug} />}
      />
      {preview && !preview.isPublished && <Notice tone="info">{t('readers.notPublished')}</Notice>}
      <PublicAreaSwitches savedAreas={visibility.areas} save={saveAreas} />
      <ReaderCharactersList slug={slug} visibility={visibility} />
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the settings page, a wait or a plain message
 */
export function ReaderViewPage() {
  const { t } = useAtlasTranslation();
  const { storySlug = '' } = useParams();
  const { userId, isKnown } = useSession();
  const { visibility, loadFailed } = usePlanVisibility(storySlug);
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);
  const storyTitle = story?.title ?? '';

  if (!isKnown) return <PagePlaceholder />;
  return (
    <AtlasFrame
      slug={storySlug}
      writeAddress={writeAddressFor(story)}
      section="readers"
      showsChrome={userId !== null}
      aside={
        visibility ? <ReaderStoryPageSide slug={storySlug} visibility={visibility} /> : undefined
      }
    >
      <title>{t('readers.documentTitle', { title: storyTitle })}</title>
      {userId === null && <p className="m-0 text-ink-muted">{t('signedOut')}</p>}
      {loadFailed && <Notice tone="error">{t('loadFailed')}</Notice>}
      {visibility === null && <Notice tone="error">{t('notFound')}</Notice>}
      {visibility && <ReaderViewBody slug={storySlug} />}
    </AtlasFrame>
  );
}
