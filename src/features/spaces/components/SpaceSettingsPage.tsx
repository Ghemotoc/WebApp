/**
 * SpaceSettingsPage: "Space settings", at /spaces/:spaceSlug/settings (bundle FORUMS-2, part a;
 * story S1-E8-06: the owner can change the name, rules and banner and who can post or join).
 *
 * Who shows it: the router; "Space settings" on the space's header links here, for its owner.
 * What it shows: the same form as a new space, filled in, and "Your changes are saved." after
 * saving, for anyone holding the settings power (the owner, a moderator given it, or our
 * moderation team; part b, S1-E8-07), then the Logo card (G8b) and the Banner picture card
 * (part c) for the same people while picture uploads are on. The page title is "Space settings"
 * in the side column of the settings layout (SpaceToolsLayout, board F10, NEWLOOK-9b), with the
 * menu of the space's pages and "How it shows in lists"; the boxes fill the main column, the
 * form's (About, Look, Who can join and post, then Save changes) first, then the logo and banner
 * picture, the welcome note, Moderators and Hand the space over. Under them, the Moderators card for the owner and our
 * moderation team (SpaceModeratorsCard). In a class space (bundle CLASSES, part a; S1-E8-11), the
 * class invite card for anyone holding the members power (ClassInviteCard). Part b adds, in a
 * class space, the members still waiting to read (ClassWaitingCard, same power) and the lock at the
 * end of the school year (ClassLockCard, the settings power) and archiving it for good (ClassArchiveCard, CLASSES-d). Anyone else is told only the owner can change it; the
 * database checks again. A new name keeps the space's address, so links to it still work.
 * What it calls: useSpace → space_page(); useUpdateSpace → update_space(); SpaceLogoCard; SpaceBannerPictureCard;
 * SpaceModeratorsCard; ClassInviteCard; ClassWaitingCard; ClassLockCard; ClassArchiveCard; and the
 * teacher's ClassSchoolCard (BOOKS-8b), ClassAboutCard ("How a class space starts", moved here from
 * the class page by BOOKS-8b), ClassPointsSettingsCard and ClassGradeCard (the class's school year; CLASS-POINTS; S1-E8-15) and
 * ClassCertificatesCard (CLASSES-e, S1-E8-12); SpaceWelcomeNoteCard → set_space_welcome_note(),
 * the welcome note new members see once (bundle 14d IDEAS-3, part d), for the settings power.
 */
