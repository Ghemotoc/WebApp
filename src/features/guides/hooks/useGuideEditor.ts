/**
 * useGuideEditor: the writing guides in one language, for Staff › Guides (story GUIDES-4).
 *
 * Who calls it: GuidesStaffPage. What it calls: api/staff/guideEditor.ts. After every action it
 * reads the versions again and drops the cached public guides, so staff see the website as
 * visitors will. The last failure keeps the database's list of fields to fix, for the shared
 * EditorFeedback and for moving the focus to the first field named.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { WebsiteContentError } from '@/features/website/api/websiteContentStore';
import type { GuideContentKind } from '@/schemas/guides';

import { guideEditor, type GuideDraftInput } from '../api/staff/guideEditor';

/**
 * One editor action. A save, a review request and a publish carry the form as it is, so what is
 * reviewed or goes live is exactly what staff see; `draftId` is the draft already saved, used as
 * it is when the form has not changed (saving again would clear its review).
 */
export type GuideEditorAction =
  | { kind: 'save'; draft: GuideDraftInput }
  | { kind: 'askReview'; draft: GuideDraftInput; draftId: string | null; isChanged: boolean }
  | { kind: 'approve'; versionId: string }
  | { kind: 'sendBack'; versionId: string; note: string }
  | { kind: 'publish'; draft: GuideDraftInput; draftId: string | null; isChanged: boolean }
  | { kind: 'remove'; guideKind: GuideContentKind; entryKey: string; languageCode: string }
  | { kind: 'restore'; versionId: string };

/** What the last action did, for the message under the buttons. */
export interface GuideEditorOutcome {
  action: GuideEditorAction['kind'];
  /** The go-live day after a publish. */
  goesLive: string | null;
}

type Editor = ReturnType<typeof guideEditor>;

/**
 * The draft to act on: the saved one when the form is unchanged, otherwise the form saved now.
 *
 * @returns the draft's id
 */
async function draftIdFor(
  editor: Editor,
  action: { draft: GuideDraftInput; draftId: string | null; isChanged: boolean },
): Promise<string> {
  if (action.draftId !== null && !action.isChanged) return action.draftId;
  return editor.saveDraft(action.draft);
}

/**
 * Carries out one action.
 *
 * @param action - what to do
 * @returns the outcome
 */
async function runAction(action: GuideEditorAction): Promise<GuideEditorOutcome> {
  const editor = guideEditor(await requireClient());
  const done = { action: action.kind, goesLive: null };
  // Step 1: the actions that start from the form.
  if (action.kind === 'save') {
    await editor.saveDraft(action.draft);
    return done;
  }
  if (action.kind === 'askReview') {
    await editor.askReview(await draftIdFor(editor, action));
    return done;
  }
  if (action.kind === 'publish') {
    return { ...done, goesLive: await editor.publish(await draftIdFor(editor, action)) };
  }
  // Step 2: the actions on a version or an entry.
  if (action.kind === 'approve') await editor.review(action.versionId, true, '');
  if (action.kind === 'sendBack') await editor.review(action.versionId, false, action.note);
  if (action.kind === 'remove') {
    await editor.unpublish(action.guideKind, action.entryKey, action.languageCode);
  }
  if (action.kind === 'restore') await editor.restore(action.versionId);
  return done;
}

/**
 * Turns anything thrown into a WebsiteContentError.
 *
 * @param error - what was thrown
 * @returns the error to show
 */
function asWebsiteError(error: unknown): WebsiteContentError {
  if (error instanceof WebsiteContentError) return error;
  return new WebsiteContentError('unreachable', String(error), [], null);
}

/**
 * Reads every guide version in one language, with the reviews.
 *
 * @param languageCode - for example 'en'
 * @returns the query
 */
export function useGuideVersions(languageCode: string) {
  return useQuery({
    queryKey: ['guide-versions', languageCode],
    retry: false,
    queryFn: async () => guideEditor(await requireClient()).listVersions(languageCode),
  });
}

/**
 * Follows the guides in one language.
 *
 * @param languageCode - for example 'en'
 * @returns the versions and reviews, the load state, act() and the last outcome or failure
 */
export function useGuideEditor(languageCode: string) {
  const queryClient = useQueryClient();
  const [outcome, setOutcome] = useState<GuideEditorOutcome | null>(null);
  const versions = useGuideVersions(languageCode);
  const mutation = useMutation({
    mutationFn: runAction,
    onMutate: () => setOutcome(null),
    onSuccess: async (result) => {
      setOutcome(result);
      await queryClient.invalidateQueries({ queryKey: ['guide-versions'] });
      await queryClient.invalidateQueries({ queryKey: ['website-content'] });
    },
  });
  return {
    versions: versions.data?.versions ?? [],
    reviews: versions.data?.reviews ?? [],
    isLoading: versions.isPending,
    loadFailure: versions.isError ? asWebsiteError(versions.error) : null,
    /** Runs an action; resolves true when it worked (the failure is in `failure` otherwise). */
    act: (action: GuideEditorAction) =>
      mutation.mutateAsync(action).then(
        () => true,
        () => false,
      ),
    isActing: mutation.isPending,
    failure: mutation.isError ? asWebsiteError(mutation.error) : null,
    outcome,
    /** Clears the last outcome and failure, when another entry opens. */
    reset: () => {
      mutation.reset();
      setOutcome(null);
    },
  };
}

/** What the hook gives, for the components that receive it. */
export type GuideEditorState = ReturnType<typeof useGuideEditor>;
