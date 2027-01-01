/**
 * Unit tests for FooterEmblem (S1-E20-24): the white cat by default, and an uploaded night emblem
 * in its own colours. Who runs it: npm test. What is faked: useBrandAssets (no database here).
 */
import { render } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { defaultBrandPicture } from '../lib/brandDefaults';
import { FooterEmblem } from './FooterEmblem';

const pictures = vi.hoisted(() => ({ current: {} as Record<string, string | null> }));
vi.mock('../hooks/useBrandAssets', () => ({ useBrandAssets: () => pictures.current }));

afterEach(() => {
  pictures.current = {};
});

describe('the emblem in the footer', () => {
  it("draws the bundled cat in the footer's white, hidden from screen readers", () => {
    pictures.current = { ...defaultBrandPicture };
    const { container } = render(<FooterEmblem />);
    const emblem = container.querySelector('span');
    expect(emblem).toHaveClass('bg-on-footer');
    expect(emblem).toHaveAttribute('aria-hidden', 'true');
    expect(emblem?.getAttribute('style')).toContain('/brand/emblem-dark.svg');
  });

  it('shows an uploaded night emblem as it is, by day and at night', () => {
    pictures.current = { ...defaultBrandPicture, emblem_dark: 'https://pictures.test/cat.webp' };
    const { container } = render(<FooterEmblem />);
    expect(container.querySelector('img')).toHaveAttribute('src', 'https://pictures.test/cat.webp');
    expect(container.querySelector('span')).toBeNull();
  });
});
