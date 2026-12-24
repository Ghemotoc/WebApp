/**
 * Tests for "Reverse the decision" on a case (story S1-E10-29; Laura, LEGAL, and Nora, SAFETY,
 * 23 Dec 2026): nothing is chosen beforehand, whoever decided first only asks, another person confirms,
 * and the police are told about the change.
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import english from '../../../locales/en/moderation.json';
import {
  changeReversal,
  fetchReversal,
  reversalFrom,
  type AbuseImageReversal as Reversal,
} from '../api/abuseImageReversal';
import { ModerationError } from '../api/moderationQueue';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { AbuseImageReversal } from './AbuseImageReversal';

vi.mock('../api/abuseImageReversal', async (importOriginal) => ({
  ...(await importOriginal<typeof import('../api/abuseImageReversal')>()),
  changeReversal: vi.fn(),
  fetchReversal: vi.fn(),
}));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: async () => ({}) }));

const texts = english.reversal;

/** A reversal as the database describes it, with only the fields a test cares about. */
function reversalWith(fields: Record<string, string | boolean | string[]>): Reversal | null {
  return reversalFrom({ state: 'standing', ...fields });
}

beforeEach(() => {
  vi.mocked(changeReversal).mockReset().mockResolvedValue(undefined);
  vi.mocked(fetchReversal).mockReset();
});

/** Draws the section in English for case c1. */
function showSection(address = '/staff/moderation/cases/c1') {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  return render(
    <MemoryRouter initialEntries={[address]}>
      <AppProviders i18n={i18n}>
        <AbuseImageReversal caseId="c1" />
      </AppProviders>
    </MemoryRouter>,
  );
}

/** Opens the form of a decision that stands. */
async function openForm() {
  fireEvent.click(await screen.findByRole('button', { name: texts.start }));
}

