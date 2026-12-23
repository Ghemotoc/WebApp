/**
 * useReportTarget: what a report is about, the whole item or one of its uploaded pictures (story
 * S1-E10-18, REPORT-1).
 *
 * Why: a report about a story or a profile used to open a case about the story or the profile, so a
 * moderator never saw the picture that was meant. Picking the picture opens a picture case, looked
 * at the same day (PICTURES-LIVE, Robert, 18 Dec 2026).
 * Who calls it: ReportDialog's form. What it calls: api/reports.ts → reportable_pictures().
 */
import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchReportablePictures,
  itemTypesWithPictures,
  type ItemTypeWithPictures,
  type ReportableType,
  type ReportablePicture,
} from '../api/reports';

/** What the choices need: the item when it can show pictures, and what is picked. */
export interface ReportTarget {
  /** The item type, or null when it never shows an uploaded picture. */
  wholeType: ItemTypeWithPictures | null;
  pictures: ReportablePicture[];
  /** The picked picture's ID, or null for the whole item. */
  pickedPictureId: string | null;
  pick: (pictureId: string | null) => void;
  /** What to send: the picture when one is picked, else the item. */
  itemType: ReportableType;
  itemReference: string;
}

/**
 * Follows the choice.
 *
 * @param itemType - the reported item's type
 * @param itemReference - the reported item
 * @returns the choices and what to send; without pictures, always the whole item
 */
export function useReportTarget(itemType: ReportableType, itemReference: string): ReportTarget {
  const [pickedPictureId, setPickedPictureId] = useState<string | null>(null);
  const wholeType = itemTypesWithPictures.find((type) => type === itemType) ?? null;
  // A failed read only takes the extra choice away: the whole item can still be reported.
  const pictures = useQuery({
    queryKey: ['reportable-pictures', itemType, itemReference],
    enabled: wholeType !== null,
    retry: false,
    queryFn: async () =>
      wholeType === null
        ? []
        : fetchReportablePictures(await requireClient(), wholeType, itemReference),
  });
  const isPicture = pickedPictureId !== null;
  return {
    wholeType,
    pictures: pictures.data ?? [],
    pickedPictureId,
    pick: setPickedPictureId,
    itemType: isPicture ? 'picture' : itemType,
    itemReference: isPicture ? pickedPictureId : itemReference,
  };
}
