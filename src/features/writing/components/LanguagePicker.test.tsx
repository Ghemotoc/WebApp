/**
 * The writer's language field, picked by typing like Genres (story S1-E3-01; bundle RTL-2, Robert,
 * 30 Nov 2026: any ISO 639-3 language, shown "Venetian (vec)", the 10 most used story languages
 * offered while the field is empty). The tests run in Romanian, the interface's first language.
 */
import { fireEvent, screen } from '@testing-library/react';
import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';

import { worldLanguageChoices } from '@/lib/world-languages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LanguagePicker } from './LanguagePicker';

// The most used story languages come from the database; here they are fixed.
vi.mock('../hooks/useMostUsedStoryLanguages', () => ({
  useMostUsedStoryLanguages: () => ['ro', 'en', 'sv'],
}));

/** The picker with its answer kept, as the story form keeps it. */
function PickerWithAnswer({ startingCode = 'ro' }: { startingCode?: string }) {
  const [code, setCode] = useState(startingCode);
  return (
    <>
      <LanguagePicker
        id="story-language"
        label="Limba poveștii"
        choices={worldLanguageChoices('ro')}
        value={code}
        onChange={setCode}
      />
      <output data-testid="chosen">{code}</output>
    </>
  );
}

/** The search field, found by its label. */
function searchField(): HTMLInputElement {
  return screen.getByRole('combobox', { name: 'Limba poveștii' });
}

/** The labels the pop-up list offers now. */
function offeredLabels(): string[] {
  const list = document.getElementById('story-language-list');
  return Array.from(list?.querySelectorAll('option') ?? [], (option) => option.value);
}

describe('the language field', () => {
  it('shows the chosen language as "Name (code)" with a remove button', () => {
    renderWithProviders(<PickerWithAnswer />);
    expect(screen.getByText('Română (ro)')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Scoate Română (ro)' }));
    expect(screen.getByTestId('chosen')).toHaveTextContent('');
  });

  it('offers the most used story languages while the field is empty, without the chosen one', () => {
    renderWithProviders(<PickerWithAnswer />);
    expect(offeredLabels()).toEqual(['Engleză (en)', 'Suedeză (sv)']);
  });

  it('finds a language by its name, its English name or its code as the writer types', () => {
    renderWithProviders(<PickerWithAnswer />);
    fireEvent.change(searchField(), { target: { value: 'veneta' } });
    expect(offeredLabels()).toContain('Venetă (vec)');
    fireEvent.change(searchField(), { target: { value: 'Venetian' } });
    expect(offeredLabels()).toContain('Venetă (vec)');
    fireEvent.change(searchField(), { target: { value: 'lld' } });
    expect(offeredLabels()[0]).toBe('Ladin (lld)');
  });

  it('chooses a language picked from the list and clears the field', () => {
    renderWithProviders(<PickerWithAnswer />);
    fireEvent.change(searchField(), { target: { value: 'Venetă (vec)' } });
    expect(screen.getByTestId('chosen')).toHaveTextContent('vec');
    expect(searchField().value).toBe('');
  });

  it('chooses a language by its code when the writer presses Enter', () => {
    renderWithProviders(<PickerWithAnswer startingCode="" />);
    fireEvent.change(searchField(), { target: { value: 'prs' } });
    fireEvent.keyDown(searchField(), { key: 'Enter' });
    expect(screen.getByTestId('chosen')).toHaveTextContent('prs');
  });

  it('lists at most 50 matches, and says how many there are', () => {
    renderWithProviders(<PickerWithAnswer />);
    fireEvent.change(searchField(), { target: { value: 'a' } });
    expect(offeredLabels()).toHaveLength(50);
    expect(screen.getByText(/^\d[\d.]* de limbi$|^\d+ limbi$/)).toBeInTheDocument();
  });

  it('says so when no language matches', () => {
    renderWithProviders(<PickerWithAnswer />);
    fireEvent.change(searchField(), { target: { value: 'zzzz' } });
    expect(screen.getByText('Nicio limbă nu se potrivește cu „zzzz”.')).toBeInTheDocument();
  });
});
