/**
 * ContentsWorldLinks: the way from inside a chapter to the parts of the plan the writer shares,
 * such as the characters and the map (story S1-E21-05).
 *
 * Before, those links stood only on the story's own page, and a reader needs "Who is this?" in
 * chapter 12. They sit at the top of Contents, above the chapters, because Contents is in the bar
 * at every moment of a chapter, and the bar gets no extra button. Each opens the same readers'
 * page as the story page's cards. That page asks the database what this reader has reached, so a
 * character who shows from chapter 8 stays hidden in chapter 5: no rule is written here.
 * Nothing shows while the writer shares nothing.
 * On a phone the links stand in one line that swipes, so they leave the room to the chapters; from
 * 600 px they wrap (S1-E21-11, DESIGN).
 * Who uses it: ChapterContentsPlace, so it is fetched only when Contents is opened. What it
 * calls: lib/publicPlanAreas.ts, sharedAreaIcons.ts and useLinkSideSpace. Its name for a screen reader is the heading
 * of the page the links open, "The story's world", and never "Shared by the writer", because a
 * classic has a plan too. The words are in reading.json (storyPage.world).
 */
import { useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { PublicPlan } from '@/features/atlas/api/publicPlan';
import { areaPaths, readerPlanBase } from '@/features/atlas/lib/publicPlanAreas';
import { cn } from '@/lib/utils';

import { useLinkSideSpace } from '../hooks/useLinkSideSpace';
import type { LinkSideSpace } from '../lib/linkSideSpace';
import { sharedAreaIcons } from '../lib/sharedAreaIcons';

/**
 * On a phone: one line to the edges of the sheet (its padding is 16 px), so the last link in view is
 * cut and shows that there is more. The 4 px above and below leave room for the focus ring. No
 * scrollbar shows, and a link that gets the focus scrolls into view. From 600 px: lines that wrap.
 */
const linkLineClass = [
  '-mx-4 -my-1 flex list-none gap-2 overflow-x-auto overscroll-x-contain tmc-noscroll px-4 py-1',
  'min-[600px]:m-0 min-[600px]:flex-wrap min-[600px]:overflow-visible min-[600px]:p-0',
].join(' ');

/** The classes of each space that lib/linkSideSpace.ts can choose. */
const sideSpaceClasses: Record<LinkSideSpace, string> = {
  12: 'px-3',
  16: 'px-4',
  20: 'px-5',
  24: 'px-6',
};

/**
 * Renders a small link for each part the writer shares.
 *
 * @param props.plan - what this reader sees of the plan: undefined while it loads or when reading
 *   it failed, null when the reader may not read it
 * @returns the links, or null without a plan and when nothing is shared (the chapters below work
 *   without it, so no error shows here)
 */
export function ContentsWorldLinks({ plan }: { plan: PublicPlan | null | undefined }) {
  const { t } = useTranslation('reading');
  if (!plan || plan.areas.length === 0) return null;
  return <WorldLinkLine plan={plan} label={t('storyPage.world.heading')} />;
}

/**
 * The links themselves, apart from the question above, so they are on the page when they are measured.
 *
 * @param props.plan - what this reader sees of the plan
 * @param props.label - the name of the links for a screen reader
 * @returns the links
 */
function WorldLinkLine({ plan, label }: { plan: PublicPlan; label: string }) {
  const { t } = useTranslation('reading');
  const listRef = useRef<HTMLUListElement>(null);
  const sideSpace = useLinkSideSpace(listRef);
  return (
    // Named for a screen reader only: on the screen the links say it themselves, and in Romanian
    // and Swedish a heading would repeat the words of one of them.
    <nav aria-label={label}>
      <ul ref={listRef} className={linkLineClass}>
        {plan.areas.map((area) => (
          <li key={area} className="flex-none min-[600px]:max-w-full min-[600px]:flex-initial">
            <Link
              to={`${readerPlanBase(plan.storySlug)}/${areaPaths[area]}`}
              className={buttonClassName(
                { variant: 'secondary', size: 'small' },
                cn('whitespace-nowrap text-ink-heading', sideSpaceClasses[sideSpace]),
              )}
            >
              <ActionIcon name={sharedAreaIcons[area]} size={16} />
              {t(`storyPage.world.areas.${area}`)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}
