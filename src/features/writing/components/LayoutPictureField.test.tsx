/**
 * Tests for a photo in the recipe and how-to boxes (S1-E3-14): the button that adds one, the
 * dialog's hand-over, the alt text, removing it, and what shows while picture uploads are off.
 */
import { fireEvent, screen, waitFor, within } from '@testing-library/react';
import { useState } from 'react';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';

import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { renderWithProviders } from '@/test/renderWithProviders';
import type { LayoutPicture } from '@/schemas/layoutFields';

import { EditingChapterContext } from '../lib/editingChapter';

import { LayoutPictureField } from './LayoutPictureField';

const { upload } = vi.hoisted(() => ({ upload: vi.fn() }));

vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({ useFeatureFlags: vi.fn() }));
vi.mock('@/features/pictures/hooks/useChapterPictures', () => ({
  useMyPictureStates: () => ({ pictures: {}, loadFailed: false }),
  useChapterPictureUpload: () => ({ upload, reset: vi.fn(), error: null, isUploading: false }),
}));

const photo: LayoutPicture = { id: '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01', alt: 'Dough' };

/** Turns picture uploads on or off for the next drawing. */
function setUploads(isOn: boolean) {
  vi.mocked(useFeatureFlags).mockReturnValue({
    isOn: () => isOn,
  } as unknown as ReturnType<typeof useFeatureFlags>);
}

/** The field with its photo kept in state, as a step keeps it. */
function Harness({ start }: { start: LayoutPicture | null }) {
  const [picture, setPicture] = useState(start);
  return (
    <EditingChapterContext value="chapter-1">
      <LayoutPictureField
        id="step-1-picture"
        rowName="Step 1"
        picture={picture}
        onChange={setPicture}
      />
      <p data-testid="saved">{JSON.stringify(picture)}</p>
    </EditingChapterContext>
  );
}

// jsdom has no modal dialogs: open and close by the attribute, as the browser would.
beforeAll(() => {
  HTMLDialogElement.prototype.showModal = function showModal(this: HTMLDialogElement) {
    this.setAttribute('open', '');
  };
  HTMLDialogElement.prototype.close = function close(this: HTMLDialogElement) {
    this.removeAttribute('open');
  };
});

beforeEach(() => {
  upload.mockReset();
  setUploads(true);
});

describe('LayoutPictureField', () => {
  it('adds a photo through the dialog and puts the focus in its alt text', async () => {
    upload.mockResolvedValue({ pictureId: photo.id });
    renderWithProviders(<Harness start={null} />, 'en');
    fireEvent.click(screen.getByRole('button', { name: 'Add picture: Step 1' }));
    const dialog = screen.getByRole('dialog', { name: 'Add a picture' });
    const file = new File(['x'], 'dough.png', { type: 'image/png' });
    fireEvent.change(dialog.querySelector('input[type="file"]') as HTMLInputElement, {
      target: { files: [file] },
    });
    fireEvent.change(within(dialog).getByRole('textbox', { name: /Alt text/ }), {
      target: { value: ' Dough ' },
    });
    fireEvent.click(within(dialog).getByRole('button', { name: 'Add the picture' }));
    const alt = await screen.findByRole('textbox', { name: /Alt text \(required\)/ });
    expect(upload).toHaveBeenCalledWith({ chapterId: 'chapter-1', file });
    expect(screen.getByTestId('saved')).toHaveTextContent(JSON.stringify(photo));
    expect(screen.queryByRole('dialog')).toBeNull();
    await waitFor(() => expect(alt).toHaveFocus());
  });

  it('cancelling the dialog adds nothing and gives the focus back to the button', async () => {
    renderWithProviders(<Harness start={null} />, 'en');
    fireEvent.click(screen.getByRole('button', { name: 'Add picture: Step 1' }));
    fireEvent.click(screen.getByRole('button', { name: 'Cancel' }));
    expect(screen.getByTestId('saved')).toHaveTextContent('null');
    await waitFor(() =>
      expect(screen.getByRole('button', { name: 'Add picture: Step 1' })).toHaveFocus(),
    );
  });

  it('says what is missing when the alt text is emptied', () => {
    renderWithProviders(<Harness start={photo} />, 'en');
    fireEvent.change(screen.getByRole('textbox', { name: /Alt text/ }), { target: { value: '' } });
    expect(screen.getByText(/^Add alt text so readers/)).toBeInTheDocument();
  });

  it('removes the photo and leaves the button that adds one, with the focus on it', async () => {
    renderWithProviders(<Harness start={photo} />, 'en');
    fireEvent.click(screen.getByRole('button', { name: 'Remove picture: Step 1' }));
    expect(screen.getByTestId('saved')).toHaveTextContent('null');
    await waitFor(() =>
      expect(screen.getByRole('button', { name: 'Add picture: Step 1' })).toHaveFocus(),
    );
  });

  it('offers no new photo while picture uploads are off, but keeps one that is there', () => {
    setUploads(false);
    const { unmount } = renderWithProviders(<Harness start={null} />, 'en');
    expect(screen.queryByRole('button')).toBeNull();
    unmount();
    renderWithProviders(<Harness start={photo} />, 'en');
    expect(screen.getByRole('button', { name: 'Remove picture: Step 1' })).toBeInTheDocument();
  });
});
