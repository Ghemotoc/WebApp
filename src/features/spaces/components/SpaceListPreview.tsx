/**
 * SpaceListPreview: "How it shows in lists" for a space that exists, at the foot of the side
 * column of its settings, members and log pages (boards F10 to F12, NEWLOOK-9b).
 *
 * The box shows the space's row as the Spaces page draws it: the 64 px tile (the logo once it
 * passed its check, otherwise the banner colour), the name, one meta line (members, who posts,
 * the owner) and the description. Create a space draws its own preview from what is typed
 * (NewSpaceSide).
 * Who shows it: SpaceToolsLayout. What it calls: SpaceTile and MetaLine.
 */
import { MetaLine } from '@/components/ui/MetaLine';
import { nameOf } from '@/features/forums/lib/forumPeople';

import type { Space } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { SpaceTile } from './SpaceTile';

/**
 * Renders the box.
 *
 * @param props.space - the space
 * @returns the preview box
 */
export function SpaceListPreview({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  // Step 1: the meta line's facts, as on the space's row in a list.
  const posting = t(space.posting === 'members' ? 'card.postingMembers' : 'card.postingAnyone');
  const owner = nameOf(space.owner, t('row.ownerDeleted'));
  const facts = [
    { text: t('space.members', { count: space.memberCount }) },
    { text: posting },
    { text: `${t('space.ownerLine')} ${owner}` },
  ];
  // Step 2: the box.
  return (
    <section
      aria-labelledby="space-list-preview"
      className="flex flex-col gap-4 rounded-card bg-surface px-5 py-5"
    >
      <h2 id="space-list-preview" className="eyebrow m-0">
        {t('form.previewTitle')}
      </h2>
      <div className="flex items-start gap-4">
        <SpaceTile space={space} />
        <div className="flex min-w-0 flex-col gap-1">
          <p className="m-0 type-label font-semibold break-words text-ink-heading">{space.name}</p>
          <MetaLine facts={facts} />
        </div>
      </div>
      {space.description.trim() !== '' && (
        <p className="m-0 type-body break-words">{space.description}</p>
      )}
    </section>
  );
}
