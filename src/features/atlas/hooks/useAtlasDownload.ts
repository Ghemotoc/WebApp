/**
 * useAtlasDownload: makes the Atlas PDF from the dialog (story PREMIUM-3; board E43).
 *
 * It gathers the words the file needs (the same plan words as Download my data, so the PDF reads
 * like the Atlas), the writer's name and today's date, then runs makeAtlasPdf() and says how it
 * went: saved, the Premium note (a free writer once premium closes, board E44) or a plain failure.
 * Who calls it: AtlasDownloadForm. What it calls: lib/makeAtlasPdf.ts, useMyNames, and the Word
 * and plan words from src/features/data-export/hooks/useDataExport.ts.
 */
import { useState } from 'react';

import { requireClient, useMyNames } from '@/features/account/hooks/useMyNames';
import { usePlanText, useWordLabels } from '@/features/data-export/hooks/useDataExport';
import { formatLocalDate, formatLocalShortDate } from '@/lib/local-time';

import { refusalHintOf } from '../api/checkedAnswer';
import { makeAtlasPdf, type AtlasPdfRequest, type AtlasPdfWords } from '../lib/makeAtlasPdf';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** How the last press went. */
export type AtlasDownloadState =
  | { kind: 'idle' }
  | { kind: 'making' }
  | { kind: 'saved'; fileName: string }
  | { kind: 'premium' }
  | { kind: 'failed' };

/**
 * The words for the file, in the interface language.
 *
 * @returns the words makeAtlasPdf() takes
 */
function useAtlasPdfWords(): AtlasPdfWords {
  const { t, i18n } = useAtlasTranslation();
  const { names } = useMyNames();
  const { wordLabels } = useWordLabels();
  const planText = usePlanText();
  return {
    plan: {
      ...planText,
      chapterNumber: wordLabels.chapterNumber,
      formatDate: (isoDate) => formatLocalDate(new Date(isoDate), i18n.language),
    },
    labels: wordLabels,
    atlasWord: t('download.atlasWord'),
    today: formatLocalShortDate(new Date(), i18n.language),
    writerName: names?.penName ?? names?.handle ?? '',
    emptyNote: planText.own('plan.empty'),
  };
}

/**
 * Makes the PDF for one story.
 *
 * @param storySlug - the story whose Atlas is open
 * @returns state and download(request)
 */
export function useAtlasDownload(storySlug: string) {
  const words = useAtlasPdfWords();
  const [state, setState] = useState<AtlasDownloadState>({ kind: 'idle' });

  /** Makes and saves the file, then says how it went. */
  async function download(request: AtlasPdfRequest) {
    setState({ kind: 'making' });
    try {
      const fileName = await makeAtlasPdf(await requireClient(), storySlug, request, words);
      setState(fileName === null ? { kind: 'failed' } : { kind: 'saved', fileName });
    } catch (error: unknown) {
      // A free writer once premium closes sees the Premium note; anything else is a plain failure.
      setState(refusalHintOf(error) === 'premium' ? { kind: 'premium' } : { kind: 'failed' });
    }
  }

  return { state, download, today: words.today, atlasWord: words.atlasWord };
}
