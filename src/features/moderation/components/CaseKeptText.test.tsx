/**
 * Unit tests for the text a case keeps (S1-E10-40): the reported text on the case page, the text of now
 * only after a change, the lines for an older case, plain text only, and the words a decision quotes.
 */
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import type { ReactNode } from 'react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { caseKeptTextFrom, type CaseKeptText } from '../api/caseKeptText';
import { quotableTextOf } from '../lib/keptText';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { CaseKeptTextPanel } from './CaseKeptTextPanel';
import { DecisionForm } from './DecisionForm';

/** Draws a component in English. */
function draw(what: ReactNode) {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  return render(<I18nextProvider i18n={i18n}>{what}</I18nextProvider>);
}

/** A kept version of a bio, as the database answers it. */
function keptBio(id: string, words: string) {
  return {
    id,
    kept_at: '2026-12-26T10:40:00Z',
    reference: `R-${id}`,
    words: [{ field: 'bio', words }],
  };
}

/** The answer of the database, read by the page. */
function textsWith(changes: Record<string, unknown>): CaseKeptText {
  const answer = { kept: [], now: [], has_changed: false, is_deleted: false, ...changes };
  const text = caseKeptTextFrom(answer as Parameters<typeof caseKeptTextFrom>[0]);
  if (text === null) throw new Error('The answer holds no texts.');
  return text;
}

/** Draws the panel with these texts. */
function drawPanel(text: CaseKeptText | null) {
  return draw(<CaseKeptTextPanel kept={{ text, isLoading: false, hasFailed: false }} />);
}

describe('the text of a case', () => {
  it('shows nothing while the switch is off, so the page looks as before', () => {
    expect(caseKeptTextFrom(null)).toBeNull();
    expect(drawPanel(null).container).toBeEmptyDOMElement();
  });

  it('shows the reported text alone when nobody changed it', () => {
    const now = [{ field: 'bio', words: 'Cruel words.' }];
    drawPanel(textsWith({ kept: [keptBio('1', 'Cruel words.')], now }));
    expect(screen.getByRole('heading', { name: 'Text when it was reported' })).toBeVisible();
    expect(screen.getAllByText('Cruel words.')).toHaveLength(1);
    expect(screen.getByText(/with report R-1$/)).toBeVisible();
    expect(screen.queryByText('Changed after the report')).toBeNull();
    expect(screen.queryByRole('heading', { name: 'Text now' })).toBeNull();
  });

  it('shows every kept version, oldest first, then the text of now, after a change', () => {
    const kept = [keptBio('1', 'Cruel words.'), keptBio('2', 'Other words.')];
    const now = [{ field: 'bio', words: 'Kind words.' }];
    drawPanel(textsWith({ kept, now, has_changed: true }));
    expect(screen.getByText('Changed after the report')).toBeVisible();
    expect(screen.getByText(/A change is not proof of bad intent/)).toBeVisible();
    const versions = within(screen.getByRole('list')).getAllByRole('listitem');
    expect(versions[0]).toHaveTextContent('Cruel words.');
    expect(versions[1]).toHaveTextContent('Other words.');
    expect(screen.getByRole('heading', { name: 'Text now' })).toBeVisible();
    expect(screen.getByText('Kind words.')).toBeVisible();
  });

  it('says that the text was deleted, and keeps what was reported', () => {
    drawPanel(textsWith({ kept: [keptBio('1', 'Cruel words.')], is_deleted: true }));
    expect(screen.getByText('Deleted after the report')).toBeVisible();
    expect(screen.getByText('Cruel words.')).toBeVisible();
    expect(screen.queryByRole('heading', { name: 'Text now' })).toBeNull();
  });

  it('says that an older case has no copy, with the text of now or without it', () => {
    const older = drawPanel(textsWith({ now: [{ field: 'text', words: 'A comment.' }] }));
    expect(screen.getByText(/^No copy was kept with this report. This is/)).toBeVisible();
    expect(screen.getByText('A comment.')).toBeVisible();
    older.unmount();
    drawPanel(textsWith({ is_deleted: true }));
    expect(screen.getByText(/and the text is deleted/)).toBeVisible();
  });

  it('shows Markdown and addresses as plain text, never as a link or a picture', () => {
    const words = '![me](https://example.com/a.jpg) [here](https://example.com) <b>bold</b>';
    const { container } = drawPanel(textsWith({ kept: [keptBio('1', words)] }));
    expect(screen.getByText(words)).toBeVisible();
    expect(container.querySelector('a, img, b')).toBeNull();
  });

  it('marks the reported message of a chat and names a rating as readers see it', () => {
    const line = { field: 'message', words: 'Hello.', sent_at: '2026-12-26T10:00:00Z' };
    const message = { ...line, from_handle: 'inkwolf', is_reported: true };
    const rating = { field: 'rating', words: '16_plus' };
    drawPanel(textsWith({ kept: [{ ...keptBio('1', ''), words: [message, rating] }] }));
    expect(screen.getByText(/^@inkwolf, /)).toBeVisible();
    expect(screen.getByText('Reported')).toBeVisible();
    expect(screen.getByText('Young Adult')).toBeVisible();
  });
});

