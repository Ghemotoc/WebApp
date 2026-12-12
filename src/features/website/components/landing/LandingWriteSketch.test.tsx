/**
 * Tests for the landing page's small editor (NEWLOOK-3b; BUGS and Robert's note of 12 Dec 2026:
 * every tool on the canvas, board A02).
 * Proves: Prose, Poem and Play change the story field's layout and prompt; Aa steps the text
 * size; the nine tools are there in the board's order, Bold formats the text and shows pressed,
 * Picture says pictures need an account, Link refuses an address the platform doesn't allow, and
 * Join free keeps the formatted text as chapter Markdown.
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
  it('switches between Prose, Poem and Play, and the prompt follows the pick', async () => {
    const storyField = await drawSketch();
    expect(screen.getByRole('radio', { name: 'Prose' })).toBeChecked();
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'prose');

    fireEvent.click(screen.getByRole('radio', { name: 'Poem' }));
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'poem');
    expect(screen.getByText(/Enter for the next one/)).toBeInTheDocument();

    fireEvent.click(screen.getByRole('radio', { name: 'Play' }));
    expect(storyFrame(storyField)).toHaveAttribute('data-layout', 'play');
    expect(screen.getByText(/character's name/)).toBeInTheDocument();
  });

  it('steps the story text size with the Aa button, whose name says the size now', async () => {
    const storyField = await drawSketch();
    expect(storyFrame(storyField).style.fontSize).toBe('');
    fireEvent.click(screen.getByRole('button', { name: 'Text size: Medium' }));
    expect(storyFrame(storyField).style.fontSize).toBe('24px');
    fireEvent.click(screen.getByRole('button', { name: 'Text size: Large' }));
    expect(storyFrame(storyField).style.fontSize).toBe('17px');
  });

  it('has the nine tools of the board, in its order', async () => {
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
      'Picture',
      'Link',
      'Undo',
      'More formatting',
    ]);
  });

  it('says pictures need an account and links to Join free', async () => {
    await drawSketch();
    fireEvent.click(screen.getByRole('button', { name: 'Picture' }));
    expect(screen.getByText(/Pictures need an account/)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Join free to add pictures' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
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
});
