/**
 * useNewStoryForm: the new story form's state, checks and the create call (story S1-E3-01).
 *
 * A story started for a character's name (?from=character&name=Ylva) goes back to that name
 * (S1-E21-10).
 * Who calls it: NewStoryPage. What it calls: the zod schema (src/schemas/story.ts) to check the
 * answers, then api/stories.ts → create_story(); on success the writer's story list is refreshed,
 * who can read it and "Set in" are saved (saveNewStoryExtras(), CALM-9 board D02), chapter one is
 * made (api/chapters.ts → create_chapter(), S1-E3-02a) and the editor opens on it;
 * a story made from Story Atlas (?from=plan) opens on its plan instead (S1-E17-01); a story made
 * from the Write card of the home page's sketch (?from=sketch) gets the sketch as chapter 1
 * (api/keptSketch.ts → start_chapter_from_kept_sketch(), KEEPIT-1); "Create and import a file" opens
 * the import instead of making chapter one (S1-E3-31).
 * Errors: each field's mistake is a translation key; 'not_active' and a failed call become a
 * plain message at the top of the form. The wizard (CALM-9) checks the basics on "Next" with
 * checkFields(), and opens the first step with a mistake when Create finds one.
 */
import { useMutation, useQueryClient, type QueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate, useSearchParams, type NavigateFunction } from 'react-router';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { promptIdFrom, startStoryFromPrompt } from '@/features/hub/api/hubPrompts';
import { genresFromPromptAddress } from '@/lib/promptLibrary';
import { hubPromptsKey } from '@/features/hub/hooks/useHubPrompts';
import { newStorySchema, type NewStoryInput } from '@/schemas/story';
import { trackEvent } from '@/lib/analytics/track';
import { nameFromAddress, newCharacterPath } from '@/lib/newCharacterAddress';
import { useUnsavedWarning } from '@/lib/forms/useUnsavedWarning';

import { createChapter, type CreateChapterResult } from '../api/chapters';
import { startChapterFromKeptSketch } from '../api/keptSketch';
import { createStory, saveNewStoryExtras } from '../api/stories';

import { toStoryFieldErrors, type StoryAnswers, type StoryFieldErrors } from './storyAnswers';
import { keptSketchKey } from './useKeptSketch';
import { myStoriesKey } from './useMyStories';

/**
 * The language a new story starts in: the language the writer is using the site in, so a
 * writer on the English site starts in English (tester feedback, 29 Nov 2026: "The story
 * language defaulted to Romanian on the UK English site"). Only the base language counts
 * ("en-GB" becomes "en"), because the story's language list holds ISO 639-1 codes; with no
 * interface language yet, Romanian (the first market).
 *
 * @param interfaceLanguage - i18next's resolved language, such as "en" or "ro"; may be undefined
 * @returns a two-letter language code
 */
export function startingStoryLanguage(interfaceLanguage: string | undefined): string {
  // Step 1: keep only the part before a region ("en-GB" → "en").
  const baseLanguage = (interfaceLanguage ?? '').split('-')[0]?.toLowerCase() ?? '';
  // Step 2: a two-letter code is used as it is; anything else falls back to Romanian.
  return /^[a-z]{2}$/.test(baseLanguage) ? baseLanguage : 'ro';
}

/**
 * What the form starts with: the writer's interface language (startingStoryLanguage()), no category picked (the writer
 * chooses one; Robert, 27 Nov 2026, 18:05 UTC: "It shouldn't be preselected by default"), a
 * fresh story ID, the defaults a new story gets (Ongoing, comments on; S1-E3-05) and no labels
 * ticked (S1-E3-06).
 *
 * @param languageCode - the story language to start with
 * @returns the empty answers
 */
