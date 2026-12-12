/**
 * Unit tests for boldNumber (NEWLOOK-9b, board F01's forum numbers).
 */
import { render } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { boldNumber } from './boldNumber';

describe('boldNumber', () => {
  it('puts the number of "312 threads" in bold and keeps the words', () => {
    const { container } = render(<p>{boldNumber('312 threads', '312')}</p>);
    expect(container.textContent).toBe('312 threads');
    expect(container.querySelector('b')?.textContent).toBe('312');
  });

  it('finds the number wherever the language puts it', () => {
    const { container } = render(<p>{boldNumber('Fire: 4,1 K', '4,1 K')}</p>);
    expect(container.querySelector('b')?.textContent).toBe('4,1 K');
    expect(container.textContent).toBe('Fire: 4,1 K');
  });

  it('leaves a phrase without the number as it is', () => {
    const { container } = render(<p>{boldNumber('No threads', '0')}</p>);
    expect(container.querySelector('b')).toBeNull();
    expect(container.textContent).toBe('No threads');
  });
});
