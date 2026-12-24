/**
 * The Norwegian (Bokmål) interface text, in one built file (S1-E18-01). What it holds and why it is one file:
 * textByNamespace.ts. Who calls it: src/lib/i18n-loading.ts, only for somebody who reads in it.
 */
import { rememberLanguageTexts } from '../otherLanguageTexts';
import { textByNamespace } from './textByNamespace';

/** Every Norwegian (Bokmål) text file; the emails' and the AI file's words stay on the server. */
const files = import.meta.glob<Record<string, unknown>>(
  ['../../locales/nb/*.json', '!**/email.json', '!**/llms.json'],
  { eager: true, import: 'default' },
);

/** The text of each namespace, by its name. */
export const text = textByNamespace(files);

// The search titles read their words without i18next (S1-E18-02).
rememberLanguageTexts('nb', text);