export function emptyAnswers(languageCode: string): StoryAnswers {
  return {
    storyId: crypto.randomUUID(),
    title: '',
    blurb: '',
    languageCode,
    // FORMS-1: empty until the writer picks; the schema says "Choose a category" otherwise.
    categorySlug: '',
    tags: [],
    cover: { kind: 'automatic' },
    completionStatus: 'ongoing',
    // NEW-1: a new story is public; the writer can change it in the story's settings.
    visibility: 'public',
    // GAPS-15: a new story reads on the web and in the app; the choice is in its settings.
    isAppOnly: false,
    hiddenInCountries: [],
    // CALM-9 (board D02): "Set in" starts empty; the writer adds countries in step 2.
    setInCountries: [],
    genreSlugs: [],
    moodSlugs: [],
    commentsEnabled: true,
    // MUST-1a: the database starts a writer under 18 at Followers only; the new story form
    // doesn't show the setting (docs/board-fixes.md), so this is only the form's own default.
    commentAudience: 'everyone',
    // CALM-8: a new story starts without a pause of new comments (it is set in its settings).
    commentPause: null,
    quoteCardsEnabled: true,
    pictureSharingEnabled: true,
    // IDEAS-1c: our default card colour; the writer can pick one in the story's settings.
    cardColour: null,
    // The rating and the AI answer have no default: the writer must pick them (S1-E3-06).
    rating: null,
    isFanFiction: false,
    isParody: false,
    dealsWithAbuseOrCoercion: false,
    contentNote: '',
    aiDisclosure: null,
    // SPONSORS-f: none until the writer picks 16+ or 18+.
    ratingReasons: [],
  };
}

/**
 * Ties the new story to its prompt (GAPS-12c), with one more try when the call fails. The story is
 * already made, so a failure here must not lose it: the writer goes on, and the next page tells
 * them the story has no prompt tag (PromptNotSavedNotice, S1-E11-105).
 *
 * @param queryClient - to refresh the hub's prompt counts
 * @param storySlug - the new story's address
 * @param promptId - the prompt the writer started from, or null
 * @returns false when the story should have a prompt and has none
 */
async function rememberPrompt(
  queryClient: QueryClient,
  storySlug: string,
  promptId: string | null,
): Promise<boolean> {
  if (promptId === null) return true;
  const tie = async () => startStoryFromPrompt(await requireClient(), storySlug, promptId);
  try {
    // A lost connection often comes back at once, so a failed call gets a second try.
    const isTied = await tie().catch(tie);
    await queryClient.invalidateQueries({ queryKey: hubPromptsKey });
    return isTied;
  } catch (error) {
    // Also said in the console, for whoever debugs it.
    console.warn('The story was made, but its prompt was not saved.', error);
    return false;
  }
}

/**
 * Saves the wizard's answers create_story() doesn't take (who can read it, "Set in"; CALM-9).
 *
 * @returns false when that didn't work, so the page can send the writer to the story's settings
 */
async function saveExtrasSafely(storySlug: string, input: NewStoryInput): Promise<boolean> {
  try {
    return (await saveNewStoryExtras(await requireClient(), storySlug, input)) === 'ok';
  } catch (error) {
    console.warn(
      'The story was made, but who can read it or where it is set was not saved.',
      error,
    );
    return false;
  }
}

/** Why the story wasn't made: a key under the form's foot (NewStoryFormFoot). */
export type NewStoryFormError = 'notActive' | 'adultNeeds18' | 'createFailed';

/** The form's reason for each refusal the database answers (createStory()). */
const formErrorFor = { not_active: 'notActive', adult_needs_18: 'adultNeeds18' } as const;

/**
 * Makes chapter one: from the kept home page sketch when the writer came from its card (KEEPIT-1),
 * else empty. A sketch that is already gone (deleted on another device) gives an empty chapter.
 *
 * @param storySlug - the new story's address
 * @param fromSketch - true when the form was opened with ?from=sketch
 * @returns create_chapter()'s outcomes
 */
async function makeChapterOne(
  storySlug: string,
  fromSketch: boolean,
): Promise<CreateChapterResult> {
  const client = await requireClient();
  if (fromSketch) {
    const started = await startChapterFromKeptSketch(client, storySlug);
    if (started.outcome === 'ok' || started.outcome === 'not_active') return started;
    if (started.outcome === 'not_found') return started;
  }
  return createChapter(client, storySlug);
}

