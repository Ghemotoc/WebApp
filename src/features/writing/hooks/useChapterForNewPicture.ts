/**
 * useChapterForNewPicture: which chapter a new photo of a recipe or guide goes in (S1-E3-14).
 *
 * Who calls it: LayoutPictureField and LayoutPhotoSection. What it calls: useFeatureFlags (the
 * `picture_uploads` switch) and useEditingChapterId.
 */
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { useEditingChapterId } from '../lib/editingChapter';

/**
 * Gives the chapter a new photo would go in.
 *
 * @returns the chapter's row ID; null while picture uploads are off or the chapter isn't known
 */
export function useChapterForNewPicture(): string | null {
  const chapterId = useEditingChapterId();
  const arePicturesOn = useFeatureFlags().isOn('picture_uploads', false);
  return arePicturesOn ? chapterId : null;
}