import { useState } from 'react';
import { useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { ClassCertificatesCard } from '@/features/certificates/components/ClassCertificatesCard';
import { ClassGradeCard } from '@/features/class-competitions/components/ClassGradeCard';
import { ClassPointsSettingsCard } from '@/features/class-points/components/ClassPointsSettingsCard';

import type { Space, SpaceSettings } from '../api/spaces';
import { useSpace, useUpdateSpace } from '../hooks/useSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassArchiveCard } from './ClassArchiveCard';
import { ClassInviteCard } from './ClassInviteCard';
import { ClassAboutCard } from './ClassAboutCard';
import { ClassLockCard } from './ClassLockCard';
import { ClassSchoolCard } from './ClassSchoolCard';
import { ClassWaitingCard } from './ClassWaitingCard';
import { SpaceBannerPictureCard } from './SpaceBannerPictureCard';
import { SpaceForm } from './SpaceForm';
import { SpaceHandoverCard } from './SpaceHandoverCard';
import { SpaceLogoCard } from './SpaceLogoCard';
import { SpaceModeratorsCard } from './SpaceModeratorsCard';
import { SpaceNotFound } from './SpaceNotFound';
import { SpaceToolsLayout } from './SpaceToolsLayout';
import { SpaceWelcomeNoteCard } from './SpaceWelcomeNoteCard';

/**
 * A space's settings as the form holds them (the rules one a line).
 *
 * @param space - the space
 * @returns the settings
 */
function settingsOf(space: Space): SpaceSettings {
  return {
    name: space.name,
    description: space.description,
    rules: space.rules.join('\n'),
    posting: space.posting,
    joining: space.joining,
    readers: space.readers,
    banner: space.banner,
    icon: space.icon,
  };
}

/**
 * The form, for the space's owner.
 *
 * @param props.space - the space
 * @returns the form's boxes (About, Look, Who can join and post) and the saved note
 */
function SettingsForm({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const updating = useUpdateSpace(space.slug);
  const [isSaved, setIsSaved] = useState(false);

  /** Saves the settings, then says so. */
  async function save(settings: SpaceSettings) {
    setIsSaved(false);
    await updating.run(settings);
    setIsSaved(true);
  }

  return (
    <div className="flex flex-col gap-4">
      <div aria-live="polite">{isSaved && <Notice tone="success">{t('form.saved')}</Notice>}</div>
      <SpaceForm
        initial={settingsOf(space)}
        ageGroup={space.ageGroup ?? '16_plus'}
        ownName={space.name}
        isClass={space.kind === 'class'}
        submitLabel={t('form.save')}
        onSubmit={save}
        failure={updating.failure}
        isRunning={updating.isRunning}
        cancelTo={`/spaces/${space.slug}`}
      />
    </div>
  );
}

/**
 * A class space's own cards: the invite code and who is waiting (the members power) and the lock
 * (the settings power). Nothing for an open space.
 *
 * @param props.space - the space
 * @returns the cards the viewer may use
 */
function ClassCards({ space }: { space: Space }) {
  if (space.kind !== 'class') return null;
  const { canInvite, canManage } = space.viewer;
  return (
    <>
      {canInvite && <ClassInviteCard space={space} />}
      {canInvite && <ClassWaitingCard space={space} />}
      {canManage && <ClassLockCard space={space} />}
      {canManage && <ClassArchiveCard space={space} />}
      {space.viewer.membership === 'owner' && <TeacherClassCards space={space} />}
    </>
  );
}

/**
 * The cards only the class's teacher gets: the school, class points, the school year, how a
 * class space starts and certificates.
 *
 * @param props.space - the class
 * @returns the cards
 */
function TeacherClassCards({ space }: { space: Space }) {
  return (
    <>
      <ClassSchoolCard space={space} />
      <ClassPointsSettingsCard slug={space.slug} />
      <ClassGradeCard slug={space.slug} />
      <ClassAboutCard space={space} />
      <ClassCertificatesCard slug={space.slug} />
    </>
  );
}

/**
 * The logo and the banner picture (G8b and FORUMS-2c), for the settings power.
 *
 * @param props.space - the space
 * @returns the two cards
 */
function SpacePictureCards({ space }: { space: Space }) {
  return (
    <>
      <SpaceLogoCard space={space} />
      <SpaceBannerPictureCard space={space} />
    </>
  );
}

/**
 * The class cards, the settings form and the Moderators card, each for whoever may use it.
 *
 * @param props.space - the space
 * @returns the cards, or "only the owner" for someone who may use none
 */
function SettingsCards({ space }: { space: Space }) {
  const { t } = useSpacesTranslation();
  const { canManage, canAppoint } = space.viewer;
  const canInvite = space.kind === 'class' && space.viewer.canInvite;
  if (!canManage && !canAppoint && !canInvite) {
    return <Notice tone="info">{t('form.notOwner')}</Notice>;
  }
  return (
    <>
      <ClassCards space={space} />
      {canManage && <SettingsForm key={space.slug} space={space} />}
      {canManage && <SpacePictureCards space={space} />}
      {canManage && <SpaceWelcomeNoteCard key={`welcome-${space.slug}`} space={space} />}
      {canAppoint && <SpaceModeratorsCard space={space} />}
      {/* IDEAS-3e: only the owner may hand the space over. */}
      {space.viewer.canHandOver && <SpaceHandoverCard space={space} />}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the form, "only the owner" or a "not here" note
 */
export function SpaceSettingsPage() {
  const { t } = useSpacesTranslation();
  const { spaceSlug = '' } = useParams();
  const read = useSpace(spaceSlug);
  const space = read.data;
  return (
    <PageContainer className="flex flex-col gap-6 pt-10 pb-20">
      {read.isError && <Notice tone="error">{t('space.loadFailed')}</Notice>}
      {space === null && <SpaceNotFound />}
      {space !== undefined && space !== null && (
        // Board F10 (NEWLOOK-9b): the settings layout, the space's side column on the left.
        <SpaceToolsLayout
          space={space}
          title={t('space.settings')}
          crumb={t('sections.settings')}
          intro={t('form.editIntro')}
        >
          <SettingsCards space={space} />
        </SpaceToolsLayout>
      )}
    </PageContainer>
  );
}
