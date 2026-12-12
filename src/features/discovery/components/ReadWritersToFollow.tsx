/**
 * ReadWritersToFollow: "Writers to follow this week" in the Read page's side column (NEWLOOK-4,
 * board A04 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; user story 1.4).
 *
 * Who shows it: DiscoverPage, in the side column under Continue reading, for members and visitors.
 * What it shows: WriterSideBox with three writers. Staff pick the writers in Stories › Featured;
 * with no pick it is the week's most followed writers (writers_to_follow_now()).
 * What it calls: useWritersToFollow (writers_to_follow_now()) and WriterSideBox.
 */
import { useWritersToFollow } from '../hooks/useWritersToFollow';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { WriterSideBox } from './WriterSideBox';

/**
 * Renders the box, or nothing while nobody is suggested.
 *
 * @returns the section or null
 */
export function ReadWritersToFollow() {
  const { t } = useDiscoveryTranslation();
  return (
    <WriterSideBox title={t('writersToFollow.title')} writers={useWritersToFollow().writers} />
  );
}