describe('the words a decision is about', () => {
  const changed = textsWith({
    kept: [keptBio('1', 'Cruel words.')],
    now: [{ field: 'bio', words: 'Kind words.' }],
    has_changed: true,
  });
  const profileCase = {
    itemType: 'profile',
    source: 'report',
    topReason: 'harassment',
    isSafeguarding: false,
  } as const;

  it('are asked for only after a change', () => {
    expect(quotableTextOf(profileCase, null)).toBeNull();
    expect(quotableTextOf(profileCase, { ...changed, hasChanged: false })).toBeNull();
    expect(quotableTextOf(profileCase, changed)?.mayQuote).toBe(true);
  });

  it('are never quoted from a private message, an order or words that are illegal to repeat', () => {
    const mayQuote = (part: object) =>
      quotableTextOf({ ...profileCase, ...part }, changed)?.mayQuote;
    expect(mayQuote({ itemType: 'message' })).toBe(false);
    expect(mayQuote({ source: 'authority_order' })).toBe(false);
    expect(mayQuote({ topReason: 'terrorism' })).toBe(false);
    expect(mayQuote({ topReason: 'child_sexual_content' })).toBe(false);
  });

  it('are never quoted in a safeguarding case, whatever its first reason', () => {
    const quotable = (part: object) => quotableTextOf({ ...profileCase, ...part }, changed);
    const neverQuoted = { mayQuote: false, isChildSafety: true };
    expect(quotable({ isSafeguarding: true })).toMatchObject(neverQuoted);
    expect(quotable({ topReason: 'threat_to_minor' })).toMatchObject(neverQuoted);
    expect(quotable({})).toMatchObject({ mayQuote: true, isChildSafety: false });
  });

  /** Draws the form on a case whose text changed, and fills in everything but the text. */
  function fillInWarning(mayQuote: boolean, isChildSafety = false) {
    const onDecide = vi.fn().mockResolvedValue('decided');
    const quotable = { versions: changed.versions, mayQuote, isChildSafety };
    draw(
      <DecisionForm
        itemType="profile"
        onDecide={onDecide}
        isDeciding={false}
        failure={null}
        quotable={quotable}
      />,
    );
    fireEvent.click(screen.getByRole('radio', { name: 'Warn' }));
    fireEvent.change(screen.getByLabelText(/Note for the case log/), {
      target: { value: 'Note.' },
    });
    fireEvent.change(screen.getByLabelText(/What we tell the person/), {
      target: { value: 'Why.' },
    });
    return onDecide;
  }

  it('must be chosen and copied before the decision is sent', async () => {
    const onDecide = fillInWarning(true);
    const send = screen.getByRole('button', { name: 'Send decision' });
    fireEvent.click(send);
    expect(await screen.findByText('Choose which text the decision is about.')).toBeVisible();
    fireEvent.change(screen.getByLabelText('Which text is the decision about?'), {
      target: { value: '1' },
    });
    fireEvent.click(send);
    expect(await screen.findByText('Copy the words from that text first.')).toBeVisible();
    fireEvent.change(screen.getByLabelText(/Words the decision is about/), {
      target: { value: ' Cruel words. ' },
    });
    fireEvent.click(send);
    await waitFor(() => expect(onDecide).toHaveBeenCalledOnce());
    expect(onDecide.mock.calls[0]?.[0]).toMatchObject({
      action: 'warn',
      quote: { textId: '1', words: 'Cruel words.' },
    });
  });

  it('are left out in a safeguarding case, where the letter names only the rule', () => {
    fillInWarning(false, true);
    expect(screen.getByText(/^Name only the rule that was broken/)).toBeVisible();
    expect(screen.queryByText(/Describe the words in the message/)).toBeNull();
  });

  it('are described in the message when they may not be repeated', async () => {
    const onDecide = fillInWarning(false);
    expect(screen.queryByLabelText('Which text is the decision about?')).toBeNull();
    expect(screen.getByText(/Describe the words in the message/)).toBeVisible();
    fireEvent.click(screen.getByRole('button', { name: 'Send decision' }));
    await waitFor(() => expect(onDecide).toHaveBeenCalledOnce());
    expect(onDecide.mock.calls[0]?.[0]).toMatchObject({ quote: undefined });
  });
});
