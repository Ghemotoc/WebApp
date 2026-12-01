/**
 * useSaveHeadlineAndWebsite: saves the headline and website from Settings (C04).
 *
 * Who calls it: HeadlineWebsiteForm. What it calls: api/profileLine.ts → set_my_headline_and_website().
 * Afterwards every cached profile is refreshed, so the person’s own profile shows the new headline and website.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { HeadlineError, saveMyHeadlineAndWebsite, type HeadlineFailure } from '../api/profileLine';

import { writerProfileQueryKey } from './useWriterProfile';

/** What the form sends: both fields as typed. */
export interface HeadlineFields {
  headline: string;
  website: string;
}

/**
 * The reason the last save failed, or null when it didn't.
 *
 * @param hasFailed - whether it failed
 * @param error - what it threw
 * @returns the reason; unreachable for anything that isn’t a HeadlineError
 */
function failureOf(hasFailed: boolean, error: unknown): HeadlineFailure | null {
  if (!hasFailed) return null;
  return error instanceof HeadlineError ? error.failure : 'unreachable';
}

/**
 * Saves the headline and website together.
 *
 * @returns save({ headline, website }) (resolves to true when saved), isSaving, isSaved and failure
 */
export function useSaveHeadlineAndWebsite() {
  const queryClient = useQueryClient();
  const save = useMutation({
    mutationFn: async (fields: HeadlineFields) =>
      saveMyHeadlineAndWebsite(await requireClient(), fields.headline, fields.website),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: [writerProfileQueryKey] }),
  });
  return {
    save: async (fields: HeadlineFields) => {
      const saved = await save.mutateAsync(fields).catch(() => null);
      return saved !== null;
    },
    isSaving: save.isPending,
    isSaved: save.isSuccess,
    failure: failureOf(save.isError, save.error),
    reset: () => save.reset(),
  };
}
