/**
 * HubSpotlight: "Writer of the week" on the Writers' hub (GAPS-12e; since NEWLOOK-3c the lilac box
 * in the side column of board A03 of the website new look, kit .nowbox).
 *
 * As the board draws it: the small capitals "Writer of the week · staff pick" (the section's
 * heading), the writer's 56 px avatar beside their name (a link to their profile) and "Poetry · 3
 * stories" (the category most of their live stories are in, and how many there are), staff's line
 * in the reading font, then "Read the interview" (only when staff added a link in Staff › Hub) and
 * Follow, both small quiet buttons. The card shows only once the writer agreed (GAPS-12e); the
 * picked writer sees it without Follow, since nobody follows themselves.
 * Who shows it: WritersHubPage. What it calls: useHubSpotlight, PersonAvatar, FollowButton and
 * SpotlightActions.
 */
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';

import type { HubSpotlightCard } from '../api/hubSpotlight';
import { useHubSpotlight } from '../hooks/useHubSpotlight';
import { useHubTranslation } from '../registerHubTranslations';

import { HubEmptySection } from './HubEmptySection';
import { SpotlightActions } from './SpotlightActions';

/**
 * "Poetry · 3 stories", or "3 stories" when the category is one this version doesn't know.
 *
 * @param props.spotlight - the writer of the week
 * @returns the meta line
 */
function SpotlightWorks({ spotlight }: { spotlight: HubSpotlightCard }) {
  const { t } = useHubTranslation();
  const count = spotlight.storyCount;
  // A category this version knows is named first; otherwise only the number shows.
  const words =
    spotlight.category === null
      ? t('hub.spotlight.works', { count })
      : t('hub.spotlight.categoryWorks', {
          count,
          category: t(`hub.spotlight.categories.${spotlight.category}`),
        });
  return <p className="m-0 type-meta text-ink-muted">{words}</p>;
}

/**
 * Renders the card.
 *
 * @returns the section, or the empty section when no writer is picked this week
 */
export function HubSpotlight() {
  const { t, i18n } = useHubTranslation();
  const { spotlight, loadFailed } = useHubSpotlight();
  if (loadFailed) return <Notice tone="error">{t('hub.spotlight.loadFailed')}</Notice>;
  // HUBMATCH-5: until staff pick a writer, the section stays with one quiet line.
  if (spotlight === null) {
    return (
      <HubEmptySection
        headingId="hub-spotlight"
        heading={t('hub.spotlight.heading')}
        size="side"
        line={t('hub.spotlight.empty')}
      />
    );
  }
  // Staff's line in the interface language.
  const reason = i18n.language === 'ro' ? spotlight.reasonRo : spotlight.reasonEn;
  return (
    <section aria-labelledby="hub-spotlight" className="tmc-nowbox flex flex-col">
      {/* The board's kicker is the section's heading, so a screen reader can jump to it. */}
      <h2 id="hub-spotlight" className="eyebrow m-0">
        {t('hub.spotlight.heading')}
      </h2>
      <div className="my-3 flex min-w-0 flex-wrap items-center gap-4">
        <PersonAvatar name={spotlight.displayName} handle={spotlight.handle} size="spotlight" />
        <div className="flex min-w-0 flex-1 basis-36 flex-col">
          <Link
            to={`/u/${encodeURIComponent(spotlight.handle)}`}
            className="type-label font-semibold wrap-anywhere text-ink-heading no-underline hover:underline"
          >
            {spotlight.displayName}
          </Link>
          <SpotlightWorks spotlight={spotlight} />
        </div>
      </div>
      <p className="tmc-note-line m-0 wrap-anywhere">{reason}</p>
      <SpotlightActions spotlight={spotlight} />
    </section>
  );
}
