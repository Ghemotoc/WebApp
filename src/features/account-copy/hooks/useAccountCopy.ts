/**
 * useAccountCopy: what a banned person's link points to, and making the file (S1-E13-10).
 *
 * Who calls it: AccountCopyPage. What it calls: api/accountCopy.ts, then Download my data's own builder
 * (buildDataExportZip()), loaded only on the press because it brings the Word, PDF and ZIP libraries. The
 * file is made in this browser (ADR 0012): no server keeps it. After a press the link is read again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import {
  useExportGuideWords,
  useLibraryLabels,
  usePlanText,
  useWordLabels,
} from '@/features/data-export/hooks/useDataExport';
import { saveFile } from '@/features/data-export/lib/saveFile';
import { formatLocalDate } from '@/lib/local-time';

import {
  downloadCopyPicture,
  fetchAccountCopyLink,
  openAccountCopy,
  type AccountCopyLink,
} from '../api/accountCopy';
import { useAccountCopyTranslation } from '../registerAccountCopyTranslations';

/** The cache key of one link. */
const accountCopyKey = (token: string) => ['account-copy-link', token];

/** How a press ended: the file was saved, or the link no longer opens. */
interface MadeCopy {
  outcome: 'ok' | 'gone' | 'used' | 'expired';
  openUntil: string | null;
}

/**
 * Every word the files need, in the page's language.
 *
 * @returns the options for buildDataExportZip(), without the client
 */
function useFileWords() {
  const { i18n } = useAccountCopyTranslation();
  const { wordLabels, statusLabels } = useWordLabels();
  const planText = usePlanText();
  const libraryLabels = useLibraryLabels();
  const guideWords = useExportGuideWords();
  const formatDate = (isoDate: string) => formatLocalDate(new Date(isoDate), i18n.language);
  return { wordLabels, statusLabels, planText, libraryLabels, guideWords, formatDate };
}

/**
 * Follows one link.
 *
 * @param token - the token from the link ("" when the link has none)
 * @returns link (null for one that doesn't work, undefined while loading), loadFailed, make() with
 *   isMaking and makeFailed, and made: how the last press ended
 */
export function useAccountCopy(token: string) {
  const queryClient = useQueryClient();
  const words = useFileWords();
  const link = useQuery<AccountCopyLink | null>({
    queryKey: accountCopyKey(token),
    enabled: token !== '',
    queryFn: async () => fetchAccountCopyLink(await requireClient(), token),
  });
  const making = useMutation({
    mutationFn: async (): Promise<MadeCopy> => {
      const client = await requireClient();
      // Step 1: the builder first, so a failed load doesn't start the link's hour.
      const { buildDataExportZip } = await import('@/features/data-export/lib/runDataExport');
      // Step 2: the data file; the first press starts the hour.
      const opened = await openAccountCopy(client, token);
      if (opened.outcome !== 'ok') return { outcome: opened.outcome, openUntil: null };
      // Step 3: the ZIP, then the browser's downloads.
      const { zip } = await buildDataExportZip(opened.document, {
        client,
        ...words,
        loadPicture: (picture) => downloadCopyPicture(token, picture),
      });
      const blob = new Blob([Uint8Array.from(zip)], { type: 'application/zip' });
      saveFile({ fileName: `data-${opened.document.made_at.slice(0, 10)}.zip`, blob });
      return { outcome: 'ok', openUntil: opened.openUntil };
    },
    onSettled: () => queryClient.invalidateQueries({ queryKey: accountCopyKey(token) }),
  });
  return {
    link: token === '' ? null : link.data,
    loadFailed: link.isError,
    make: () => making.mutate(),
    isMaking: making.isPending,
    makeFailed: making.isError,
    made: making.data ?? null,
  };
}
