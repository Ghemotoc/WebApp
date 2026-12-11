/**
 * SpaceHeaderCard: the space's header, as board F08 of the website new look draws it (bundle
 * FORUMS-2, parts a and b; G8b; redrawn in NEWLOOK-9b; stories S1-E8-06 and S1-E8-07).
 *
 * No card: straight on the page, from the top, the banner (a 7 to 1 strip with 16 px corners:
 * SpaceBannerBand, the space's colour or its uploaded picture once the picture passed its
 * check); the name in the display type, beside the logo when there is one; one meta line (who
 * reads, the age group, who posts, "214 members" and "owner inkwolf"); the description in the
 * lead type; then the row of buttons (SpaceJoinActions: New thread, Joined or Join space, then
 * Share, Report and the moderators' links) with the line that says what joining means here.
 * The owner never sees Report (nobody reports their own space; rule 6 for everyone else).
 * "Share" (GAPS-10) opens the link, "Copy link" and a QR code; a class space has none.
 * Who shows it: SpacePage. What it calls: SpaceBannerBand, SpaceLogo, SpaceFacts,
 * SpaceJoinActions, SpaceShareButton, SpaceToolLinks, ReportButton.
 */
import { Link } from 'react-router';

import { nameOf } from '@/features/forums/lib/forumPeople';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { Space } from '../api/spaces';
import { useSpaceBannerView } from '../hooks/useSpaceBanner';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpaceBannerBand } from './SpaceBannerBand';
import { SpaceFacts } from './SpaceFacts';
import { SpaceJoinActions } from './SpaceJoinActions';
import { SpaceLogo } from './SpaceLogo';
import { SpaceShareButton } from './SpaceShareButton';
import { SpaceToolLinks } from './SpaceToolLinks';

/**
 * "owner inkwolf" at the end of the meta line, the name a link to the owner's profile.
 *
 * @param props.space - the space
 * @returns the words, or the deleted-account words when the owner is gone
 */
function SpaceOwnerFact({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const owner = space.owner;
  return (
    <span className="type-meta text-ink-muted">
      {t('space.ownerLine')}{' '}
      {owner === null ? (
        nameOf(owner, t('row.ownerDeleted'))
      ) : (
        <Link to={`/u/${owner.handle}`} className="text-link underline">
          {owner.displayName}
        </Link>
      )}
    </span>
  );
}

/**
 * Report the space, for anyone but its owner (rule 6).
 *
 * @param props.space - the space
 * @returns the Report button, or nothing for the owner
 */
function SpaceReport({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  if (space.viewer.membership === 'owner') return null;
  return (
    <ReportButton
      itemType="space"
      itemReference={space.id}
      itemLabel={t('space.reportLabel', { name: space.name })}
    />
  );
}

/**
 * The name, with the logo beside it once one is uploaded and checked (G8b).
 *
 * @param props.space - the space
 * @returns the row with the heading
 */
function SpaceTitle({ space }: { space: Space }) {
  return (
    <div className="flex min-w-0 items-center gap-4">
      <SpaceLogo space={space} size="large" />
      <h1 id="space-title" className="m-0 type-display break-words text-ink-heading">
        {space.name}
      </h1>
    </div>
  );
}

/**
 * Renders the header.
 *
 * @param props.space - the space
 * @returns the header landmark
 */
export function SpaceHeaderCard({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const picture = useSpaceBannerView(space).data ?? null;
  // A picture still being checked, waiting for a person or removed shows the colour instead.
  const pictureUrl = picture !== null && picture.state === 'visible' ? picture.url : null;
  return (
    <header aria-labelledby="space-title" className="flex flex-col items-start gap-3">
      <div className="relative aspect-[7/1] w-full overflow-hidden rounded-card border border-hairline">
        <SpaceBannerBand banner={space.banner} pictureUrl={pictureUrl} />
      </div>
      <SpaceTitle space={space} />
      <div className="flex flex-wrap items-baseline gap-x-2 gap-y-1">
        <SpaceFacts
          space={space}
          after={[{ text: t('space.members', { count: space.memberCount }) }]}
        />
        <span aria-hidden="true" className="type-meta text-ink-muted">
          ·
        </span>
        <SpaceOwnerFact space={space} />
      </div>
      {space.description !== '' && (
        <p className="m-0 max-w-[66ch] type-lead break-words text-ink-muted">{space.description}</p>
      )}
      <div className="mt-1">
        <SpaceJoinActions
          space={space}
          extras={
            <>
              <SpaceShareButton space={space} />
              <SpaceReport space={space} />
              <SpaceToolLinks space={space} />
            </>
          }
        />
      </div>
    </header>
  );
}
