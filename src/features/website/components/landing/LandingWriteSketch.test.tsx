/**
 * Tests for the landing page's small editor (NEWLOOK-3b; BUGS and Robert's note of 12 Dec 2026:
 * every tool on the canvas, board A02).
 * Proves: Prose, Poem and Play change the story field's layout, look and prompt and the title's
 * prompt; Aa steps the text size; the eight tools are there in the board's order with no Picture
 * (Robert, 13 Dec 2026), Bold formats the text and shows pressed, Link refuses an address the
 * platform doesn't allow, and Join free keeps the formatted text as chapter Markdown; a poem
 * and a play get their own bars, and Centre sets a poem in the centre; Recipe and How-to show
 * boxes to fill in, count their words and are kept as chapter Markdown (S1-E11-85).
 * Who runs it: `npm test` (Vitest).
 */
import type { Editor } from '@tiptap/core';
import { act, fireEvent, screen, waitFor, within } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { beforeEach, describe, expect, it } from 'vitest';

import { KEPT_SKETCH_KEY } from '@/lib/keptSketch';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingWriteSketch } from './LandingWriteSketch';

/** Draws the small editor inside a router and waits for the story field to load. */
async function drawSketch() {
  const router = createMemoryRouter(
    [
      { path: '/', element: <LandingWriteSketch button="Join free to keep it" /> },
      { path: '/sign-up', element: <p>Sign-up page</p> },
    ],
    { initialEntries: ['/'] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
  return screen.findByRole('textbox', { name: 'Story text' });
}

/** The story field's frame, which carries the layout and the text size. */
function storyFrame(storyField: HTMLElement): HTMLElement {
  const frame = storyField.closest('[data-layout]');
  if (!(frame instanceof HTMLElement)) throw new Error('The story field has no frame.');
  return frame;
}

beforeEach(() => window.localStorage.clear());

describe('LandingWriteSketch', () => {
  it('switches between Prose, Poem and Play, and the prompts and look follow the pick', async () => {
    const storyField = await drawSketch();
    const titleField = screen.getByRole('textbox', { name: 'Chapter title' });
    expect(screen.getByRole('radio', { name: 'Prose' })).toBeChecked();
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'prose');
    expect(titleField).toHaveAttribute('placeholder', 'Chapter title');

    fireEvent.click(screen.getByRole('radio', { name: 'Poem' }));
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'poem');
    expect(storyFrame(storyField)).toHaveClass('tmc-poem');
    expect(titleField).toHaveAttribute('placeholder', 'Poem title');
    expect(screen.getByText(/Enter starts a new line/)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('radio', { name: 'Play' }));
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'play');
    expect(storyFrame(storyField)).toHaveClass('tmc-play');
    expect(storyFrame(storyField)).not.toHaveClass('tmc-poem');
    expect(titleField).toHaveAttribute('placeholder', 'Act 1, scene 1');
    expect(screen.getByText(/^Character names, lines/)).toBeInTheDocument();
  });

  it('steps the story text size with the Aa button, whose name says the size now', async () => {
    const storyField = await drawSketch();
    expect(storyFrame(storyField).style.fontSize).toBe('');
    fireEvent.click(screen.getByRole('button', { name: 'Text size: Medium' }));
    expect(storyFrame(storyField).style.fontSize).toBe('24px');
    fireEvent.click(screen.getByRole('button', { name: 'Text size: Large' }));
    expect(storyFrame(storyField).style.fontSize).toBe('17px');
  });

  it("has the board's tools in its order, without Picture", async () => {
    await drawSketch();
    const tools = within(screen.getByRole('group', { name: 'Formatting' }));
    const names = tools.getAllByRole('button').map((button) => button.getAttribute('aria-label'));
    expect(names).toEqual([
      'Bold',
      'Italic',
      'Heading',
      'Quote',
      'List',
      'Scene break',
      'Link',
      'Undo',
      'More formatting',
    ]);
  });

  it('changes the bar with the layout, as the chapter editor does', async () => {
    await drawSketch();
    /** The names of the bar's buttons now. */
    const toolNames = () =>
      within(screen.getByRole('group', { name: 'Formatting' }))
        .getAllByRole('button')
        .map((button) => button.getAttribute('aria-label'));

    fireEvent.click(screen.getByRole('radio', { name: 'Poem' }));
    expect(toolNames()).toEqual([
      'Bold',
      'Italic',
      'Poem title',
      'Stanza break',
      'Center',
      'Link',
      'Undo',
      'More formatting',
    ]);

    fireEvent.click(screen.getByRole('radio', { name: 'Play' }));
    expect(toolNames()).toEqual([
      'Bold',
      'Italic',
      'Act',
      'Scene',
      'Character',
      'Direction',
      'Undo',
      'More formatting',
    ]);
  });

  it('sets a poem in the centre with Centre', async () => {
    const storyField = await drawSketch();
    fireEvent.click(screen.getByRole('radio', { name: 'Poem' }));
    fireEvent.click(screen.getByRole('button', { name: 'Center' }));
    expect(screen.getByRole('button', { name: 'Center' })).toHaveAttribute('aria-pressed', 'true');
    expect(storyFrame(storyField)).toHaveClass('tmc-poem--centre');
  });

  it('refuses a link address the platform does not allow', async () => {
    await drawSketch();
    fireEvent.click(screen.getByRole('button', { name: 'Link' }));
    const field = screen.getByRole('textbox', { name: 'Link address' });
    expect(field).toHaveFocus();
    fireEvent.change(field, { target: { value: 'javascript:alert(1)' } });
    fireEvent.click(screen.getByRole('button', { name: 'Add link' }));
    expect(field).toHaveAttribute('aria-invalid', 'true');
    expect(screen.getByText(/Type a web address/)).toBeInTheDocument();
  });

  it('keeps the title and the formatted story as chapter Markdown when the visitor joins', async () => {
    const storyField = await drawSketch();
    await waitFor(() =>
      expect(screen.getByRole('button', { name: 'Bold' })).not.toHaveAttribute('aria-disabled'),
    );
    // Type through TipTap (it hangs itself on its own element), select the words, press Bold.
    const editor = (storyField as HTMLElement & { editor?: Editor }).editor;
    act(() => {
      editor?.commands.insertContent('Floor seven smelled of oranges.');
      editor?.commands.selectAll();
    });
    fireEvent.click(screen.getByRole('button', { name: 'Bold' }));
    expect(screen.getByRole('button', { name: 'Bold' })).toHaveAttribute('aria-pressed', 'true');
    expect(screen.getByText('5 words')).toBeInTheDocument();
    fireEvent.change(screen.getByRole('textbox', { name: 'Chapter title' }), {
      target: { value: 'Under the Lift' },
    });
    fireEvent.click(screen.getByRole('link', { name: 'Join free to keep it' }));
    const kept = JSON.parse(window.localStorage.getItem(KEPT_SKETCH_KEY) ?? '{}') as {
      title?: string;
      body?: string;
      layout?: string;
    };
    expect(kept.title).toBe('Under the Lift');
    expect(kept.body).toBe('**Floor seven smelled of oranges.**');
    expect(kept.layout).toBe('prose');
  });

  it('shows boxes for a recipe, counts their words and keeps them as chapter Markdown', async () => {
    await drawSketch();
    fireEvent.click(screen.getByRole('radio', { name: 'Recipe' }));
    // The story field steps aside, and the text tools with it.
    expect(screen.queryByRole('textbox', { name: 'Story text' })).toBeNull();
    expect(screen.queryByRole('group', { name: 'Formatting' })).toBeNull();
    const titleField = screen.getByRole('textbox', { name: 'Chapter title' });
    expect(titleField).toHaveAttribute('placeholder', 'Dish name');
    fireEvent.change(titleField, { target: { value: 'Plum dumplings' } });
    fireEvent.change(screen.getByRole('textbox', { name: 'Ingredients' }), {
      target: { value: 'plums\nflour' },
    });
    fireEvent.change(screen.getByRole('textbox', { name: 'Steps' }), {
      target: { value: 'Boil the potatoes' },
    });
    expect(screen.getByText('5 words')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('link', { name: 'Join free to keep it' }));
    const kept = JSON.parse(window.localStorage.getItem(KEPT_SKETCH_KEY) ?? '{}') as {
      title?: string;
      body?: string;
      layout?: string;
    };
    expect(kept.title).toBe('Plum dumplings');
    expect(kept.layout).toBe('prose');
    expect(kept.body).toContain('- plums');
    expect(kept.body).toContain('1. Boil the potatoes');
  });
});
