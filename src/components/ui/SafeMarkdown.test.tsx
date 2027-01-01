/**
 * Tests for the side a member's list starts at (S1-E18-45). A real browser checks where the
 * words are drawn: e2e/other-alphabets.spec.ts. What it calls: ForumPostText.
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { ForumPostText } from '@/features/forums/components/ForumPostText';

describe('a list a member wrote', () => {
  it('has its bullets on the right in Hebrew, also with empty lines between its items', () => {
    render(<ForumPostText text={'- **שלום**\n\n- עולם'} />);
    expect(screen.getByRole('list')).toHaveAttribute('dir', 'rtl');
  });

  it('stays as it was in English', () => {
    render(<ForumPostText text={'1. Hello\n2. World'} />);
    expect(screen.getByRole('list')).not.toHaveAttribute('dir');
  });
});
