/**
 * useNamesLanguages and useNamesToWrite: the interface languages, what one language still lacks, and saving names in it (story S1-E18-16).
 *
 * Who calls it: components/staff/NamesByLanguage.tsx. What it calls: api/namesToWrite.ts. After a
 * save it reads the list again and drops the cached tags, genres and moods, so this browser shows
 * the new names at once.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { WebsiteContentError } from '@/features/website/api/websiteContentStore';

import {
  fetchNamesLanguages,
  fetchNamesToWrite,
  saveNames,
  type NamesLanguage,
  type NameToWrite,
  type SavedNames,
  type WrittenName,
} from '../api/namesToWrite';

/** What one language's part of the view gets. */
export interface NamesToWrite {
  missing: NameToWrite[];
  isLoading: boolean;
  /** Why the lists can't show or the names can't be saved, or null. */
  failure: WebsiteContentError['failure'] | null;
  save: (names: WrittenName[]) => void;
  isSaving: boolean;
  /** What the last save did, or null. */
  result: SavedNames | null;
}

/**
 * The page's word for anything thrown.
 *
 * @param error - what was thrown, or null
 * @returns the failure, or null when nothing was thrown
 */
function failureOf(error: unknown): NamesToWrite['failure'] {
  if (error === null) return null;
  return error instanceof WebsiteContentError ? error.failure : 'unreachable';
}

/**
 * The interface languages staff can write names in.
 *
 * @returns the languages (empty until they arrive) and why they can't show, or null
 */
export function useNamesLanguages(): Pick<NamesToWrite, 'failure'> & {
  languages: NamesLanguage[];
} {
  const languages = useQuery({
    queryKey: ['names-to-write', 'languages'],
    queryFn: async () => fetchNamesLanguages(await requireClient()),
  });
  return { languages: languages.data ?? [], failure: failureOf(languages.error) };
}

/**
 * The names one language lacks, and the save.
 *
 * @param languageCode - the language staff picked
 * @returns the state of that language's part of the view
 */
export function useNamesToWrite(languageCode: string): NamesToWrite {
  const queryClient = useQueryClient();
  const missing = useQuery({
    queryKey: ['names-to-write', 'missing', languageCode],
    queryFn: async () => fetchNamesToWrite(await requireClient(), languageCode),
  });
  const saving = useMutation({
    mutationFn: async (names: WrittenName[]) =>
      saveNames(await requireClient(), languageCode, names),
    // Read everything that shows a name again, also after a failure halfway a long list.
    onSettled: async () => {
      const staleKeys = [
        'names-to-write',
        'tag-catalogue',
        'tag-queue',
        'story-genres',
        'story-moods',
      ];
      await Promise.all(staleKeys.map((key) => queryClient.invalidateQueries({ queryKey: [key] })));
    },
  });
  return {
    missing: missing.data ?? [],
    isLoading: missing.isLoading,
    failure: failureOf(saving.error ?? missing.error),
    save: (names) => saving.mutate(names),
    isSaving: saving.isPending,
    result: saving.data ?? null,
  };
}
