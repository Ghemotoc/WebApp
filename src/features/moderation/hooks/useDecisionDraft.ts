/**
 * useDecisionDraft: the answers in the decision form of a case, what is still missing in them, and
 * sending them (stories S1-E10-03a, S1-E10-04, S1-E10-06, S1-E10-40 and S1-E10-41).
 *
 * Who calls it: DecisionForm. What it calls: the decide() of useCase, through the form.
 */
import { useState, type FormEvent } from 'react';

import { errorShownByHook } from '@/lib/errorShownByHook';

import type { Decision, ModerationAction } from '../api/moderationQueue';
import { quoteProblem, quoteToSend, type QuotableText, type QuoteChoice } from '../lib/keptText';

/** What is still missing when Send is pressed. */
export type DecisionProblem =
  | 'action_missing'
  | 'days_missing'
  | 'note_missing'
  | 'message_missing'
  | 'text_missing'
  | 'words_missing'
  /** No message on a safeguarding case: asked once, then it may go without one (S1-E10-41). */
  | 'person_message_empty'
  | null;

/** What the moderator has filled in so far. */
export interface DecisionDraft {
  action: ModerationAction | null;
  /** The suspension's length, as the drop-down keeps it. */
  days: string;
  note: string;
  message: string;
  /** The kind message with "No action" on a safeguarding case (S1-E10-41). */
  personMessage: string;
  /** Which kept text the decision is about, and its words (S1-E10-40). */
  quote: QuoteChoice;
}

const emptyDraft: DecisionDraft = {
  action: null,
  days: '',
  note: '',
  message: '',
  personMessage: '',
  quote: { textId: '', words: '' },
};

/**
 * What is missing before the decision can be sent.
 *
 * @returns the first problem, or null when everything is there
 */
function findProblem(
  action: ModerationAction | null,
  days: string,
  note: string,
  message: string,
): DecisionProblem {
  if (action === null) return 'action_missing';
  if (action === 'suspend' && days === '') return 'days_missing';
  if (note.trim() === '') return 'note_missing';
  // DSA art. 17(3)(b): the statement gives the facts; "No action" sends none.
  if (action !== 'no_action' && message.trim() === '') return 'message_missing';
  return null;
}

/**
 * The words that go to the person: the facts of a statement of reasons, or with "No action" on a
 * safeguarding case the kind message (S1-E10-41).
 *
 * @returns the words, or undefined when nothing is sent
 */
function wordsForPerson(draft: DecisionDraft, canMessage: boolean): string | undefined {
  if (draft.action !== 'no_action') return draft.message.trim();
  return canMessage ? draft.personMessage.trim() || undefined : undefined;
}

/**
 * What stands between the answers and the database: something missing, or the one question about an
 * empty message (S1-E10-41). That one is no mistake, so the second press sends without a message.
 *
 * @returns the problem to show, or null when the decision can go
 */
function nextProblem(
  draft: DecisionDraft,
  quotable: QuotableText | null,
  canMessage: boolean,
  shown: DecisionProblem,
): DecisionProblem {
  const missing = findProblem(draft.action, draft.days, draft.note, draft.message);
  if (missing !== null) return missing;
  if (draft.action !== 'no_action') return quoteProblem(quotable, draft.quote);
  const isEmpty = canMessage && draft.personMessage.trim() === '';
  return isEmpty && shown !== 'person_message_empty' ? 'person_message_empty' : null;
}

/**
 * What the moderator has filled in so far, and sending it.
 *
 * @param quotable - the kept texts the decision can be about, or null (S1-E10-40)
 * @param canMessage - "No action" may carry a message to the person (S1-E10-41)
 * @param onDecide - saves the decision (useCase)
 * @returns the answers, change() for some of them, what is missing, and submit()
 */
export function useDecisionDraft(
  quotable: QuotableText | null,
  canMessage: boolean,
  onDecide: (decision: Decision) => Promise<unknown>,
) {
  const [draft, setDraft] = useState<DecisionDraft>(emptyDraft);
  const [problem, setProblem] = useState<DecisionProblem>(null);

  /** Checks for an action, the length, a note, the message and the text, then asks the database. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    const { action, days, note, quote } = draft;
    const found = nextProblem(draft, quotable, canMessage, problem);
    setProblem(found);
    if (found !== null || action === null) return;
    const decision: Decision = {
      action,
      note: note.trim(),
      suspensionDays: action === 'suspend' ? Number(days) : undefined,
      messageToPerson: wordsForPerson(draft, canMessage),
      quote: action !== 'no_action' ? quoteToSend(quotable, quote) : undefined,
    };
    // The failure is shown from the hook's state (failure in DecisionForm), so nothing is lost here.
    await onDecide(decision).catch(errorShownByHook);
  }

  /** Takes an answer. The question about an empty message starts again, because the answer may change it. */
  const change = (changes: Partial<DecisionDraft>) => {
    setDraft({ ...draft, ...changes });
    if (problem === 'person_message_empty') setProblem(null);
  };
  return { draft, change, problem, submit };
}
