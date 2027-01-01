/**
 * Tests for a guide's visual blocks, its challenge, its book and its top picture (story S1-E11-126):
 * what a reader sees and what a screen reader hears. How they look is tested in a browser,
 * e2e/guide-blocks.spec.ts.
 */
import { act, fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import { guideContentSchema } from '@/schemas/guides';
import * as fixture from '@/test/fixtures/guideWithBlocks';
import { renderWithProviders } from '@/test/renderWithProviders';

import { GuideStepBody } from './GuideStepBody';
import { GuideTopPicture } from './GuideTopPicture';
import { GuideTryIt } from './GuideTryIt';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });

const guide = guideContentSchema.parse(fixture.guideWithBlocks);

/** Shows one step that holds the given blocks, read as the site reads them. */
function showBlocks(...blocks: unknown[]) {
  const withStep = { ...fixture.guideWithBlocks, steps: [{ heading: 'A', body: 'Text.', blocks }] };
  const [step] = guideContentSchema.parse(withStep).steps;
  if (step === undefined) throw new Error('The step is missing.');
  return renderWithProviders(
    <MemoryRouter>
      <GuideStepBody step={step} language="en" />
    </MemoryRouter>,
    'en',
  );
}

/** Opens or closes a <details>, as a browser does on a press of its summary. */
function setOpen(summary: string, isOpen: boolean): void {
  const details = screen.getByText(summary).closest('details') as HTMLDetailsElement;
  act(() => {
    details.open = isOpen;
  });
  fireEvent(details, new Event('toggle'));
}

describe('the blocks of a guide', () => {
  it('marks the scenes only while the answers are open', () => {
    const { container } = showBlocks(fixture.scenesWithAnswers);
    expect(screen.getByText('Which line belongs to Mara?')).toBeVisible();
    expect(screen.getAllByRole('heading', { level: 3 })).toHaveLength(2);
    expect(container.querySelectorAll('mark')).toHaveLength(0);
    setOpen('Show the answers', true);
    const marks = [...container.querySelectorAll('mark')].map((mark) => mark.textContent);
    expect(marks).toEqual([
      expect.stringMatching(/^she meant never .*1\.$/),
      expect.stringMatching(/^told everybody why .*2\.$/),
    ]);
    // The notes are numbered through both cards, and a screen reader hears the number.
    expect(screen.getByText('(note 2)')).toBeInTheDocument();
    setOpen('Show the answers', false);
    expect(container.querySelectorAll('mark')).toHaveLength(0);
  });

  it('says that a crossed-out line is a slip, and shows no answers without marks', () => {
    const { container } = showBlocks(fixture.scenesWithSlip);
    expect(container.querySelector('del')).toHaveTextContent('Slip: Her brown eyes closed.');
    expect(screen.getByText('Look it up first.')).toBeVisible();
    expect(screen.queryByText('Show the answers')).toBeNull();
  });

  it('shows a marked scene with its notes', () => {
    const { container } = showBlocks(fixture.markedScene);
    expect(container.querySelectorAll('mark')).toHaveLength(2);
    expect(screen.getByText('The letter is still unread.')).toBeVisible();
  });

  it('shows a filled card as labels with their texts', () => {
    showBlocks(fixture.filledCard);
    expect(screen.getByRole('heading', { level: 3, name: 'Jonas Reed' })).toBeVisible();
    expect(screen.getAllByRole('term').map((term) => term.textContent)).toEqual([
      'Wants',
      'Never does',
    ]);
    expect(screen.getByText('ch. 3')).toBeVisible();
  });

  it('shows a line in time as a list in order', () => {
    showBlocks(fixture.lineInTime);
    const points = within(screen.getByRole('list')).getAllByRole('listitem');
    expect(points.map((point) => point.textContent)).toEqual([
      'The ferry leaves.',
      'HereThe storm starts.',
      'Nobody is on the other side.',
    ]);
  });

  it('ticks a question and says that it is not saved', () => {
    showBlocks(fixture.checklist);
    const box = screen.getByRole('checkbox', { name: 'Does Mara still hate boats?' });
    fireEvent.click(box);
    expect(box).toBeChecked();
    expect(screen.getByRole('group', { name: 'Checklist' })).toHaveAccessibleDescription(
      'The check marks are not saved. They clear when the page reloads.',
    );
  });

  it('shows a picture with its description and the list of its marks', () => {
    showBlocks(fixture.pictureWithMarks);
    expect(screen.getByRole('img', { name: 'A hand-drawn map of an island.' })).toBeVisible();
    expect(screen.getByRole('heading', { level: 3, name: 'The bay' })).toBeVisible();
  });

  it('still shows the step when a block is unknown', () => {
    showBlocks({ type: 'somethingNew' }, fixture.markedScene);
    expect(screen.getByText('Text.')).toBeVisible();
    expect(screen.getByText('A sound starts the scene.')).toBeVisible();
  });

  it('shows the picture at the top, and nothing for a guide without one', () => {
    const { container, unmount } = renderWithProviders(
      <GuideTopPicture content={guide} language="en" />,
      'en',
    );
    expect(screen.getByRole('img', { name: 'The map at the top.' })).toBeVisible();
    expect(container.querySelector('strong')).toHaveTextContent('start');
    unmount();
    const plain = { ...guide, picture: null };
    const empty = renderWithProviders(<GuideTopPicture content={plain} language="en" />, 'en');
    expect(empty.container.querySelector('figure')).toBeNull();
  });
});

describe('the challenge', () => {
  /** Shows an exercise. */
  function showExercise(tryIt: typeof guide.tryIt) {
    renderWithProviders(
      <MemoryRouter>
        <GuideTryIt tryIt={tryIt} guideKey="how-to-test-a-guide" language="en" />
      </MemoryRouter>,
      'en',
    );
  }

  it('shows its limit, rules, line in time and question, and keeps the sample closed', () => {
    showExercise(guide.tryIt);
    expect(screen.getByText('Two hundred words, no names')).toBeVisible();
    expect(screen.queryByText('Try it · 10 minutes')).toBeNull();
    const rules = screen.getByRole('list', { name: 'Rules' });
    expect(within(rules).getAllByRole('listitem')).toHaveLength(2);
    expect(screen.getByText('Your scene')).toBeVisible();
    expect(screen.getByText('Can a reader tell who wrote the letter?')).toBeVisible();
    expect(screen.getByText('See how I did it').closest('details')).not.toHaveAttribute('open');
  });

  it('looks as it did for an exercise without the new parts', () => {
    const { title, text, minutes } = guide.tryIt;
    showExercise({ title, text, minutes });
    expect(screen.getByText('Try it · 10 minutes')).toBeVisible();
    expect(screen.queryByRole('list')).toBeNull();
    expect(screen.queryByText('See how I did it')).toBeNull();
  });
});
