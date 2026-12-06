/**
 * ReadSideColumn: the Read page's 400 px side column (NEWLOOK-4, board A04 of the website new
 * look, approved by Robert on 4 Dec 2026, 19:39 UTC; kit `.hm-side`, 20 px between its boxes).
 *
 * What it shows, top to bottom, the way board A04 draws it:
 * - for a member: the yellow Writing card (the chapter saved last, "Keep writing", "Also in
 *   drafts"), the same card Home shows (HomeWritingCard, board A01);
 * - for a member: Continue reading, up to three 96 px covers with their places and "Library"
 *   (HomeSideContinue, starting from the first story, since Read has no New chapter block);
 * - for everyone: Writers to follow this week (ReadWritersToFollow).
 * The board's 300 × 250 box ad under them is left out: a page has at most two ad slots (decided
 * 17 Oct 2026, 11:53), and Read's two are the wide banners among the rows (docs/board-fixes.md).
 * Each box hides itself while it has nothing to show, so a visitor sees the writers only.
 * Who shows it: DiscoverPage, beside the rows from 1200 px and under them below that.
 * What it calls: useSession, HomeWritingCard, HomeSideContinue and ReadWritersToFollow.
 */
import { useSession } from '@/features/auth/hooks/useSession';
import { HomeSideContinue } from '@/features/hub/components/HomeSideContinue';
import { HomeWritingCard } from '@/features/hub/components/HomeWritingCard';

import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ReadWritersToFollow } from './ReadWritersToFollow';

/**
 * Renders the column.
 *
 * @returns the side column
 */
export function ReadSideColumn() {
  const { t } = useDiscoveryTranslation();
  const { userId } = useSession();
  const isMember = userId !== null;
  return (
    <aside aria-label={t('discover.sideLabel')} className="flex min-w-0 flex-col gap-5">
      {isMember && <HomeWritingCard />}
      {isMember && <HomeSideContinue skipFirst={false} />}
      <ReadWritersToFollow />
    </aside>
  );
}
