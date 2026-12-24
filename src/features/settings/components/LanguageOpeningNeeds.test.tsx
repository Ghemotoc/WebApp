/**
 * Tests for what a language still lacks before it opens (story S1-E18-04).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { LanguageOpeningCheck, LanguageRow } from '../api/marketsAdmin';
import type { MarketsAdminState } from '../hooks/useMarketsAdmin';
import { registerSettingsTranslations } from '../registerSettingsTranslations';

import { LanguagesList } from './LanguagesList';

/** Danish as it arrives: closed, with one gap of every kind unless a test says otherwise. */
const danish: LanguageRow = { code: 'da', status: 'closed', isInterface: true, moderators: 0 };
const everythingMissing: LanguageOpeningCheck = {
  code: 'da',
  missingWordLists: ['names', 'comments'],
  countriesWithoutHelp: ['DK'],
  areReportTextsChecked: false,
  missingNames: 230,
};
const change = vi.fn(() => Promise.resolve());

/** Renders the list with one language beside English. */
function showDanish(language: LanguageRow, check: LanguageOpeningCheck) {
  const english: LanguageRow = { code: 'en', status: 'open', isInterface: true, moderators: 2 };
  const state = {
    languages: [english, language],
    openingChecks: [{ ...everythingMissing, code: 'en' }, check],
    failedChange: null,
    changeFailure: null,
    isChanging: false,
    change,
  } as unknown as MarketsAdminState;
  const i18n = createI18n('en');
  registerSettingsTranslations(i18n);
  render(
    <I18nextProvider i18n={i18n}>
      <LanguagesList state={state} />
    </I18nextProvider>,
  );
}

describe('what a language lacks before it opens', () => {
  beforeEach(() => change.mockClear());

  it('lists every missing thing, and nothing for English', () => {
    showDanish(danish, everythingMissing);
    expect(screen.getAllByText('Missing before it opens')).toHaveLength(1);
    for (const line of [
      'Word list for usernames and pen names',
      'Word list for the kind-words nudge',
      'Help numbers: Denmark',
      '230 names of tags, genres and moods',
      'A moderator who reads it',
      'A check of the report texts',
    ]) {
      expect(screen.getByText(line)).toBeInTheDocument();
    }
  });

  it('says when nothing is missing', () => {
    showDanish(
      { ...danish, moderators: 1 },
      {
        code: 'da',
        missingWordLists: [],
        countriesWithoutHelp: [],
        areReportTextsChecked: true,
        missingNames: 0,
      },
    );
    expect(screen.getByText('Nothing is missing. It can open.')).toBeInTheDocument();
  });

  it('records the check of the report texts', () => {
    showDanish(danish, everythingMissing);
    fireEvent.click(screen.getByRole('switch', { name: 'Report texts checked in Danish' }));
    expect(change).toHaveBeenCalledWith({ kind: 'reportTexts', code: 'da', isChecked: true });
  });

  it('keeps the check while the language is open', () => {
    showDanish({ ...danish, status: 'open' }, everythingMissing);
    expect(screen.getByRole('switch', { name: 'Report texts checked in Danish' })).toBeDisabled();
  });
});
