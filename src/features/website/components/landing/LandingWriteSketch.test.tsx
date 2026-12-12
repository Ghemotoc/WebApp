/**
 * Tests for the landing page's small editor (NEWLOOK-3b; BUGS, Robert, 12 Dec 2026).
 * Proves: Prose, Poem and Play are a real choice that changes the story field's prompt, and the
 * Aa menu changes the story field's text size, with the current size ticked.
 * Who runs it: `npm test` (Vitest).
 */
import { fireEvent, screen } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingWriteSketch } from './LandingWriteSketch';

/** Draws the small editor inside a router, since its join link needs one. */
function drawSketch() {
  const router = createMemoryRouter(
    [{ path: '/', element: <LandingWriteSketch button="Keep it: join free" /> }],
    { initialEntries: ['/'] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
}

describe('LandingWriteSketch', () => {
  it('switches between Prose, Poem and Play, and the story field follows the pick', () => {
    drawSketch();
    const storyField = screen.getByRole('textbox', { name: 'Story text' });
    expect(screen.getByRole('radio', { name: 'Prose' })).toBeChecked();
    expect(storyField).toHaveAttribute('data-layout', 'prose');

    fireEvent.click(screen.getByRole('radio', { name: 'Poem' }));
    expect(screen.getByRole('radio', { name: 'Poem' })).toBeChecked();
    expect(storyField).toHaveAttribute('data-layout', 'poem');
    expect(storyField.getAttribute('placeholder')).toMatch(/Enter for the next one/);

    fireEvent.click(screen.getByRole('radio', { name: 'Play' }));
    expect(storyField).toHaveAttribute('data-layout', 'play');
    expect(storyField.getAttribute('placeholder')).toMatch(/character's name/);
  });

  it('changes the story text size from the Aa menu, with the current size ticked', () => {
    drawSketch();
    const storyField = screen.getByRole('textbox', { name: 'Story text' });
    fireEvent.click(screen.getByRole('button', { name: 'Text size' }));
    expect(screen.getByRole('menuitemradio', { name: 'Medium' })).toHaveAttribute(
      'aria-checked',
      'true',
    );

    fireEvent.click(screen.getByRole('menuitemradio', { name: 'Large' }));
    expect(storyField.style.fontSize).toBe('24px');

    fireEvent.click(screen.getByRole('button', { name: 'Text size' }));
    expect(screen.getByRole('menuitemradio', { name: 'Large' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
  });
});
