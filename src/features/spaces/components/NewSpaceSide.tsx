/**
 * NewSpaceSide: the side column of "Create a space", as board F07 draws it (NEWLOOK-9b).
 *
 * From the top: the page title in the display style, the lead line, the side menu that links to
 * the form's boxes (About, Look, Who can join and post), and "How it shows in lists": a preview
 * of the space's row in a list, drawn from what is typed, with the banner colour as the tile.
 * Who shows it: NewSpacePage, through SpaceForm's `side` (the preview follows the form).
 * What it calls: SettingsAnchorMenu, MetaLine and lib/spaceLook's bannerSwatch.
 */
import { ForumIcon } from '@/components/icons/ForumIcon';
import { MetaLine } from '@/components/ui/MetaLine';
import { SettingsAnchorMenu } from '@/components/ui/SettingsAnchorMenu';

import type { SpaceSettings } from '../api/spaces';
import { spaceFormBoxIds } from '../lib/spaceFormBoxIds';
import { bannerSwatch, bannerTextColour } from '../lib/spaceLook';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * "How it shows in lists": the row the space will have on the Spaces page, before it exists.
 *
 * @param props.settings - the form's settings as they are typed
 * @returns the preview box
 */
function NewSpacePreview({ settings }: { settings: SpaceSettings }) {
  const { t } = useSpacesTranslation();
  const name = settings.name.trim() === '' ? t('form.previewName') : settings.name;
  const posting = t(settings.posting === 'members' ? 'card.postingMembers' : 'card.postingAnyone');
  return (
    <section
      aria-labelledby="new-space-preview"
      className="flex flex-col gap-4 rounded-card bg-surface px-5 py-5"
    >
      <h2 id="new-space-preview" className="m-0 type-label font-semibold text-ink-heading">
        {t('form.previewTitle')}
      </h2>
      <div className="flex items-start gap-4">
        {/* The banner colour stands in for the logo until one is uploaded and checked. */}
        <span
          aria-hidden="true"
          data-testid="new-space-preview-tile"
          className="inline-flex size-16 flex-none items-center justify-center rounded-card"
          style={{
            background: bannerSwatch(settings.banner),
            color: bannerTextColour(settings.banner, false),
          }}
        >
          <ForumIcon name={settings.icon} size={28} />
        </span>
        <div className="flex min-w-0 flex-col gap-1">
          <p className="m-0 type-label font-semibold break-words text-ink-heading">{name}</p>
          <MetaLine facts={[{ text: t('space.members', { count: 1 }) }, { text: posting }]} />
          {settings.description.trim() !== '' && (
            <p className="m-0 type-meta break-words text-ink-muted">{settings.description}</p>
          )}
        </div>
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('form.previewNote')}</p>
    </section>
  );
}

/**
 * Renders the side column.
 *
 * @param props.settings - the form's settings as they are typed, for the preview
 * @returns the title, lead, menu and preview
 */
export function NewSpaceSide({ settings }: { settings: SpaceSettings }) {
  const { t } = useSpacesTranslation();
  return (
    <>
      <header className="flex flex-col gap-2">
        <h1 className="m-0 type-display text-ink-heading">{t('form.title')}</h1>
        <p className="m-0 type-meta text-ink-muted">{t('form.lead')}</p>
      </header>
      <SettingsAnchorMenu
        label={t('form.menuLabel')}
        anchors={[
          { id: spaceFormBoxIds.about, label: t('form.aboutTitle') },
          { id: spaceFormBoxIds.look, label: t('form.lookTitle') },
          { id: spaceFormBoxIds.who, label: t('form.whoTitle') },
        ]}
      />
      <NewSpacePreview settings={settings} />
    </>
  );
}
