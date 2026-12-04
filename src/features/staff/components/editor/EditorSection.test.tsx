/**
 * Unit tests for EditorSection (story S1-E11-49): a staff editor's sections start open, fold from
 * their heading with a summary, and a section holding a refused field stays open.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { EditorSection } from './EditorSection';

describe('EditorSection', () => {
  it('starts open and folds to its summary from the heading button', () => {
    render(
      <EditorSection title="Hero" summary="Write the story only you can tell">
        <input aria-label="Headline" />
      </EditorSection>,
    );
    const heading = screen.getByRole('button', { name: 'Hero' });
    expect(heading.getAttribute('aria-expanded')).toBe('true');
    expect(screen.queryByText('Write the story only you can tell')).toBeNull();
    fireEvent.click(heading);
    expect(heading.getAttribute('aria-expanded')).toBe('false');
    expect(screen.getByText('Write the story only you can tell')).toBeTruthy();
  });

  it('stays open while a field inside it has a problem', () => {
    const { rerender } = render(
      <EditorSection title="Hero">
        <input aria-label="Headline" />
      </EditorSection>,
    );
    fireEvent.click(screen.getByRole('button', { name: 'Hero' }));
    rerender(
      <EditorSection title="Hero" hasProblem>
        <input aria-label="Headline" />
      </EditorSection>,
    );
    expect(screen.getByRole('button', { name: 'Hero' }).getAttribute('aria-expanded')).toBe('true');
  });
});
