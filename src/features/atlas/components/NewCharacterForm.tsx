/**
 * NewCharacterForm: the name, the story and "Create character" (S1-E21-10; drawn by DESIGN on
 * 1 January 2027).
 *
 * Nothing is saved before the button is pressed: "New character" in the Story Atlas saves at once,
 * and somebody who only tries a name must not find it in their story later. A writer without a
 * story starts one first, and the name travels along in the address.
 * Who shows it: NewCharacterPage. What it calls: useStoryCast → create_story_character(); the new
 * character's sheet then opens.
 * Errors: an empty name is said under the field, which takes the focus; the free plan's limit shows
 * the Premium note and keeps the name; anything else asks the writer to try again.
 */
import { useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { useNamesLinks } from '@/features/names/hooks/useNamesLinks';
import { useNamesTranslation } from '@/features/names/registerNamesTranslations';
import { freeLimitHint } from '@/features/premium/api/premium';
import { FreeLimitRefusal } from '@/features/premium/components/FreeLimitRefusal';
import { useMissingField } from '@/lib/forms/useMissingField';
import { longestCharacterName, newStoryForCharacterPath } from '@/lib/newCharacterAddress';

import { refusalHintOf } from '../api/checkedAnswer';
import { newItemState } from '../hooks/useFocusNewItem';
import { useStoryCast } from '../hooks/useStoryCast';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { StoryForCharacter, type StoryChoice } from './StoryForCharacter';

/** The name field, which takes the focus when it is empty. */
const nameFieldId = 'new-character-name';

/** What stopped the character: nothing, the free plan's limit or anything else. */
type Failure = 'none' | 'freeLimit' | 'other';

/** What the form needs. */
interface NewCharacterFormProps {
  /** The name somebody picked, or ''. */
  firstName: string;
  /** The writer's stories, the one edited last first. */
  stories: StoryChoice[];
  /** The story that is chosen at the start; '' without one. */
  firstStorySlug: string;
}

/**
 * The name, the chosen story and the press that makes the character.
 *
 * @param props - what the form starts with
 * @returns the answers, how to change them, what went wrong and the press
 */
function useNewCharacter({ firstName, firstStorySlug }: NewCharacterFormProps) {
  const navigate = useNavigate();
  const [name, setName] = useState(firstName);
  const [pickedSlug, setPickedSlug] = useState('');
  // Until the writer picks one, the first story counts as it stands now: right after somebody starts
  // their first story, the page can open with the older, empty list for a moment.
  const storySlug = pickedSlug || firstStorySlug;
  const [failure, setFailure] = useState<Failure>('none');
  const [isCreating, setIsCreating] = useState(false);
  const cast = useStoryCast(storySlug);
  const missingName = useMissingField(name.trim() === '', nameFieldId);

  /** Changes an answer; what went wrong before no longer counts. */
  const changing =
    (change: (value: string) => void) =>
    (value: string): void => {
      setFailure('none');
      change(value);
    };

  /** Makes the character and opens its sheet; a failure keeps everything as it is. */
  async function create(event: FormEvent) {
    event.preventDefault();
    setIsCreating(true);
    setFailure('none');
    try {
      const characterId = await cast.create(name.trim());
      await navigate(`/plan/s/${storySlug}/characters/${characterId}`, { state: newItemState });
    } catch (error) {
      setFailure(refusalHintOf(error) === freeLimitHint ? 'freeLimit' : 'other');
      setIsCreating(false);
    }
  }

  return {
    name,
    setName: changing(setName),
    storySlug,
    setStorySlug: changing(setPickedSlug),
    failure,
    isCreating,
    isNameMissing: missingName.isShown,
    submit: missingName.submitWhenReady((event: FormEvent) => void create(event)),
  };
}

/** The buttons: on a phone as wide as the box and under each other, as drawn. */
const buttonsClass =
  'mt-2 flex flex-col items-center gap-3 sm:flex-row sm:gap-6 max-sm:[&>:first-child]:w-full';

/**
 * The main button and the way back to the names.
 *
 * @param props.name - the name as it stands, which a new story brings back
 * @param props.hasStory - false for a writer without a story, who starts one first
 * @param props.isCreating - true while the character is being made
 * @returns the two actions
 */
function FormActions(props: { name: string; hasStory: boolean; isCreating: boolean }) {
  const { t } = useNamesTranslation();
  const linkTo = useNamesLinks();
  return (
    <div className={buttonsClass}>
      {props.hasStory ? (
        <Button type="submit" disabled={props.isCreating}>
          {t('use.create')}
        </Button>
      ) : (
        <Link to={newStoryForCharacterPath(props.name.trim())} className={buttonClassName()}>
          {t('use.startStory')}
        </Link>
      )}
      <Link to={linkTo()} className={buttonClassName({ variant: 'text' })}>
        {t('use.pickAnother')}
      </Link>
    </div>
  );
}

/**
 * Renders the form.
 *
 * @param props - the name and the stories it starts with
 * @returns the form
 */
export function NewCharacterForm(props: NewCharacterFormProps) {
  const { t } = useNamesTranslation();
  const { t: tAtlas } = useAtlasTranslation();
  const form = useNewCharacter(props);
  const hasStory = props.stories.length > 0;
  return (
    // "grid-cols-1" lets the column get narrower than a text field is by itself, at 320 px.
    <form noValidate onSubmit={form.submit} className="grid grid-cols-1 gap-5">
      <TextInput
        id={nameFieldId}
        label={t('use.name')}
        value={form.name}
        maxLength={longestCharacterName}
        autoComplete="off"
        errorMessage={form.isNameMissing ? tAtlas('characters.nameRequired') : undefined}
        onChange={(event) => form.setName(event.target.value)}
      />
      {hasStory ? (
        <StoryForCharacter
          stories={props.stories}
          pickedSlug={form.storySlug}
          onPick={form.setStorySlug}
        />
      ) : (
        <p className="m-0 type-body text-ink">{t('use.noStory')}</p>
      )}
      <FormActions name={form.name} hasStory={hasStory} isCreating={form.isCreating} />
      <div aria-live="polite" className="empty:hidden">
        {form.failure === 'other' && (
          <Notice tone="error">{tAtlas('characters.createFailed')}</Notice>
        )}
        {form.failure === 'freeLimit' && <FreeLimitRefusal kind="characters" />}
      </div>
    </form>
  );
}
