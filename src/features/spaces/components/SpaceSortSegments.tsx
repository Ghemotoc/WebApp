/**
 * SpaceSortSegments: "Latest activity", "Most members" and "Newest" beside "More spaces"
 * (bundle FORUMS-2; NEWLOOK-9b, board F06: the kit's small segmented track replaces the
 * drop-down).
 *
 * Who uses it: SpacesMoreSection. What it calls: CompactSegments; it reports the pick upwards.
 */
import { CompactSegments } from '@/components/ui/CompactSegments';

import { spaceSorts, type SpaceSort } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/** What the control needs. */
export interface SpaceSortSegmentsProps {
  value: SpaceSort;
  onChange: (sort: SpaceSort) => void;
}

/**
 * Renders the three segments, named "Sort spaces" by their hidden legend.
 *
 * @returns the radio group
 */
export function SpaceSortSegments({ value, onChange }: SpaceSortSegmentsProps) {
  const { t } = useSpacesTranslation();
  const options = spaceSorts.map((sort) => ({ value: sort, label: t(`list.sort.${sort}`) }));
  return (
    <CompactSegments
      legend={t('list.sortLabel')}
      name="space-sort"
      options={options}
      value={value}
      onChange={onChange}
    />
  );
}
