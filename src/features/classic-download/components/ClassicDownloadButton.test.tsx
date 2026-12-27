/** Tests for a classic's Download button and its dialog (story S1-E5-31, boards B29 and B29b). */
import { act, fireEvent, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { StoryPageData } from '@/features/reading/api/storyPage';
import { saveFile } from '@/features/data-export/lib/saveFile';
import { renderWithProviders } from '@/test/renderWithProviders';

import { classicChapter, classicStory, freeSourceFacts } from '../classicFixtures';
import { useClassicDownload } from '../hooks/useClassicDownload';
import { downloadClassic, type ClassicDownloadResult } from '../lib/downloadClassic';

import ClassicDownloadButton from './ClassicDownloadButton';

vi.mock('../hooks/useClassicDownload', () => ({ useClassicDownload: vi.fn() }));
vi.mock('../lib/downloadClassic', () => ({ downloadClassic: vi.fn() }));
vi.mock('@/features/data-export/lib/saveFile', () => ({ saveFile: vi.fn() }));
vi.mock('@/lib/supabase', async (original) => ({
  ...(await original<object>()),
  getSupabaseClient: () => Promise.resolve({}),
}));
vi.mock('@/features/library/hooks/useStoryLibraryState', () => ({
  useStoryLibraryState: () => ({ state: { place: { chapterCode: 'c2' } } }),
}));

const made: ClassicDownloadResult = {
  result: 'made',
  fileName: 'The Storm.epub',
  blob: new Blob(['book']),
};

/** Draws the button in English and opens its dialog. */
async function openDialog(story: StoryPageData = classicStory()) {
  renderWithProviders(<ClassicDownloadButton story={story} />, 'en');
  fireEvent.click(screen.getByRole('button', { name: 'Download' }));
  await screen.findByRole('dialog', { name: `Download ${story.title}` });
}

describe('ClassicDownloadButton', () => {
  beforeEach(() => {
    // jsdom has no <dialog> methods, so these stand in for the browser's.
    HTMLDialogElement.prototype.showModal = function showModal() {
      this.open = true;
    };
    HTMLDialogElement.prototype.close = function close() {
      this.open = false;
    };
    vi.mocked(useClassicDownload).mockReturnValue(freeSourceFacts);
    vi.mocked(downloadClassic).mockReset();
    vi.mocked(saveFile).mockReset();
  });

  it('draws nothing when the book may not be downloaded', () => {
    vi.mocked(useClassicDownload).mockReturnValue(null);
    renderWithProviders(<ClassicDownloadButton story={classicStory()} />, 'en');
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
  });

  it('opens on the whole book and EPUB', async () => {
    await openDialog();
    expect(screen.getByRole('radio', { name: 'The whole book' })).toBeChecked();
    expect(screen.getByRole('radio', { name: /^EPUB/ })).toBeChecked();
    expect(screen.getByText('3 chapters')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Download EPUB' })).toBeEnabled();
  });

  it('starts One chapter at the chapter the reader is in', async () => {
    await openDialog();
    fireEvent.click(screen.getByRole('radio', { name: 'One chapter' }));
    const list = screen.getByRole('combobox', { name: 'Chapter' });
    expect(list).toHaveDisplayValue('Chapter 2: Part 2 of the storm');
    vi.mocked(downloadClassic).mockResolvedValue(made);
    fireEvent.click(screen.getByRole('radio', { name: /^PDF/ }));
    fireEvent.click(screen.getByRole('button', { name: 'Download PDF' }));
    await waitFor(() => expect(downloadClassic).toHaveBeenCalled());
    const choice = vi.mocked(downloadClassic).mock.calls[0]?.[2];
    expect(choice).toEqual({ chapterCode: 'c2', format: 'pdf' });
  });

  it('counts poems in a book of poems', async () => {
    await openDialog(classicStory({ categorySlug: 'poetry' }));
    expect(screen.getByRole('radio', { name: 'One poem' })).toBeInTheDocument();
    expect(screen.getByText('3 poems')).toBeInTheDocument();
  });

  it('offers no PDF in a language whose letters it cannot draw, and says why', async () => {
    await openDialog(classicStory({ languageCode: 'ja' }));
    expect(screen.queryByRole('radio', { name: /^PDF/ })).not.toBeInTheDocument();
    expect(screen.getByText('A PDF can’t show Japanese yet.')).toBeInTheDocument();
  });

  it('counts the chapters that arrived, then stays open with the name of the file', async () => {
    let finish: (answer: ClassicDownloadResult) => void = () => undefined;
    vi.mocked(downloadClassic).mockImplementation((_story, _facts, _choice, tools) => {
      tools.onChapter(2);
      return new Promise((resolve) => (finish = resolve));
    });
    await openDialog();
    fireEvent.click(screen.getByRole('button', { name: 'Download EPUB' }));
    expect(await screen.findByText('2 of 3 chapters')).toBeInTheDocument();
    expect(screen.getByRole('progressbar')).toHaveAttribute('value', '2');
    expect(screen.getByRole('button', { name: 'Stop' })).toHaveFocus();
    act(() => finish(made));
    expect(await screen.findByText(/Saved as The Storm\.epub/)).toBeInTheDocument();
    expect(saveFile).toHaveBeenCalledOnce();
  });

  it('saves nothing after Stop, even when the file is finished a moment later', async () => {
    let finish: (answer: ClassicDownloadResult) => void = () => undefined;
    let signal: AbortSignal | undefined;
    vi.mocked(downloadClassic).mockImplementation((_story, _facts, _choice, tools) => {
      signal = tools.signal;
      return new Promise((resolve) => (finish = resolve));
    });
    await openDialog();
    fireEvent.click(screen.getByRole('button', { name: 'Download EPUB' }));
    await waitFor(() => expect(signal).toBeDefined());
    fireEvent.click(screen.getByRole('button', { name: 'Stop' }));
    expect(signal?.aborted).toBe(true);
    await act(async () => {
      finish(made);
      await Promise.resolve();
    });
    expect(saveFile).not.toHaveBeenCalled();
    expect(screen.getByRole('button', { name: 'Download EPUB' })).toBeInTheDocument();
  });

  it('names the chapter where it stopped and tries again with the same choice', async () => {
    const stop = Object.assign(new Error('gone'), { name: 'ChapterStopError', chapterNumber: 3 });
    vi.mocked(downloadClassic).mockRejectedValueOnce(stop).mockResolvedValueOnce(made);
    await openDialog();
    fireEvent.click(screen.getByRole('button', { name: 'Download EPUB' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'The download stopped at chapter 3. No file was saved. Check the connection and try again.',
    );
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(await screen.findByText(/Saved as The Storm\.epub/)).toBeInTheDocument();
  });

  it('takes the PDF away when the book is too long for one, and still offers a chapter', async () => {
    vi.mocked(downloadClassic).mockResolvedValue({ result: 'noPdf', reason: 'length' });
    await openDialog(classicStory({ chapters: [classicChapter(1), classicChapter(2)] }));
    fireEvent.click(screen.getByRole('radio', { name: /^PDF/ }));
    fireEvent.click(screen.getByRole('button', { name: 'Download PDF' }));
    expect(await screen.findByText(/too long for a PDF/)).toBeInTheDocument();
    expect(screen.queryByRole('radio', { name: /^PDF/ })).not.toBeInTheDocument();
    fireEvent.click(screen.getByRole('radio', { name: 'One chapter' }));
    expect(screen.getByRole('radio', { name: /^PDF/ })).toBeInTheDocument();
  });
});
