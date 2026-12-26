/**
 * useDecisionDraft: the answers in the decision form of a case, what is still missing in them, and
 * sending them (stories S1-E10-03a, S1-E10-04, S1-E10-06 and S1-E10-40).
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
  | null;

/** What the moderator has filled in so far. */
export interface DecisionDraft {
  action: ModerationAction | null;
  /** The suspension's length, as the drop-down keeps it. */
  days: string;
  note: string;
  message: string;
  /** Which kept text the decision is about, and its words (S1-E10-40). */
  quote: QuoteChoice;
}

const emptyDraft: DecisionDraft = {
  action: null,
  days: '',
  note: '',
  message: '',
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
 * What the moderator has filled in so far, and sending it.
 *
 * @param quotable - the kept texts the decision can be about, or null (S1-E10-40)
 * @param onDecide - saves the decision (useCase)
 * @returns the answers, change() for some of them, what is missing, and submit()
 */
export function useDecisionDraft(
  quotable: QuotableText | null,
  onDecide: (decision: Decision) => Promise<unknown>,
) {
  const [draft, setDraft] = useState<DecisionDraft>(emptyDraft);
  const [problem, setProblem] = useState<DecisionProblem>(null);

  /** Checks for an action, the length, a note, the message and the text, then asks the database. */
  async function submit(event: FormEvent) {
    event.preventDefault();
    const { action, days, note, message, quote } = draft;
    const isStatementSent = action !== 'no_action';
    const found =
      findProblem(action, days, note, message) ??
      (isStatementSent ? quoteProblem(quotable, quote) : null);
    setProblem(found);
    if (found !== null || action === null) return;
    const decision: Decision = {
      action,
      note: note.trim(),
      suspensionDays: action === 'suspend' ? Number(days) : undefined,
      messageToPerson: isStatementSent ? message.trim() : undefined,
      quote: isStatementSent ? quoteToSend(quotable, quote) : undefined,
    };
    // The failure is shown from the hook's state (failure in DecisionForm), so nothing is lost here.
    await onDecide(decision).catch(errorShownByHook);
  }

  const change = (changes: Partial<DecisionDraft>) => setDraft({ ...draft, ...changes });
  return { draft, change, problem, submit };
}