/**
 * Makes chapter one straight away and opens the editor on it (board 4.2's "Create and write
 * chapter one"); if that fails the story is still there on Your writing, which says so.
 *
 * @param navigate - the router's navigate
 * @param storySlug - the new story's address
 * @param how.fromSketch - true when chapter one starts from the kept home page sketch
 * @param how.promptNotSaved - true when the next page must say the prompt was not saved
 */
async function openChapterOne(
  navigate: NavigateFunction,
  storySlug: string,
  { fromSketch, promptNotSaved }: { fromSketch: boolean; promptNotSaved: boolean },
) {
  try {
    const chapter = await makeChapterOne(storySlug, fromSketch);
    if (chapter.outcome === 'ok') {
      await navigate(`/write/s/${storySlug}/c/${chapter.code}`, { state: { promptNotSaved } });
      return;
    }
  } catch {
    // Fall through to the list: the story exists and "Write chapter one" is there.
  }
  await navigate('/write', {
    state: { createdSlug: storySlug, chapterFailed: true, promptNotSaved },
  });
}

/**
 * The mistakes among some of the answers (one wizard step's), as translation keys.
 *
 * @param answers - every answer so far
 * @param fields - the answers to look at
 * @returns one message key per field with a mistake; empty when they are all right
 */
function mistakesIn(
  answers: StoryAnswers,
  fields: readonly (keyof StoryAnswers)[],
): StoryFieldErrors {
  const result = newStorySchema.safeParse(answers);
  if (result.success) return {};
  const issues = result.error.issues.filter((issue) =>
    fields.some((field) => field === issue.path[0]),
  );
  return toStoryFieldErrors(issues);
}

/**
 * The answers as they are sent: a book of poems shows no genres and no "Set in" (board D17), so
 * any picked before the writer switched to Poetry are left out rather than saved unseen.
 *
 * @param answers - every answer so far
 * @returns the answers to check and send
 */
function answersToSend(answers: StoryAnswers): StoryAnswers {
  if (answers.categorySlug !== 'poetry') return answers;
  return { ...answers, genreSlugs: [], setInCountries: [] };
}

/**
 * What the writer came from, read from the page's address: Story Atlas (?from=plan, S1-E17-01),
 * a character's name that waits for a story (?from=character, S1-E21-10), the Write card of the
 * home page's sketch (?from=sketch, KEEPIT-1) or the hub's "Write from this
 * prompt" (?prompt=<ID>, GAPS-12c).
 */
function useWhereStoryStarted() {
  const [searchParams] = useSearchParams();
  return {
    /** Where a story made for Story Atlas opens; null for one that opens in the editor. */
    atlasPathAfter: (storySlug: string) => {
      const from = searchParams.get('from');
      if (from === 'plan') return `/plan/s/${storySlug}`;
      if (from !== 'character') return null;
      return newCharacterPath(nameFromAddress(searchParams.get('name')), storySlug);
    },
    startedFromSketch: searchParams.get('from') === 'sketch',
    promptId: promptIdFrom(searchParams.get('prompt')),
    // S1-E11-138: a film or audio prompt starts the story with the genre that sets its layout.
    startGenres: genresFromPromptAddress(searchParams.get('genre')),
  };
}

/** The import page of a new story, which brings its chapters (S1-E3-31). */
function importPath(storySlug: string): string {
  return `/write/s/${storySlug}/import`;
}

/** What is sent: the answers, and whether the import opens afterwards. */
interface CreateRequest {
  input: NewStoryInput;
  opensImport: boolean;
}

/**
 * Keeps the answers, checks them and creates the story.
 *
 * @returns answers, set (changes one field), errors, formError ('notActive' | 'adultNeeds18' | 'createFailed'
 *   | null), submit, isSubmitting
 */