describe('reversing a decision about a suspected image', () => {
  it('shows nothing on a case that never had a record', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(null);
    showSection();
    await vi.waitFor(() => expect(fetchReversal).toHaveBeenCalled());
    expect(screen.queryByRole('heading')).not.toBeInTheDocument();
  });

  it('chooses nothing beforehand and says what is missing', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith({}));
    showSection();
    await openForm();
    for (const choice of screen.getAllByRole('radio')) expect(choice).not.toBeChecked();
    fireEvent.click(screen.getByRole('button', { name: texts.confirmNow }));
    expect(screen.getByText(texts.outcomeMissing)).toBeInTheDocument();
    expect(screen.getByText(texts.reasonMissing)).toBeInTheDocument();
    expect(changeReversal).not.toHaveBeenCalled();
  });

  it('sends the answer and the reason', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith({}));
    showSection();
    await openForm();
    fireEvent.click(screen.getByRole('radio', { name: texts.outcomes.other_uploader }));
    fireEvent.change(screen.getByRole('textbox', { name: texts.reasonLabel }), {
      target: { value: ' A stolen password. ' },
    });
    fireEvent.click(screen.getByRole('button', { name: texts.confirmNow }));
    await vi.waitFor(() =>
      expect(changeReversal).toHaveBeenCalledWith(expect.anything(), 'c1', {
        kind: 'ask',
        outcome: 'other_uploader',
        reason: 'A stolen password.',
      }),
    );
  });

  it('tells the first decider that someone else confirms, and names other decisions that stand', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(
      reversalWith({ needsOtherPerson: true, otherCases: ['R-8', 'R-9'] }),
    );
    showSection();
    await openForm();
    expect(screen.getByRole('button', { name: texts.ask })).toBeInTheDocument();
    expect(screen.getByText(texts.needsOtherPerson)).toBeInTheDocument();
    expect(screen.getByText(/R-8, R-9/)).toBeInTheDocument();
  });

  it('lets only another person confirm a request that waits', async () => {
    const waiting = {
      state: 'waiting',
      outcome: 'not_abuse_image',
      reason: 'A dog.',
      askedBy: 'ana',
    };
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith(waiting));
    const { unmount } = showSection();
    expect(await screen.findByRole('button', { name: texts.withdraw })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: texts.confirm })).not.toBeInTheDocument();
    unmount();

    vi.mocked(fetchReversal).mockResolvedValue(reversalWith({ ...waiting, mayConfirm: true }));
    showSection();
    fireEvent.click(await screen.findByRole('button', { name: texts.confirm }));
    await vi.waitFor(() =>
      expect(changeReversal).toHaveBeenCalledWith(expect.anything(), 'c1', { kind: 'confirm' }),
    );
  });

  it('says that the police come first when someone else used the account', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith({ policeWaitUntil: '2027-01-08' }));
    showSection();
    await openForm();
    expect(screen.queryByText(/police asked us to wait/)).not.toBeInTheDocument();
    fireEvent.click(screen.getByRole('radio', { name: texts.outcomes.other_uploader }));
    expect(screen.getByText(texts.policeFirst.report)).toBeInTheDocument();
    expect(screen.getByText(/wait until .*2027.*reversed after that/)).toBeInTheDocument();
    // A picture that was fine never waits: staff only call the police first.
    fireEvent.click(screen.getByRole('radio', { name: texts.outcomes.not_abuse_image }));
    expect(screen.queryByText(texts.policeFirst.report)).not.toBeInTheDocument();
    expect(screen.getByText(/wait until .*2027.*Call them/)).toBeInTheDocument();
  });

  it('says it again to the person who confirms, and nothing once the police have the report', async () => {
    const waiting = { state: 'waiting', outcome: 'other_uploader', mayConfirm: true };
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith(waiting));
    const { unmount } = showSection();
    expect(await screen.findByText(texts.policeFirst.report)).toBeInTheDocument();
    unmount();

    vi.mocked(fetchReversal).mockResolvedValue(
      reversalWith({ ...waiting, reportedToPolice: true }),
    );
    showSection();
    expect(await screen.findByRole('button', { name: texts.confirm })).toBeInTheDocument();
    expect(screen.queryByText(texts.policeFirst.report)).not.toBeInTheDocument();
  });

  it('keeps showing what the police had asked after the reversal', async () => {
    const policeWaited = { until: '2027-01-08', name: 'Police, Cluj', reference: 'K-1' };
    vi.mocked(fetchReversal).mockResolvedValue(
      reversalFrom({ state: 'done', outcome: 'not_abuse_image', policeWaited }),
    );
    showSection();
    expect(await screen.findByText(/2027: Police, Cluj, reference K-1/)).toBeInTheDocument();
  });

  it('says why a change was refused', async () => {
    vi.mocked(fetchReversal).mockResolvedValue(
      reversalWith({ state: 'waiting', outcome: 'not_abuse_image', mayConfirm: true }),
    );
    vi.mocked(changeReversal).mockRejectedValue(new ModerationError('reversal_changed'));
    showSection();
    fireEvent.click(await screen.findByRole('button', { name: texts.confirm }));
    expect(await screen.findByRole('alert')).toHaveTextContent(english.failures.reversal_changed);
  });

  it('asks for the day the police were told, and shows it afterwards', async () => {
    const done = { state: 'done', outcome: 'not_abuse_image', policeToTell: true };
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith(done));
    const { unmount } = showSection();
    expect(await screen.findByText(texts.police.tell)).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: texts.police.save }));
    expect(screen.getByText(texts.police.dayMissing)).toBeInTheDocument();
    expect(changeReversal).not.toHaveBeenCalled();
    unmount();

    vi.mocked(fetchReversal).mockResolvedValue(
      reversalWith({ ...done, policeToldOn: '2026-12-23' }),
    );
    showSection();
    expect(await screen.findByText(/The police were told on .*2026/)).toBeInTheDocument();
    expect(screen.queryByText(texts.police.tell)).not.toBeInTheDocument();
  });

  it('puts the focus on the section when a link points at it', async () => {
    Element.prototype.scrollIntoView = vi.fn();
    vi.mocked(fetchReversal).mockResolvedValue(reversalWith({}));
    showSection('/staff/moderation/cases/c1#reverse-decision');
    expect(await screen.findByRole('heading', { name: texts.heading })).toHaveFocus();
  });
});
