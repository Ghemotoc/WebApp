/**
 * Tests for useHintTurn: one hint on screen at a time, the one higher on the page first (board
 * A16, the brief's rule 2).
 */
import { act, render, screen } from '@testing-library/react';
import { useState } from 'react';
import { afterEach, describe, expect, it } from 'vitest';

import { resetHintTurnsForTests, useHintTurn } from './useHintTurn';

/**
 * A stand-in hint: it says whether it has the turn.
 *
 * @param props.name - the hint's key
 * @returns a box naming the hint and whether it shows
 */
function FakeHint({ name }: { name: string }) {
  const [place, setPlace] = useState<HTMLDivElement | null>(null);
  const isShowing = useHintTurn(name, place, true);
  return <div ref={setPlace}>{isShowing ? `${name} shows` : `${name} waits`}</div>;
}

afterEach(() => resetHintTurnsForTests());

describe('one hint at a time', () => {
  it('shows the hint higher on the page and keeps the other one waiting', async () => {
    render(
      <>
        <FakeHint name="first" />
        <FakeHint name="second" />
      </>,
    );
    await act(async () => new Promise((resolve) => setTimeout(resolve, 5)));
    expect(screen.getByText('first shows')).toBeInTheDocument();
    expect(screen.getByText('second waits')).toBeInTheDocument();
  });

  it('shows a lone hint', async () => {
    render(<FakeHint name="alone" />);
    await act(async () => new Promise((resolve) => setTimeout(resolve, 5)));
    expect(screen.getByText('alone shows')).toBeInTheDocument();
  });
});
