/**
 * Small rules about the text a case keeps (story S1-E10-40): its dates, its rating in words, and which
 * earlier words a decision may quote.
 *
 * Who calls it: CaseKeptTextPanel, KeptTextQuoteField, DecisionForm and CasePage. It calls nothing.
 */
import type { TFunction } from 'i18next';

import type { CaseKeptText, KeptLine, KeptVersion } from '../api/caseKeptText';
import type { QueueCase } from '../api/moderationQueue';
import { dateLocaleFor } from '../../../lib/romania-time';

/** The longest quote a statement of reasons takes (the database's limit). */
export const quoteLimit = 1000;

/** The ratings as the database keeps them; staff read "Everyone", "Young Adult" or "Adult". */
const ratings = ['all_ages', '13_plus', '16_plus', '18_plus'] as const;

/**
 * A moment as the case page writes it.
 *
 * @param isoTime - the database's time
 * @param language - the page's language
 * @returns for example "26 Dec 2026, 12:40"
 */
export function keptAtText(isoTime: string, language: string): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(new Date(isoTime));
}

/**
 * The words of a line as staff read them: a rating by its name, anything else as it was written.
 *
 * @param line - the line
 * @param t - the moderation translator
 * @returns the words
 */
export function wordsToShow(line: KeptLine, t: TFunction<'moderation'>): string {
  const rating = ratings.find((known) => line.field === 'rating' && known === line.words);
  return rating === undefined ? line.words : t(`pictures.ratings.${rating}`);
}

/** What the decision form needs to ask which text the decision is about. */
export interface QuotableText {
  versions: KeptVersion[];
  /** False when the words may not be repeated: the form then asks to describe them. */
  mayQuote: boolean;
  /** True in a safeguarding case: the letter then names only the rule (Nora, SAFETY, 26 Dec 2026). */
  isChildSafety: boolean;
}

/**
 * Whether the decision form asks which text the decision is about: only when the text was changed or
 * deleted after the report (Laura, LEGAL, 26 Dec 2026; DSA art. 17(3)(b)).
 *
 * Never quoted: a private message, because the other person's details can be in it (Vera, PRIVACY,
 * 23 Dec 2026), words that are illegal to repeat, and any words in a safeguarding case, so the person
 * never learns which words we have (Nora, SAFETY, 26 Dec 2026). The database refuses the same ones.
 *
 * @param theCase - the case
 * @param text - its texts, or null
 * @returns the kept versions, or null when the form has nothing to ask
 */
export function quotableTextOf(
  theCase: Pick<QueueCase, 'itemType' | 'source' | 'topReason' | 'isSafeguarding'>,
  text: CaseKeptText | null,
): QuotableText | null {
  if (text === null || text.versions.length === 0) return null;
  if (!text.hasChanged && !text.isDeleted) return null;
  const isIllegalToRepeat =
    theCase.source === 'authority_order' || theCase.topReason === 'terrorism';
  const isChildSafety =
    theCase.isSafeguarding ||
    theCase.topReason === 'threat_to_minor' ||
    theCase.topReason === 'child_sexual_content';
  return {
    versions: text.versions,
    isChildSafety,
    mayQuote: theCase.itemType !== 'message' && !isIllegalToRepeat && !isChildSafety,
  };
}

/** What the moderator chose: a kept version's ID, one of the two words, or nothing yet. */
export interface QuoteChoice {
  textId: string;
  words: string;
}

/** The choices beside the kept versions: the decision is about the text of now, or is described. */
export const otherQuoteChoices = ['now', 'described'] as const;

/**
 * What is missing in the answer to "Which text is the decision about?".
 *
 * @param quotable - what the form asks about, or null
 * @param choice - the answer so far
 * @returns the problem, or null
 */
export function quoteProblem(
  quotable: QuotableText | null,
  choice: QuoteChoice,
): 'text_missing' | 'words_missing' | null {
  if (quotable === null || !quotable.mayQuote) return null;
  if (choice.textId === '') return 'text_missing';
  const isKeptVersion = quotable.versions.some((version) => version.id === choice.textId);
  return isKeptVersion && choice.words.trim() === '' ? 'words_missing' : null;
}

/**
 * The quote to send with the decision.
 *
 * @param quotable - what the form asks about, or null
 * @param choice - the answer
 * @returns the kept version and the words, or undefined when the decision quotes nothing
 */
export function quoteToSend(
  quotable: QuotableText | null,
  choice: QuoteChoice,
): QuoteChoice | undefined {
  if (quotable === null || !quotable.mayQuote) return undefined;
  if (!quotable.versions.some((version) => version.id === choice.textId)) return undefined;
  return { textId: choice.textId, words: choice.words.trim() };
}
