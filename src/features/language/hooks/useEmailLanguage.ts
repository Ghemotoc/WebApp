/**
 * useEmailLanguage: the language picked for an email to somebody else, a parent or a guardian
 * (story S1-E18-01). The choices are the languages that are open, the same as the language menu.
 *
 * Who calls it: AskParentForm (consent for an under-16) and GuardianLinkForm (proof of age).
 * What it calls: useLanguageOptions(), which reads the open languages from the database.
 */
import { useState } from 'react';

import { isInterfaceLanguage, type InterfaceLanguage } from '@/schemas/interfaceLanguages';

import { useLanguageOptions, type LanguageOption } from './useLanguageOptions';

/** What a form with a language drop-down needs. */
export interface EmailLanguage {
  /** The picked language, always one of the choices. */
  language: InterfaceLanguage;
  /** Picks another; a value that isn't a language is ignored. */
  pickLanguage: (value: string) => void;
  /** The drop-down's choices, each in its own language. */
  options: LanguageOption[];
}

/**
 * Follows the picked language.
 *
 * @param firstLanguage - the language to start with: the last email's, or the interface's
 * @returns the language, the way to change it and the choices. English stands in for a language
 *   that isn't open, so nobody asks for an email in a language that was closed meanwhile
 */
export function useEmailLanguage(firstLanguage: string): EmailLanguage {
  const options = useLanguageOptions();
  const [picked, setPicked] = useState(firstLanguage);
  // The open languages arrive a moment after the page, so the pick is matched on every draw.
  const language = options.find((option) => option.value === picked)?.value ?? 'en';
  return {
    language,
    options,
    pickLanguage: (value) => {
      if (isInterfaceLanguage(value)) setPicked(value);
    },
  };
}
