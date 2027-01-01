/**
 * NewCharacterPage: /plan/new-character?name=Ylva, where a name from the names' pages becomes a
 * character (S1-E21-10; Robert, 1 January 2027: "A writer picks a name, and the Story Atlas opens a
 * new character with that name already filled in.").
 *
 * One small page for every case: several stories, one, none and the free plan's limit. A writer who
 * came to the names from a new character's sheet ("Find a name") goes back to that sheet instead,
 * with the name in its field, so there is never a second character. That happens only while the
 * character still has the name it started with: a name the writer chose is never written over.
 * A visitor logs in first and comes back here.
 * Who calls it: src/app/router.tsx. What it calls: useMyStories and useMyStoryPlans (the stories),
 * useStoryCast (the character that waits for a name) and NewCharacterForm.
 */
import { useCallback, useEffect, useState } from 'react';
import { Navigate, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import { useNamesTranslation } from '@/features/names/registerNamesTranslations';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { nameFromAddress } from '@/lib/newCharacterAddress';

import { suggestedNameState } from '../hooks/useFocusNewItem';
import { useMyStoryPlans } from '../hooks/useMyStoryPlans';
import { useStoryCast } from '../hooks/useStoryCast';
import {
  forgetCharacterWithoutName,
  readCharacterWithoutName,
  type CharacterWithoutName,
} from '../lib/characterWithoutName';
import { storiesInPlanOrder } from '../lib/storiesInPlanOrder';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { NewCharacterForm } from './NewCharacterForm';

/**
 * Goes back to the sheet the writer came from, or shows the page when that character is gone or
 * has a name by now.
 *
 * @param props.waiting - the character that waits for a name
 * @param props.name - the name that was picked
 * @param props.onGone - called when there is no such character any more
 * @returns a wait, or the way to the sheet
 */
function BackToSheet(props: { waiting: CharacterWithoutName; name: string; onGone: () => void }) {
  const { t } = useAtlasTranslation();
  const { waiting, name, onGone } = props;
  const { cast, loadFailed } = useStoryCast(waiting.storySlug);
  const character = cast?.characters.find(({ id }) => id === waiting.characterId);
  const stillWaits = character?.name === t('characters.newName');
  const isKnown = cast !== undefined || loadFailed;
  useEffect(() => {
    if (!isKnown) return;
    forgetCharacterWithoutName();
    if (!stillWaits) onGone();
  }, [isKnown, stillWaits, onGone]);
  if (!stillWaits) return <PagePlaceholder />;
  return (
    <Navigate
      replace
      to={`/plan/s/${waiting.storySlug}/characters/${waiting.characterId}`}
      state={suggestedNameState(name)}
    />
  );
}

/**
 * The box with the form, once the writer's stories are here.
 *
 * @param props.name - the name that was picked
 * @param props.wantedStory - the story to choose at the start, or null for the one edited last
 * @returns the box, a wait or a plain message
 */
function NewCharacterBox(props: { name: string; wantedStory: string | null }) {
  const { t } = useNamesTranslation();
  const { t: tAtlas } = useAtlasTranslation();
  const { stories, loadFailed } = useMyStories();
  const plans = useMyStoryPlans();
  if (loadFailed || plans.loadFailed) {
    return <Notice tone="error">{tAtlas('home.loadFailed')}</Notice>;
  }
  if (plans.plans === undefined) return <PagePlaceholder />;
  const choices = storiesInPlanOrder(stories, plans.plans).map(({ story }) => ({
    slug: story.slug,
    title: story.title,
  }));
  const wanted = choices.find(({ slug }) => slug === props.wantedStory) ?? choices[0];
  return (
    <section
      aria-labelledby="new-character"
      className="mx-auto w-full max-w-140 rounded-card bg-surface px-4 py-6 sm:p-10"
    >
      <h1 id="new-character" className="m-0 mb-4 type-title text-ink-heading">
        {t('use.title')}
      </h1>
      <NewCharacterForm
        firstName={props.name}
        stories={choices}
        firstStorySlug={wanted?.slug ?? ''}
      />
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the box, the way back to a sheet, a wait, or the log-in page for a visitor
 */
export function NewCharacterPage() {
  const { t } = useNamesTranslation();
  const { t: tAtlas } = useAtlasTranslation();
  const [searchParams] = useSearchParams();
  const { isSignedIn, isKnown } = useMyStories();
  const name = nameFromAddress(searchParams.get('name'));
  // Read once: the page forgets the character as soon as it knows where to go.
  const [waiting, setWaiting] = useState(() => (name === '' ? null : readCharacterWithoutName()));
  const showForm = useCallback(() => setWaiting(null), []);
  if (!isKnown) return <PagePlaceholder />;
  if (!isSignedIn) return <SignInRedirect />;
  if (waiting !== null) return <BackToSheet waiting={waiting} name={name} onGone={showForm} />;
  return (
    <PageContainer className="tmc-rise pt-4 pb-12 sm:pt-12">
      <title>{tAtlas('documentTitle', { title: t('use.title') })}</title>
      <NewCharacterBox name={name} wantedStory={searchParams.get('story')} />
    </PageContainer>
  );
}
