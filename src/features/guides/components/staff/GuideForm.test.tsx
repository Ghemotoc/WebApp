/**
 * Component tests for the staff form of a guide with visual blocks (story S1-E11-125): adding and
 * moving a block, the phrase that isn't in its scene, and a translation that follows the English guide.
 */
import { fireEvent, render, screen, within } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { registerWebsiteAdminTranslations } from '@/features/website/registerWebsiteAdminTranslations';
import { createI18n } from '@/lib/i18n';

import type { GuideEditorState } from '../../hooks/useGuideEditor';
import { guideEditorEntries } from '../../lib/guideEditorLists';
import { registerGuidesAdminTranslations } from '../../registerGuidesAdminTranslations';

import { GuideForm } from './GuideForm';

/** The English guide: one step with one scene and one mark. */
const englishContent = {
  title: 'Dialogue',
  steps: [
    {
      heading: 'Listen',
      body: 'Write down a line.',
      blocks: [
        {
          type: 'markedScene',
          scene: 'He left early.',
          marks: [{ phrase: 'left', note: 'Short.' }],
        },
      ],
    },
  ],
  tryIt: { title: 'Try it', text: 'Write.', minutes: 10 },
};

/** Draws the form of a guide in one language; returns what a save would send. */
function showForm(language: string, content: unknown) {
  const act = vi.fn<GuideEditorState['act']>().mockResolvedValue(true);
  const state = {
    act,
    failure: null,
    outcome: null,
    isSaving: false,
  } as unknown as GuideEditorState;
  const draft = {
    id: 'v1',
    kind: 'guide' as const,
    entryKey: 'dialogue',
    marketCode: '',
    languageCode: language,
    content,
    status: 'draft' as const,
    isRemoval: false,
    showFrom: '2027-01-08',
    showUntil: null,
    publishedAt: null,
    updatedAt: '2027-01-02T10:00:00Z',
    savedBy: 'writer-id',
  };
  const i18n = createI18n('en');
  registerWebsiteAdminTranslations(i18n);
  registerGuidesAdminTranslations(i18n);
  render(
    <MemoryRouter>
      <I18nextProvider i18n={i18n}>
        <GuideForm
          kind="guide"
          entry={guideEditorEntries([draft], [], '2027-01-02')[0] ?? null}
          language={language}
          today="2027-01-02"
          state={state}
          mayPublish
          choices={{ areas: [], authors: [], guides: [] }}
          englishContent={englishContent}
          onAddressUsed={vi.fn()}
        />
      </I18nextProvider>
    </MemoryRouter>,
  );
  /** Presses Save draft and returns the content sent. */
  const save = () => {
    fireEvent.click(screen.getByRole('button', { name: 'Save draft' }));
    const [action] = act.mock.calls[0] ?? [];
    return (action as unknown as { draft: { content: typeof englishContent } }).draft.content;
  };
  return { save };
}

describe('GuideForm with blocks (S1-E11-125)', () => {
  it('adds a block of the picked type, moves it up and saves what was typed', () => {
    const { save } = showForm('en', englishContent);
    fireEvent.change(screen.getByLabelText('Block'), { target: { value: 'checklist' } });
    fireEvent.click(screen.getByRole('button', { name: 'Add a block' }));
    const added = screen.getByRole('group', { name: 'Block 2: Checklist' });
    fireEvent.change(within(added).getByLabelText('Question 1'), {
      target: { value: 'Who speaks?' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Move up Block 2: Checklist' }));
    expect(screen.getByRole('group', { name: 'Block 1: Checklist' })).toBeInTheDocument();
    expect(save().steps[0]?.blocks).toEqual([
      { type: 'checklist', questions: ['Who speaks?', ''] },
      englishContent.steps[0]?.blocks[0],
    ]);
  });

  it('says at once when a phrase is not in its scene', () => {
    showForm('en', englishContent);
    fireEvent.change(screen.getByLabelText('Phrase to mark'), { target: { value: 'Left' } });
    expect(screen.getByText('This phrase isn’t in the scene.')).toBeInTheDocument();
  });

  it('gives a translation the English blocks to fill in, with nothing to add or remove', () => {
    const { save } = showForm('sv', { title: 'Dialog', steps: [], tryIt: { title: '', text: '' } });
    expect(screen.queryByRole('button', { name: 'Add a block' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Add a mark' })).toBeNull();
    expect(screen.queryByRole('button', { name: /^Remove/ })).toBeNull();
    fireEvent.change(screen.getByLabelText('Scene'), { target: { value: 'Han gick.' } });
    expect(save().steps[0]?.blocks).toMatchObject([
      { type: 'markedScene', scene: 'Han gick.', marks: [{}] },
    ]);
  });
});
