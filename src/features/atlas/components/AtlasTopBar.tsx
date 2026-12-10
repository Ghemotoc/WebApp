/**
 * AtlasTopBar: the bar at the top of every Story Atlas page (stories S1-E17-01, S1-E17-02 and
 * S1-E17-30; redrawn in NEWLOOK-8a as boards E21 to E34 draw it, the kit's .atbar).
 *
 * One line: the breadcrumb "Writing › Story Atlas › <the story's title>", then at the right the
 * search field ("Search this story", 240 px, sent with Enter), then three quiet buttons:
 * Download (opens "Download the Atlas", PREMIUM-3, E43), Story page (the reader's page of this
 * story) and Write (the same story's chapters, so "Story Atlas" and "Write" sit side by side,
 * S1-E17 notes). The story picker moved to the left column (AtlasFrame), and New character and
 * Add a relationship moved to the pages that make them: Characters' and Relationships' own main
 * buttons, and At a glance's "First steps" card (boards E21, E22, E25). The search page has its
 * own wide bar, so the bar's field stays out there. New story lives on /plan (board E20).
 * Who uses it: AtlasFrame. What it calls: useMyStories (the title in the breadcrumb), Breadcrumb,
 * AtlasSearchBox and AtlasDownloadButton.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Breadcrumb } from '@/components/ui/Breadcrumb';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadButton } from './AtlasDownloadButton';
import { AtlasSearchBox } from './AtlasSearchBox';
import type { AtlasSection } from './AtlasSectionNav';

/** The quiet buttons' look (the kit's .btn-quiet). */
const quietButton = buttonClassName({ variant: 'secondary' });

/**
 * Renders the bar.
 *
 * @param props.slug - the story open now
 * @param props.writeAddress - where "Write" goes: the latest chapter, or the chapter list
 * @param props.section - the Story Atlas section open now, or null on the search page
 * @returns the breadcrumb, the search field and the three buttons
 */
export function AtlasTopBar({
  slug,
  writeAddress,
  section,
}: {
  slug: string;
  writeAddress: string;
  section: AtlasSection | null;
}) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 flex-wrap items-center gap-3 px-4 pt-5 min-[640px]:px-6 min-[1024px]:px-8">
      <div className="min-w-0 flex-1 basis-64">
        <AtlasBreadcrumb slug={slug} />
      </div>
      {/* The search page has its own wide bar, so the bar's field stays out there. */}
      {section !== null && <AtlasSearchBox slug={slug} />}
      <div className="flex flex-wrap items-center gap-3">
        <AtlasDownloadButton storySlug={slug} />
        <Link to={`/s/${slug}`} className={quietButton}>
          {t('switcher.storyPage')}
        </Link>
        <Link to={writeAddress} className={quietButton}>
          <ActionIcon name="pen" />
          {t('switcher.write')}
        </Link>
      </div>
    </div>
  );
}

/** "Writing › Story Atlas › <title>": where the writer is (boards E21 to E34). */
function AtlasBreadcrumb({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  const title = stories.find((story) => story.slug === slug)?.title;
  return (
    <Breadcrumb
      label={t('breadcrumb.label')}
      steps={[
        { label: t('home.writing'), to: '/write' },
        { label: t('eyebrow'), to: '/plan' },
        ...(title === undefined ? [] : [{ label: title }]),
      ]}
    />
  );
}
