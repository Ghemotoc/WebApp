/**
 * StorySettingsPage: a story's settings, board 4.2 in edit mode plus "The whole story" from
 * board 4.4 (story S1-E3-05).
 *
 * Who shows it: the router, at /write/s/:storySlug/settings; the "Story settings" button on
 * Your writing leads here.
 * What it shows (board D07 of the new look, NEWLOOK-7a): StorySettingsSide on the left from
 * 1024 px (breadcrumb, heading, the menu of boxes and a small live preview), and the form's eight
 * boxes beside it in the board's order: The basics (title, blurb, language, category, genres,
 * set in, tags, and the prompt it was started from, S1-E11-105), Cover (the cover, its look and title font, and the rank badges it shows,
 * CMS-1g), Rating and labels, Comments and sharing (who can comment, Pause new comments, CALM-8,
 * the sharing switches, the cards' colour and the paragraphs in Guess the title, S1-E11-114), Status and who reads it (Ongoing | Completed and
 * StoryWhoCanReadSection), Where it shows, Languages and class (StoryLanguagesRow, sharing with
 * a class, CLASSES part c, and a contest, S1-E11-15) and Delete story; then Save changes, Cancel
 * (which puts every answer back) and "Changes apply when Save changes is pressed.". A cover made
 * in Canva in another tab shows up by itself when the writer comes back (ArrivedCoverNote,
 * IDEAS-2d).
 * What it calls: useMyStories (the story), useStorySettingsForm (answers, checks,
 * update_my_story()), DeleteStoryControl (delete_my_story(), restore_my_story()),
 * StorySettingsSide and StorySettingsBox.
 */
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { coverLookOf } from '@/components/covers/automaticCover';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { displayName } from '@/features/account/lib/nameRules';
import { StoryContestCard } from '@/features/contests/components/StoryContestCard';
import { StoryClassCard } from '@/features/spaces/components/StoryClassCard';
import { GuessGameRow } from '@/features/guess-game/components/GuessGameRow';
import { RankBadgePicker } from '@/features/tags/components/RankBadgePicker';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { WritingLanguageContext } from '@/lib/writing-language';

import type { MyStory } from '../api/stories';
import { useMyStories } from '../hooks/useMyStories';
import { useStoryFormOptions } from '../hooks/useStoryFormOptions';
import { useStorySettingsForm } from '../hooks/useStorySettingsForm';

import { AdultClosedNote } from './AdultClosedNote';
import { ArrivedCoverNote } from './ArrivedCoverNote';
import { CategoryTagsSection } from './CategoryTagsSection';
import { CoverLookPicker } from './CoverLookPicker';
import { CoverSection } from './CoverSection';
import { DeleteStoryControl } from './DeleteStoryControl';
import { PromptNotSavedNotice } from './PromptNotSavedNotice';
import { StoryBasicsSection } from './StoryBasicsSection';
import { StoryLabelsSection } from './StoryLabelsSection';
import { StoryLanguagesRow } from './StoryLanguagesRow';
import { StoryPromptField } from './StoryPromptField';
import { StorySettingsBox } from './StorySettingsBox';
import { StorySettingsSide } from './StorySettingsSide';
import { StoryCommentsSection, StoryStatusField } from './StoryStatusSection';
import { StoryWhereItShowsSection } from './StoryWhereItShowsSection';
import { StoryWhoCanReadSection } from './StoryWhoCanReadSection';

/** The message under the save button for each outcome. */
function SaveOutcome({ outcome }: { outcome: ReturnType<typeof useStorySettingsForm>['outcome'] }) {
  const { t } = useTranslation('writing');
  if (outcome === null) return null;
  if (outcome === 'saved') return <Notice tone="success">{t('settings.saved')}</Notice>;
  if (outcome === 'not_active') return <Notice tone="warning">{t('newStory.notActive')}</Notice>;
  if (outcome === 'adult_needs_18')
    return <Notice tone="warning">{t('labels.adultNeeds18')}</Notice>;
  return <Notice tone="error">{t('settings.saveFailed')}</Notice>;
}

