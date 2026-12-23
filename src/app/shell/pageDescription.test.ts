/**
 * Tests for the page's description once the app runs (bundle FOOTER-SEO-1, part 2): the server's
 * words stay on the page they were written for, every other page takes its footer summary, and
 * the page never gets a second description tag.
 */
import { afterEach, describe, expect, it } from 'vitest';

import { descriptionToShow, showPageDescription } from './pageDescription';

afterEach(() => {
  document.head.querySelectorAll('meta[name="description"]').forEach((tag) => tag.remove());
});

describe('descriptionToShow', () => {
  const arrival = { pathname: '/discover', description: 'Server words.' };

  it('keeps the server’s words on the page the visitor arrived on, final slash or not', () => {
    expect(descriptionToShow('/discover', 'Summary.', arrival)).toBe('Server words.');
    expect(descriptionToShow('/discover/', 'Summary.', arrival)).toBe('Server words.');
  });

  it('uses the summary on every other page', () => {
    expect(descriptionToShow('/forums', 'Summary.', arrival)).toBe('Summary.');
  });

  it('uses the summary when the server wrote no description', () => {
    expect(descriptionToShow('/discover', 'Summary.', { ...arrival, description: null })).toBe(
      'Summary.',
    );
    expect(descriptionToShow('/discover', 'Summary.', { ...arrival, description: ' ' })).toBe(
      'Summary.',
    );
  });
});

describe('showPageDescription', () => {
  it('adds the tag when the page has none', () => {
    showPageDescription('Summary.');
    const tags = document.head.querySelectorAll('meta[name="description"]');
    expect(tags).toHaveLength(1);
    expect(tags[0]?.getAttribute('content')).toBe('Summary.');
  });

  it('changes the one tag the page has instead of adding a second', () => {
    showPageDescription('First.');
    showPageDescription('Second.');
    const tags = document.head.querySelectorAll('meta[name="description"]');
    expect(tags).toHaveLength(1);
    expect(tags[0]?.getAttribute('content')).toBe('Second.');
  });

  it('changes nothing for empty words', () => {
    showPageDescription('  ');
    expect(document.head.querySelector('meta[name="description"]')).toBeNull();
  });
});
