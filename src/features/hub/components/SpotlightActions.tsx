/**
 * SpotlightActions: the two small buttons under the writer of the week on the Writers' hub
 * (NEWLOOK-3c; board A03, kit .btn-row with two .btn-quiet.btn-s): "Read the interview", only when
 * staff added an interview link in Staff › Hub, and Follow, left out for the picked writer
 * themselves. With neither, nothing is drawn.
 * Who shows it: HubSpotlight. What it calls: FollowButton and buttonClassName.
 */
import { buttonClassName } from '@/components/ui/buttonStyles';
import { FollowButton } from '@/features/people/components/FollowButton';

import type { HubSpotlightCard } from '../api/hubSpotlight';
import { useHubTranslation } from '../registerHubTranslations';

/**
 * Renders the row.
 *
 * @param props.spotlight - the writer of the week
 * @returns the buttons, or nothing when there is neither
 */
export function SpotlightActions({ spotlight }: { spotlight: HubSpotlightCard }) {
  const { t } = useHubTranslation();
  const hasInterview = spotlight.interviewUrl !== null;
  // Nobody follows themselves: the picked writer sees the card without Follow.
  const showsFollow = !spotlight.isMe;
  if (!hasInterview && !showsFollow) return null;
  return (
    <div className="tmc-nowbox__actions flex flex-wrap items-start gap-3">
      {spotlight.interviewUrl !== null && (
        // The interview lives on another site that staff chose, so the link carries no referrer
        // and no ranking weight (CLAUDE.md rule 8 asks the same of member links).
        <a
          href={spotlight.interviewUrl}
          rel="nofollow noopener noreferrer"
          aria-label={t('hub.spotlight.interviewLabel', { name: spotlight.displayName })}
          className={buttonClassName({ variant: 'secondary', size: 'small' })}
        >
          {t('hub.spotlight.interview')}
        </a>
      )}
      {showsFollow && (
        <FollowButton
          target={{ kind: 'writer', handle: spotlight.handle }}
          targetLabel={spotlight.displayName}
          size="small"
        />
      )}
    </div>
  );
}
