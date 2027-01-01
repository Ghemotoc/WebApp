/**
 * promptTagName: which of a writing prompt's short names a reader sees as the tag of its stories
 * (S1-E11-105).
 *
 * Who calls it: StoryTagChips (the story page) and StoryPromptField (story settings). What it
 * calls: nothing. The names come from the database as one text per language.
 */

/** A prompt's short names, by language code; a language without one is left out. */
export type PromptTagNames = Partial<Record<string, string>>;

/** The prompt a story was started from, as story_prompt_json() answers it. */
export interface StoryPrompt {
  promptId: string;
  kind: 'weekly' | 'campaign' | 'library';
  names: PromptTagNames;
  /** Its page, the part after "/prompts/", for a prompt of the library; null for the others. */
  address: string | null;
}

/**
 * Turns story_prompt_json()'s answer into the app's shape.
 *
 * @param answer - the prompt as the database sent it, or null when the story has none
 * @returns the prompt, or null
 */
export function storyPromptFrom(
  answer:
    | {
        prompt_id: string;
        prompt_kind: string;
        names: PromptTagNames;
        address?: string | undefined;
      }
    | null
    | undefined,
): StoryPrompt | null {
  if (answer === null || answer === undefined) return null;
  const kinds = ['campaign', 'library'] as const;
  return {
    promptId: answer.prompt_id,
    kind: kinds.find((kind) => kind === answer.prompt_kind) ?? 'weekly',
    names: answer.names,
    address: answer.address ?? null,
  };
}

/**
 * The short name in the page's language, or the English one.
 *
 * @param names - the prompt's short names
 * @param language - the page's language, such as "sv"
 * @returns the name with the language it is in, for its lang attribute; null when the prompt has
 *   no short name, and the caller then says "Prompt of the week"
 */
export function promptTagName(
  names: PromptTagNames,
  language: string,
): { name: string; language: string } | null {
  // Step 1: the reader's own language.
  const own = names[language];
  if (own !== undefined) return { name: own, language };
  // Step 2: English, the main language.
  return names.en === undefined ? null : { name: names.en, language: 'en' };
}
