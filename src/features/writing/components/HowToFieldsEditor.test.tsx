/**
 * The how-to editor's boxes (COOK-3a, board K02): typing steps with check lines, adding and
 * moving rows, the risky-work switch and the problems a refused publish shows beside each part.
 */
import { act, fireEvent, screen, within } from '@testing-library/react';
import { useEffect } from 'react';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { useHowToFields, type HowToFieldsState } from '../hooks/useHowToFields';

import { HowToFieldsEditor } from './HowToFieldsEditor';
import { HowToSettingsBox } from './HowToSettingsBox';

/** What the harness takes: the saved fields, the change spy and a callback for the latest state. */
interface HarnessProps {
  saved: unknown;
  onChange: () => void;
  onState: (howTo: HowToFieldsState) => void;
}

/** The boxes and the settings box with one guide state, as ChapterEditorPage wires them. */
function HowToHarness({ saved, onChange, onState }: HarnessProps) {
  const howTo = useHowToFields({ saved, onChange });
  // The test calls the guide's actions as the editor page does, so it keeps the latest state.
  useEffect(() => onState(howTo));
  return (
    <>
      <HowToFieldsEditor howTo={howTo} />
      <HowToSettingsBox howTo={howTo} />
    </>
  );
}

/** Renders the harness in English. */
function renderHowTo(saved: unknown = null) {
  const onChange = vi.fn();
  let latest: HowToFieldsState | null = null;
  const keep = (howTo: HowToFieldsState) => {
    latest = howTo;
  };
  renderWithProviders(<HowToHarness saved={saved} onChange={onChange} onState={keep} />, 'en');
  return { onChange, howTo: () => latest as HowToFieldsState };
}

describe('HowToFieldsEditor', () => {
  it('shows a saved step with its check line and writes both into the text', () => {
    const { onChange, howTo } = renderHowTo({ steps: [{ text: 'Mark 45 cm.' }] });
    expect(screen.getByRole('textbox', { name: 'Step 1' })).toHaveValue('Mark 45 cm.');
    fireEvent.change(screen.getByRole('textbox', { name: /Check/ }), {
      target: { value: 'the line goes all round' },
    });
    expect(onChange).toHaveBeenCalled();
    expect(howTo().readMarkdown()).toContain('Mark 45 cm. (Check: the line goes all round)');
  });

  it('adds a material and a tool, and moves a tool up with a button', () => {
    const { howTo } = renderHowTo({ tools: ['saw'] });
    fireEvent.click(screen.getByRole('button', { name: 'Add material' }));
    fireEvent.change(screen.getByRole('textbox', { name: 'Material' }), {
      target: { value: 'pine batten' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Add tool' }));
    fireEvent.change(screen.getByRole('textbox', { name: 'Tool 2' }), {
      target: { value: 'clamps' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Move up: Tool 2' }));
    expect(howTo().draft.tools.map((tool) => tool.text)).toEqual(['clamps', 'saw']);
    expect(howTo().draft.materials[0]?.item).toBe('pine batten');
  });

  it('places the safety notes before the steps', () => {
    renderHowTo();
    const safety = screen.getByRole('textbox', { name: 'Safety notes' });
    const steps = screen.getByRole('heading', { name: 'Steps' });
    expect(safety.compareDocumentPosition(steps) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('shows no problems until a publish is refused, then lists what is missing', () => {
    const { howTo } = renderHowTo();
    expect(screen.queryByText('Before publishing, fill in:')).toBeNull();
    let canPublish = true;
    act(() => {
      canPublish = howTo().checkBeforePublish();
    });
    expect(canPublish).toBe(false);
    const notice = screen.getByText('Before publishing, fill in:').closest('div') as HTMLElement;
    expect(within(notice).getByText('Difficulty')).toBeInTheDocument();
    expect(within(notice).getByText('At least one material')).toBeInTheDocument();
    expect(screen.getByRole('combobox', { name: 'Difficulty' })).toHaveAttribute(
      'aria-invalid',
      'true',
    );
  });

  it('makes the safety notes required once the risky-work switch is on', () => {
    const { howTo } = renderHowTo();
    fireEvent.click(screen.getByRole('switch', { name: /Sharp or power tools/ }));
    expect(howTo().draft.riskyWork).toBe(true);
    expect(screen.getByText(/Required for this guide/)).toBeInTheDocument();
    act(() => {
      howTo().checkBeforePublish();
    });
    expect(howTo().problems.missing).toContain('safety_notes');
    expect(screen.getByRole('textbox', { name: 'Safety notes' })).toHaveAttribute(
      'aria-invalid',
      'true',
    );
  });
});