export function useNewStoryForm() {
  const { i18n } = useTranslation();
  // The story starts in the language the writer reads the site in (only on the first render).
  const { atlasPathAfter, startedFromSketch, promptId, startGenres } = useWhereStoryStarted();
  const [answers, setAnswers] = useState<StoryAnswers>(() => ({
    ...emptyAnswers(startingStoryLanguage(i18n.resolvedLanguage ?? i18n.language)),
    genreSlugs: startGenres,
  }));
  const [errors, setErrors] = useState<StoryFieldErrors>({});
  const [formError, setFormError] = useState<NewStoryFormError | null>(null);
  // Nothing is saved before the last step, so a reload asks first once something is typed (S1-E3-22).
  const [hasAnswers, setHasAnswers] = useState(false);
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const navigate = useNavigate();

  const create = useMutation({
    mutationFn: async ({ input }: CreateRequest) => createStory(await requireClient(), input),
    onSuccess: async (result, { input, opensImport }) => {
      // Step 3: a read-only account gets the plain message; a new story goes to the list.
      if (result.outcome !== 'ok') return setFormError(formErrorFor[result.outcome]);
      await queryClient.invalidateQueries({ queryKey: myStoriesKey(userId) });
      // A story started from "Write from this prompt" remembers its prompt (GAPS-12c), before
      // anything below can send the writer elsewhere.
      const promptNotSaved = !(await rememberPrompt(queryClient, result.slug, promptId));
      // Step 3b (CALM-9): who can read it and "Set in". The story exists already, so if this
      // fails the writer goes to its settings, where both show as saved and can be set again.
      if (!(await saveExtrasSafely(result.slug, input))) {
        await navigate(`/write/s/${result.slug}/settings`, { state: { promptNotSaved } });
        return;
      }
      // The category only, never the story (docs/analytics-events.md).
      trackEvent('story_created', { category: input.categorySlug });
      // Step 4: the import opens instead of the editor when the writer asked for it (S1-E3-31).
      // A story made from Story Atlas opens on its plan's at-a-glance page (S1-E17-01), and one made
      // for a character's name goes back to the name, with this story chosen (S1-E21-10).
      const otherPage = opensImport ? importPath(result.slug) : atlasPathAfter(result.slug);
      if (otherPage !== null) return navigate(otherPage);
      // Step 5: chapter one (from the kept sketch when the writer came from its card), and the
      // editor opens on it; the Write card goes once the sketch is used.
      await openChapterOne(navigate, result.slug, {
        fromSketch: startedFromSketch,
        promptNotSaved,
      });
      if (startedFromSketch)
        await queryClient.invalidateQueries({ queryKey: keptSketchKey(userId) });
    },
    onError: () => setFormError('createFailed'),
  });

  useUnsavedWarning(hasAnswers && !create.isSuccess);

  /** Changes one answer and clears that field's error, so the message goes as the writer fixes it. */
  function set<Field extends keyof StoryAnswers>(field: Field, value: StoryAnswers[Field]) {
    setAnswers((current) => ({ ...current, [field]: value }));
    setErrors((current) => ({ ...current, [field]: undefined }));
    setHasAnswers(true);
  }

  /**
   * Checks only the fields given (one wizard step's), showing their mistakes.
   *
   * @param fields - the answers the step asks for
   * @returns true when none of them has a mistake
   */
  function checkFields(fields: readonly (keyof StoryAnswers)[]): boolean {
    const stepErrors = mistakesIn(answers, fields);
    setErrors(stepErrors);
    return Object.keys(stepErrors).length === 0;
  }

  /**
   * Checks every answer; sends them only when all are right.
   *
   * @param opensImport - true for "Create and import a file"
   * @returns the fields with a mistake (empty when the answers were sent)
   */
  function submit(opensImport: boolean): (keyof StoryAnswers)[] {
    // Step 1: the shared rules; the database checks them again (architecture 1.7.1).
    const result = newStorySchema.safeParse(answersToSend(answers));
    if (!result.success) {
      const fieldErrors = toStoryFieldErrors(result.error.issues);
      setErrors(fieldErrors);
      return Object.keys(fieldErrors) as (keyof StoryAnswers)[];
    }
    // Step 2: send.
    setFormError(null);
    create.mutate({ input: result.data, opensImport });
    return [];
  }

  return { answers, set, errors, formError, checkFields, submit, isSubmitting: create.isPending };
}
