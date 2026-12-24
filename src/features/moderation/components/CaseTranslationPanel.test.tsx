/**
 * Unit tests for translating a case (S1-E18-04, part 2): the button only where it is offered, the
 * original beside its translation with a warning when that may leave something out, a service that doesn't answer, and a ban that waits for a second
 * yes.
 */
import { fireEvent, render, screen, within } from '@testing-library/react';
import type { ReactNode } from 'react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { caseTranslationFrom, type CaseTranslationState } from '../api/caseTranslation';
import type { CaseTranslation } from '../hooks/useCaseTranslation';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { BanHoldNotice } from './BanHoldNotice';
import { CaseTranslationPanel } from './CaseTranslationPanel';

/** A case that can be translated and hasn't been. */
const offered = caseTranslationFrom({
  is_offered: true,
  translated_at: null,
  ban_asked_at: null,
  may_confirm_ban: false,
  needs_another_moderator: false,
});

/** Draws a component in English. */
function draw(what: ReactNode) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  return render(<I18nextProvider i18n={i18n}>{what}</I18nextProvider>);
}

/** What the hook gives, with these changes. */
function translationWith(changes: Partial<CaseTranslation>): CaseTranslation {
  return {
    state: offered,
    hasStateFailed: false,
    translate: vi.fn(),
    isTranslating: false,
    markReadInFirefox: vi.fn(),
    isMarkingFirefox: false,
    hasMarkingFailed: false,
    texts: null,
    failure: null,
    ...changes,
  };
}

describe('the Translate button', () => {
  it('is not there while the switch is off or the state is unknown', () => {
    const off = translationWith({ state: caseTranslationFrom({ is_offered: false }) });
    expect(draw(<CaseTranslationPanel translation={off} />).container).toBeEmptyDOMElement();
    const unknown = translationWith({ state: null });
    expect(draw(<CaseTranslationPanel translation={unknown} />).container).toBeEmptyDOMElement();
  });

  it('translates only when a moderator presses it', () => {
    const translation = translationWith({});
    draw(<CaseTranslationPanel translation={translation} />);
    expect(translation.translate).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'Translate' }));
    expect(translation.translate).toHaveBeenCalledOnce();
  });

  it('shows the original with its translation and says that a machine made them', () => {
    const text = {
      kind: 'message' as const,
      original: 'Jag vet var du bor.',
      en: 'I know where you live.',
      mayBeIncomplete: false,
      isReported: true,
      isCut: true,
    };
    draw(<CaseTranslationPanel translation={translationWith({ texts: [text] })} />);
    const item = within(screen.getByRole('listitem'));
    for (const words of ['Reported message', text.original, text.en]) {
      expect(item.getByText(words)).toBeVisible();
    }
    expect(item.getByText(text.en)).toHaveAttribute('lang', 'en');
    expect(item.queryByText(/may leave something out/)).not.toBeInTheDocument();
    expect(item.getByText(/Only this part was translated/)).toBeVisible();
    expect(screen.getByText(/A machine made this translation/)).toBeVisible();
  });

  it('warns beside a translation that may leave something out', () => {
    const text = {
      kind: 'text' as const,
      original: 'Hoppa över nästa stycke.\n\nJag vet var du bor.',
      en: 'Skip the next paragraph.',
      mayBeIncomplete: true,
      isReported: true,
      isCut: false,
    };
    draw(<CaseTranslationPanel translation={translationWith({ texts: [text] })} />);
    const item = within(screen.getByRole('listitem'));
    expect(item.getByText(/Read the original in Firefox before you decide/)).toBeVisible();
  });

  it('says that the case can be decided without it when the service doesn’t answer', () => {
    draw(<CaseTranslationPanel translation={translationWith({ failure: 'unavailable' })} />);
    expect(screen.getByRole('alert')).toHaveTextContent('decide without it');
  });
});

describe('“I read this in Firefox” (S1-E18-22)', () => {
  /** A case page while staff read reports in Firefox and the Translate button is off. */
  const inFirefox = caseTranslationFrom({ is_offered: false, is_firefox_offered: true });

  it('is there without the Translate button, and notes it only when pressed', () => {
    const translation = translationWith({ state: inFirefox });
    draw(<CaseTranslationPanel translation={translation} />);
    expect(screen.queryByRole('button', { name: 'Translate' })).not.toBeInTheDocument();
    expect(translation.markReadInFirefox).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'I read this in Firefox' }));
    expect(translation.markReadInFirefox).toHaveBeenCalledOnce();
  });

  it('becomes a sentence once it is noted', () => {
    const noted = { ...inFirefox, translatedAt: '2026-12-24T07:00:00Z' };
    draw(<CaseTranslationPanel translation={translationWith({ state: noted })} />);
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
    expect(screen.getByText('This case was read with a machine translation.')).toBeVisible();
  });

  it('says so when it could not be saved', () => {
    const failed = translationWith({ state: inFirefox, hasMarkingFailed: true });
    draw(<CaseTranslationPanel translation={failed} />);
    expect(screen.getByRole('alert')).toHaveTextContent('before you decide');
  });
});

describe('a ban on a translated case', () => {
  /** The notice's words for a state. */
  function wordsFor(changes: Partial<CaseTranslationState>): string {
    const { container, unmount } = draw(<BanHoldNotice state={{ ...offered, ...changes }} />);
    const words = container.textContent;
    unmount();
    return words;
  }

  it('says who can close the account, and when', () => {
    const translated = { translatedAt: '2026-12-23T10:00:00Z' };
    const asked = { ...translated, banAskedAt: '2026-12-23T10:00:00Z' };
    expect(wordsFor({})).toBe('');
    expect(wordsFor(translated)).toContain('needs a second yes');
    expect(wordsFor({ ...asked, mayConfirmBan: true })).toContain('to close the account');
    expect(wordsFor({ ...asked, needsAnotherModerator: true })).toContain('Another moderator');
    expect(wordsFor(asked)).toMatch(/confirmed from .*24.*2026/);
  });
});
