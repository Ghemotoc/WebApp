/**
 * The recipe editor's boxes (COOK-2a, board K04): typing steps, adding and moving rows, the
 * allergen ticks, and the problems a refused publish shows beside each part.
 */
import { act, fireEvent, screen, within } from '@testing-library/react';
import { useEffect } from 'react';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { useRecipeFields, type RecipeFieldsState } from '../hooks/useRecipeFields';

import { RecipeFieldsEditor } from './RecipeFieldsEditor';
import { RecipeTicksBox } from './RecipeTicksBox';

/** What the harness takes: the saved fields, the change spy and a callback for the latest state. */
interface HarnessProps {
  saved: unknown;
  onChange: () => void;
  onState: (recipe: RecipeFieldsState) => void;
}

/** The boxes and the ticks with one recipe state, as ChapterEditorPage wires them. */
function RecipeHarness({ saved, onChange, onState }: HarnessProps) {
  const recipe = useRecipeFields({ saved, onChange });
  // The test calls the recipe's actions as the editor page does, so it keeps the latest state.
  useEffect(() => onState(recipe));
  return (
    <>
      <RecipeFieldsEditor recipe={recipe} />
      <RecipeTicksBox recipe={recipe} />
    </>
  );
}

/** Renders the harness in English. */
function renderRecipe(saved: unknown = null) {
  const onChange = vi.fn();
  let latest: RecipeFieldsState | null = null;
  const keep = (recipe: RecipeFieldsState) => {
    latest = recipe;
  };
  renderWithProviders(<RecipeHarness saved={saved} onChange={onChange} onState={keep} />, 'en');
  return { onChange, recipe: () => latest as RecipeFieldsState };
}

describe('RecipeFieldsEditor', () => {
  it('shows the saved steps and marks the draft changed when a step is typed', () => {
    const { onChange, recipe } = renderRecipe({ steps: [{ text: 'Boil the water.' }] });
    const step = screen.getByRole('textbox', { name: 'Step 1' });
    expect(step).toHaveValue('Boil the water.');
    fireEvent.change(step, { target: { value: 'Boil the salted water.' } });
    expect(onChange).toHaveBeenCalled();
    expect(recipe().readMarkdown()).toContain('Boil the salted water.');
  });

  it('adds a step and moves it up with a button, never only by dragging', () => {
    const { recipe } = renderRecipe({ steps: [{ text: 'First.' }] });
    fireEvent.click(screen.getByRole('button', { name: 'Add step' }));
    fireEvent.change(screen.getByRole('textbox', { name: 'Step 2' }), {
      target: { value: 'Second.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Move up: Step 2' }));
    expect(recipe().draft.steps.map((step) => step.text)).toEqual(['Second.', 'First.']);
  });

  it('shows no problems until a publish is refused, then lists what is missing', () => {
    const { recipe } = renderRecipe();
    expect(screen.queryByText('Before publishing, fill in:')).toBeNull();
    let canPublish = true;
    act(() => {
      canPublish = recipe().checkBeforePublish();
    });
    expect(canPublish).toBe(false);
    const notice = screen.getByText('Before publishing, fill in:').closest('div') as HTMLElement;
    expect(within(notice).getByText('Prep or cook time')).toBeInTheDocument();
    expect(within(notice).getByText('At least one step')).toBeInTheDocument();
    expect(screen.getByRole('textbox', { name: 'Serves' })).toHaveAttribute('aria-invalid', 'true');
  });

  it('lets a filled recipe go live', () => {
    const { recipe } = renderRecipe({
      serves: { amount: 2 },
      cook_minutes: 10,
      ingredients: [{ item: 'eggs' }],
      steps: [{ text: 'Boil the eggs.' }],
    });
    let canPublish = false;
    act(() => {
      canPublish = recipe().checkBeforePublish();
    });
    expect(canPublish).toBe(true);
  });

  it('keeps the allergen ticks and writes them into the text', () => {
    const { recipe } = renderRecipe({ steps: [{ text: 'Whisk.' }] });
    const eggs = screen.getByRole('button', { name: 'Eggs' });
    fireEvent.click(eggs);
    expect(eggs).toHaveAttribute('aria-pressed', 'true');
    expect(recipe().draft.allergens).toEqual(['eggs']);
    expect(recipe().readMarkdown()).toContain('eggs');
  });
});
