/**
 * The hooks behind "Download" on the Chapters page (bundle NEWLOOK-7a, board D19).
 *
 * useStoryDownloadDocument() reads the writer's data file once the dialog opens, so the dialog can
 * say how many chapters and notes the file will hold; useMakeStoryDownload() makes the file from
 * the same data file and hands it to the browser.
 * Who calls them: StoryDownloadDialog. What they call: api/dataExport.ts, lib/storyDownloadChoice.ts
 * and, only when Download is pressed, lib/storyDownload.ts with the Word and PDF builders.
 */
import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { formatLocalDate } from '@/lib/local-time';

import { fetchDataExportDocument, type DataExportDocument } from '../api/dataExport';
import type { StoryDownloadChoice } from '../lib/storyDownloadChoice';
import { saveFile } from '../lib/saveFile';
import { useDataExportTranslation } from '../registerDataExportTranslations';

import { usePlanText, useWordLabels } from './useDataExport';

/**
 * The writer's data file, read while the dialog is open.
 *
 * @param isOpen - false while the dialog is closed: nothing is read
 * @returns TanStack Query's result
 */
export function useStoryDownloadDocument(isOpen: boolean) {
  const { userId } = useSession();
  return useQuery<DataExportDocument>({
    queryKey: ['story-download-document', userId],
    enabled: isOpen && userId !== null,
    // A minute is enough: the writer may edit a chapter and download again straight after.
    staleTime: 60_000,
    retry: false,
    queryFn: async () => fetchDataExportDocument(await requireClient()),
  });
}

/** Where making the file is: waiting, making it, or failed. */
export type StoryDownloadPhase = 'idle' | 'making' | 'failed';

/**
 * "Download Word file" and the others: make the file, then save it.
 *
 * @returns the phase and make(document, choice), which answers true once the file is saved
 */
export function useMakeStoryDownload() {
  const { i18n } = useDataExportTranslation();
  const { wordLabels, statusLabels } = useWordLabels();
  const planText = usePlanText();
  const [phase, setPhase] = useState<StoryDownloadPhase>('idle');

  /** Makes the file from the data file and the choice, then hands it to the browser. */
  async function make(document: DataExportDocument, choice: StoryDownloadChoice) {
    setPhase('making');
    try {
      // The builders load here, only once the writer asks for a file.
      const { makeStoryDownload } = await import('../lib/storyDownload');
      const file = await makeStoryDownload(document, choice, {
        client: await requireClient(),
        wordLabels,
        statusLabels,
        planText,
        formatDate: (isoDate) => formatLocalDate(new Date(isoDate), i18n.language),
      });
      saveFile(file);
      setPhase('idle');
      return true;
    } catch (error) {
      // The dialog says it in plain words; the reason goes to the console for whoever debugs it.
      console.error(error);
      setPhase('failed');
      return false;
    }
  }

  return { phase, make, reset: () => setPhase('idle') };
}