/**
 * The row under the boxes (board D07): Save changes, Cancel and "Changes apply when Save changes
 * is pressed.", which becomes "You have unsaved changes." once something changed (read out, as it
 * is a live region), and the outcome of the last save above them.
 */
function SaveRow({ form }: { form: ReturnType<typeof useStorySettingsForm> }) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex flex-col gap-3 border-t border-hairline pt-4">
      <SaveOutcome outcome={form.outcome} />
      <ButtonRow>
        <Button type="submit" disabled={form.isSaving}>
          {form.isSaving ? t('settings.saving') : t('settings.save')}
        </Button>
        <Button variant="secondary" onClick={form.discard}>
          {t('settings.cancel')}
        </Button>
        <p aria-live="polite" className="m-0 type-meta text-ink-muted">
          {form.isDirty ? t('settings.unsaved') : t('settings.applyNote')}
        </p>
      </ButtonRow>
    </div>
  );
}

/**
 * The page once the story is known (board D07): the side column (breadcrumb, heading, the menu of
 * boxes and the preview) and the form's boxes beside it from 1024 px; under 1024 px the column
 * sits above the boxes.
 */
function SettingsForm({ story, penName }: { story: MyStory; penName: string }) {
  const form = useStorySettingsForm(story);
  return (
    <div className="grid grid-cols-1 items-start gap-8 min-[1024px]:grid-cols-[260px_minmax(0,860px)] min-[1024px]:gap-14">
      <StorySettingsSide story={story} answers={form.answers} penName={penName} />
      {/* The boxes follow the language chosen in the form, before it is saved (S1-E3-29). */}
      <WritingLanguageContext value={form.answers.languageCode}>
        <SettingsFields story={story} penName={penName} form={form} />
      </WritingLanguageContext>
    </div>
  );
}

/**
 * The cover: the drawn designs and uploads, its look and title font (CALM-4) and the note when a
 * new upload has arrived.
 *
 * @returns the cover's parts of the form
 */
function CoverFields({
  story,
  penName,
  form,
}: {
  story: MyStory;
  penName: string;
  form: ReturnType<typeof useStorySettingsForm>;
}) {
  return (
    <>
      {/* Board D07: the five looks first, then the backgrounds, then Canva and Upload. */}
      <CoverLookPicker story={story} formCoverKind={form.answers.cover.kind} />
      <CoverSection
        storyId={story.id}
        title={form.answers.title}
        penName={penName}
        cover={form.answers.cover}
        onChange={(cover) => form.set('cover', cover)}
        canUpload
        look={coverLookOf(story)}
        isPreviewShown={false}
      />
      {form.arrivedCoverPath !== null && (
        <ArrivedCoverNote story={{ id: story.id, slug: story.slug, title: story.title }} />
      )}
    </>
  );
}

/** The form's boxes in board D07's order, then the save row. */
function SettingsFields({
  story,
  penName,
  form,
}: {
  story: MyStory;
  penName: string;
  form: ReturnType<typeof useStorySettingsForm>;
}) {
  const { t } = useTranslation('writing');
  const options = useStoryFormOptions();
  return (
    <form
      className="flex min-w-0 flex-col gap-6"
      onSubmit={(event) => {
        event.preventDefault();
        form.submit();
      }}
    >
      {options.loadFailed && <Notice tone="error">{t('errors.loadFailed')}</Notice>}
      <StorySettingsBox id="settings-basics" heading={t('settingsNav.basics')}>
        <StoryBasicsSection
          answers={form.answers}
          errors={form.errors}
          languages={options.languages}
          set={form.set}
        />
        <CategoryTagsSection
          answers={form.answers}
          errors={form.errors}
          categories={options.categories}
          set={form.set}
        />
        <StoryPromptField slug={story.slug} />
      </StorySettingsBox>
      <StorySettingsBox id="settings-cover" heading={t('settingsNav.cover')}>
        <CoverFields story={story} penName={penName} form={form} />
        <RankBadgePicker slug={story.slug} />
      </StorySettingsBox>
      <LaterBoxes story={story} form={form} />
      <SaveRow form={form} />
    </form>
  );
}

