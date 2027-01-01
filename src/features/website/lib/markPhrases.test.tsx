/**
 * Tests for the numbered marks in a Markdown text (story S1-E11-126).
 */
import { render } from '@testing-library/react';
import ReactMarkdown from 'react-markdown';
import { describe, expect, it } from 'vitest';

import { markPhrases, type NumberedPhrase } from './markPhrases';

/** The marks a text gets, as "number:words". */
function marksIn(markdown: string, phrases: NumberedPhrase[]) {
  const { container } = render(
    <ReactMarkdown rehypePlugins={[markPhrases(phrases)]}>{markdown}</ReactMarkdown>,
  );
  const marks = [...container.querySelectorAll('mark')].map(
    ({ id, textContent }) => `${id}:${textContent}`,
  );
  return { marks, words: container.textContent };
}

describe('markPhrases', () => {
  it('marks two phrases of one paragraph and keeps every word', () => {
    const { marks, words } = marksIn('The kettle sang and Jonas sat down.', [
      { phrase: 'sat down', number: 2 },
      { phrase: 'The kettle', number: 1 },
    ]);
    expect(marks).toEqual(['1:The kettle', '2:sat down']);
    // The full stop goes with the mark; GuideWords draws it after the number.
    expect(words).toBe('The kettle sang and Jonas sat down');
  });

  it('marks a phrase inside italics and in a second paragraph', () => {
    const { marks } = marksIn('One *quiet word* here.\n\nAnd a door.', [
      { phrase: 'quiet word', number: 1 },
      { phrase: 'a door', number: 2 },
    ]);
    expect(marks).toEqual(['1:quiet word', '2:a door']);
  });

  it('takes the signs right after a phrase along, and leaves a dash and the next word', () => {
    const { container } = render(
      <ReactMarkdown
        rehypePlugins={[
          markPhrases([
            { phrase: 'for me', number: 1 },
            { phrase: 'anybody', number: 2 },
          ]),
        ]}
      >
        {'"You came for me." I never knew anybody—not really.'}
      </ReactMarkdown>,
    );
    const signs = [...container.querySelectorAll('mark')].map((mark) => mark.title);
    expect(signs).toEqual(['."', '']);
    expect(container).toHaveTextContent('anybody—not really.');
  });

  it('leaves the text whole when a phrase is missing or empty', () => {
    const { marks, words } = marksIn('Nothing to mark.', [
      { phrase: 'elsewhere', number: 1 },
      { phrase: '', number: 2 },
    ]);
    expect(marks).toEqual([]);
    expect(words).toBe('Nothing to mark.');
  });
});
