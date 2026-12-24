/**
 * Tests for drawing a passage as prose or as a poem (PassageLines.tsx, story S1-E5-20).
 */
import { render } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { PassageLines } from './PassageLines';

describe('PassageLines', () => {
  it('draws each line of a poem as a line and each stanza as a paragraph', () => {
    const { container } = render(
      <PassageLines
        passage={'In plenty and in time of need\nWhen this fair land was young\n\nWe loyal sons'}
      />,
    );
    const stanzas = Array.from(container.querySelectorAll('p'));
    expect(
      stanzas.map((stanza) =>
        Array.from(stanza.querySelectorAll('.tmc-poem-line')).map((line) => line.textContent),
      ),
    ).toEqual([
      ['In plenty and in time of need', 'When this fair land was young'],
      ['We loyal sons'],
    ]);
  });

  it('keeps an indented line indented', () => {
    const { container } = render(<PassageLines passage={`Out\n${'\u00a0'.repeat(8)}In`} />);
    expect(container.querySelector('.tmc-poem-indent-2')?.textContent).toBe('In');
  });

  it('draws prose as one paragraph with nothing added', () => {
    const { container } = render(<PassageLines passage="It was a bright cold day in April." />);
    expect(container.innerHTML).toBe('<p class="m-0">It was a bright cold day in April.</p>');
  });

  it('leaves out the backslash that Markdown puts before a sign', () => {
    const { container } = render(<PassageLines passage={'\\4. Macht hoch\\! die th\u00fcr'} />);
    expect(container.textContent).toBe('4. Macht hoch! die th\u00fcr');
  });
});