/** The boxes after the cover: rating, comments, status, where it shows, languages, delete. */
function LaterBoxes({
  story,
  form,
}: {
  story: MyStory;
  form: ReturnType<typeof useStorySettingsForm>;
}) {
  const { t } = useTranslation('writing');
  return (
    <>
      <StorySettingsBox
        id="settings-rating"
        heading={t('settingsNav.rating')}
        hint={t('settingsNav.ratingHint')}
      >
        <StoryLabelsSection answers={form.answers} errors={form.errors} set={form.set} />
      </StorySettingsBox>
      <StorySettingsBox id="settings-comments" heading={t('settingsNav.comments')}>
        <StoryCommentsSection
          answers={form.answers}
          set={form.set}
          pausedUntil={story.commentsPausedUntil}
        />
        {/* S1-E11-114: paragraphs in the home page's game; saved on a page of its own. */}
        <GuessGameRow slug={story.slug} />
      </StorySettingsBox>
      <StorySettingsBox id="settings-status" heading={t('settingsNav.status')}>
        <StoryStatusField answers={form.answers} set={form.set} />
        <StoryWhoCanReadSection answers={form.answers} set={form.set} />
      </StorySettingsBox>
      <StorySettingsBox id="settings-where" heading={t('settingsNav.where')}>
        <StoryWhereItShowsSection answers={form.answers} set={form.set} />
      </StorySettingsBox>
      <StorySettingsBox id="settings-languages" heading={t('settingsNav.languages')}>
        <StoryLanguagesRow story={story} />
        <StoryClassCard slug={story.slug} />
        <StoryContestCard slug={story.slug} />
      </StorySettingsBox>
      <StorySettingsBox
        id="settings-delete"
        heading={t('settingsNav.delete')}
        hint={t('settingsNav.deleteHint')}
      >
        <DeleteStoryControl story={story} />
      </StorySettingsBox>
    </>
  );
}

/** What goes under the heading: a wait, a plain message, or the form. */
function SettingsBody({
  writing,
  story,
  penName,
}: {
  writing: ReturnType<typeof useMyStories>;
  story: MyStory | undefined;
  penName: string;
}) {
  const { t } = useTranslation('writing');
  if (!writing.isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  // A visitor goes straight to log in and comes back here (Robert, 12 Dec 2026).
  if (!writing.isSignedIn) return <SignInRedirect />;
  if (story === undefined) return <Notice tone="error">{t('settings.notFound')}</Notice>;
  return (
    <>
      <PromptNotSavedNotice />
      <AdultClosedNote story={story} />
      <SettingsForm story={story} penName={penName} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the settings screen, a wait, or a plain message
 */
export function StorySettingsPage() {
  const { t } = useTranslation('writing');
  const { storySlug = '' } = useParams();
  const writing = useMyStories();
  const { names } = useMyNames();
  const penName = names === null ? '' : (displayName(names.handle, names.penName) ?? '');
  const story = writing.stories.find((candidate) => candidate.slug === storySlug);

  return (
    <PageContainer className="tmc-rise flex flex-col gap-8 pt-6 pb-6 lg:pt-12">
      {/* FOOTER-SEO-1: the tab names the story as soon as it is known. */}
      <title>
        {story === undefined
          ? t('settings.heading')
          : t('settings.documentTitle', { title: story.title })}
      </title>
      {/* Until the story is known the heading stands alone; then the side column carries it. */}
      {story === undefined && (
        <h1 className="m-0 type-title lg:type-display">{t('settings.heading')}</h1>
      )}
      <SettingsBody writing={writing} story={story} penName={penName} />
    </PageContainer>
  );
}
