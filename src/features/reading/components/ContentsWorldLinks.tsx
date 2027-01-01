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
 * Who uses it: ChapterContentsPlace, so it is fetched only when Contents is opened. What it
 * calls: lib/publicPlanAreas.ts and sharedAreaIcons.ts. Its name for a screen reader is the heading
 * of the page the links open, "The story's world", and never "Shared by the writer", because a
 * classic has a plan too. The words are in reading.json (storyPage.world).
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { PublicPlan } from '@/features/atlas/api/publicPlan';
import { areaPaths, readerPlanBase } from '@/features/atlas/lib/publicPlanAreas';

import { sharedAreaIcons } from '../lib/sharedAreaIcons';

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
  return (
    // Named for a screen reader only: on the screen the links say it themselves, and in Romanian
    // and Swedish a heading would repeat the words of one of them.
    <nav aria-label={t('storyPage.world.heading')}>
      <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
        {plan.areas.map((area) => (
          <li key={area} className="max-w-full">
            <Link
              to={`${readerPlanBase(plan.storySlug)}/${areaPaths[area]}`}
              className={buttonClassName({ variant: 'secondary', size: 'small' })}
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
