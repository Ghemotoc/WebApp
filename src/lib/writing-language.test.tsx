/**
 * Tests for the language of the boxes a writer types in (S1-E3-29): with a story around them they
 * carry its language and direction, their labels don't, and a box for a number or a web address, or
 * a box outside a story, stays as it was. The pages that give the language: e2e/writing-language.spec.ts.
 */
import { screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { describe, expect, it, vi } from 'vitest';

import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { HowToFieldsEditor } from '@/features/writing/components/HowToFieldsEditor';
import { RecipeFieldsEditor } from '@/features/writing/components/RecipeFieldsEditor';
import { RenameChapterForm } from '@/features/writing/components/RenameChapterForm';
import { useHowToFields } from '@/features/writing/hooks/useHowToFields';
import { useRecipeFields } from '@/features/writing/hooks/useRecipeFields';
import { renderWithProviders } from '@/test/renderWithProviders';

import { WritingLanguageContext } from './writing-language';

/** Draws boxes on the English site, inside a story written in the given language. */
function renderInStory(language: string | null, boxes: ReactNode) {
  renderWithProviders(
    <WritingLanguageContext value={language}>{boxes}</WritingLanguageContext>,
    'en',
  );
}

/** The recipe's boxes with one step and one tip. */
function Recipe() {
  const saved = { steps: [{ text: 'Fierbe apa.' }], tips: ['Pune sare.'] };
  return <RecipeFieldsEditor recipe={useRecipeFields({ saved, onChange: vi.fn() })} />;
}

/** The how-to's boxes with one step. */
function HowTo() {
  const saved = { steps: [{ text: 'Taie hârtia.' }] };
  return <HowToFieldsEditor howTo={useHowToFields({ saved, onChange: vi.fn() })} />;
}

describe('the boxes a writer types in', () => {
  it.each([
    ['recipe', <Recipe />],
    ['how-to', <HowTo />],
  ])('every box for words of a Romanian %s says Romanian on the English site', (_name, boxes) => {
    renderInStory('ro', boxes);
    const wordBoxes = screen
      .getAllByRole('textbox')
      .filter((box) => !box.hasAttribute('inputmode') && box.getAttribute('type') !== 'url');
    expect(wordBoxes.length).toBeGreaterThan(3);
    for (const box of wordBoxes) expect(box).toHaveAttribute('lang', 'ro');
    // The labels are the site's words, so they keep the site's language.
    expect(screen.getByText('Step 1').closest('[lang="ro"]')).toBeNull();
  });

  it('a chapter is renamed in the story’s language', () => {
    renderInStory(
      'ro',
      <RenameChapterForm
        code="ab12cd34"
        number={1}
        title="Zăpada"
        onSave={vi.fn()}
        onCancel={vi.fn()}
      />,
    );
    expect(screen.getByRole('textbox')).toHaveAttribute('lang', 'ro');
  });

  it('Hebrew is typed from right to left', () => {
    renderInStory('he', <Textarea id="note" label="Note" />);
    expect(screen.getByRole('textbox')).toHaveAttribute('lang', 'he');
    expect(screen.getByRole('textbox')).toHaveAttribute('dir', 'rtl');
  });

  it('a number and a web address have no language', () => {
    renderInStory(
      'he',
      <>
        <TextInput id="minutes" label="Minutes" inputMode="numeric" />
        <TextInput id="address" label="Address" type="url" />
      </>,
    );
    for (const box of screen.getAllByRole('textbox')) {
      expect(box).not.toHaveAttribute('lang');
      expect(box).not.toHaveAttribute('dir');
    }
  });

  it('a box with a language of its own keeps it, and a box outside a story follows the letters typed in it', () => {
    renderInStory('ro', <TextInput id="title" label="Title" lang="sv" />);
    expect(screen.getByRole('textbox')).toHaveAttribute('lang', 'sv');
    renderInStory(null, <TextInput id="search" label="Name" />);
    const box = screen.getByRole('textbox', { name: 'Name' });
    expect(box).not.toHaveAttribute('lang');
    expect(box).toHaveAttribute('dir', 'auto');
  });
});
