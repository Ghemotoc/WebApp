/**
 * The languages a word list can be in: every language of the site, open or not (story S1-E18-04),
 * because a list is ready before its language opens.
 *
 * Who calls it: NameWordsSection and NudgeWordsSection. What it calls: languageNameOf().
 */
import { interfaceLanguages } from '@/schemas/interfaceLanguages';

import { languageNameOf } from './marketNames';

/** Each language under its own name ("Svenska"), as the language menus write it. */
export const wordListLanguageOptions = interfaceLanguages.map((code) => {
  const ownName = languageNameOf(code, code);
  return { value: code, label: ownName.charAt(0).toUpperCase() + ownName.slice(1), lang: code };
});
