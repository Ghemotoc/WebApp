/**
 * usePromptPicker: what the card at the top of /prompts shows: a prompt, or one of the two questions
 * of "Help me pick" (S1-E11-129; notes for the builder, 31 Dec 2026, part 3).
 *
 * "Surprise me" keeps the answers, "Start again" forgets them. Nothing is stored: the answers live in
 * this page only.
 * Who calls it: PromptLibraryPage, which hands the picker to PromptCard and FindPrompt. What it
 * calls: useRandomPrompt → random_library_prompt().
 */
import { useState } from 'react';

import type { WritingKind } from '@/lib/promptLibrary';

import type { LibraryPrompt } from '../api/promptLibrary';

import { useRandomPrompt } from './usePromptLibrary';

/** What the card shows: a prompt, "What are you in the mood for?" or "What kind of story?". */
type PickerStep = 'prompt' | 'kind' | 'topic';

/** What somebody answered; null is "any". */
interface PickerAnswers {
  kind: WritingKind | null;
  topic: string | null;
}

/** Before the first answer. */
const noAnswers: PickerAnswers = { kind: null, topic: null };

/** The card's state and its presses. */
export interface PromptPicker {
  step: PickerStep;
  /** The kind that was picked, for the second question. */
  kind: WritingKind | null;
  /** The prompt on the card. */
  prompt: LibraryPrompt;
  /** True once a press brought a prompt, which is then read out. */
  isNew: boolean;
  isError: boolean;
  /** True after both questions: "Start again" shows and the prompt takes the focus. */
  hasAnswers: boolean;
  /** Another prompt with the same answers. */
  surprise: () => void;
  /** The first question, without answers. */
  start: () => void;
  /** Back to the prompt that was on the card. */
  close: () => void;
  pickKind: (kind: WritingKind) => void;
  /** The last answer; null for any topic. It brings a prompt. */
  pickTopic: (topic: string | null) => void;
}

/**
 * Follows the card.
 *
 * @param first - the random prompt the page came with
 * @returns what the card shows and what each press does
 */
export function usePromptPicker(first: LibraryPrompt): PromptPicker {
  const [step, setStep] = useState<PickerStep>('prompt');
  const [answers, setAnswers] = useState(noAnswers);
  const random = useRandomPrompt();
  const prompt = random.data ?? first;
  /** Asks for a prompt that fits, but not the one on the card. */
  const ask = (chosen: PickerAnswers) => random.mutate({ ...chosen, butNot: prompt.number });
  return {
    step,
    kind: answers.kind,
    prompt,
    isNew: random.data !== undefined,
    isError: random.isError,
    hasAnswers: step === 'prompt' && answers.kind !== null,
    surprise: () => ask(answers),
    start: () => {
      setAnswers(noAnswers);
      setStep('kind');
    },
    close: () => {
      setAnswers(noAnswers);
      setStep('prompt');
    },
    pickKind: (kind) => {
      setAnswers({ kind, topic: null });
      setStep('topic');
    },
    pickTopic: (topic) => {
      const chosen = { ...answers, topic };
      setAnswers(chosen);
      setStep('prompt');
      ask(chosen);
    },
  };
}
