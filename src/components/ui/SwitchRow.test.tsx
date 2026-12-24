/**
 * Tests for SwitchRow (S1-E11-106): the switch's name shows on the page and is read out once.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { SwitchRow } from './SwitchRow';

describe('SwitchRow', () => {
  it('shows the name and the state on the page', () => {
    render(<SwitchRow label="Show the reading goal" stateWord="Shown" isOn onToggle={vi.fn()} />);
    expect(screen.getByText('Show the reading goal')).toBeInTheDocument();
    expect(screen.getByText('Shown')).toBeInTheDocument();
  });

  it('gives the switch the same name and passes the press on', () => {
    const onToggle = vi.fn();
    render(<SwitchRow label="Show the reading goal" isOn={false} onToggle={onToggle} />);
    fireEvent.click(screen.getByRole('switch', { name: 'Show the reading goal' }));
    expect(onToggle).toHaveBeenCalledOnce();
  });
});
