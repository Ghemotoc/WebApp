/**
 * useQueueKeysSetting: whether a staff member's work queue keys (J, K, C, N, ?) are on, and the
 * switch that changes it (story S1-E11-46; WCAG 2.1.4, character key shortcuts: a one-letter key
 * must be possible to turn off).
 *
 * Who calls it: hooks/useQueueKeys.ts (to listen or not) and components/list/QueueKeysDialog.tsx
 * (the switch). What it calls: api/staffPreferences.ts (the caller's own staff_preferences row).
 * The switch changes on screen at once and goes back, with a plain message, if the save fails.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';

import { fetchQueueKeysOn, saveQueueKeysOn } from '../api/staffPreferences';

import { requireStaffClient } from './requireStaffClient';

/**
 * Follows the setting.
 *
 * @returns isOn (true until the read says otherwise), setOn(isOn) and saveFailed
 */
export function useQueueKeysSetting() {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  const queryKey = ['staff-queue-keys', userId];

  // Step 1: the saved choice; the keys count as on until it is read.
  const query = useQuery({
    queryKey,
    enabled: userId !== null,
    staleTime: Infinity,
    queryFn: async () => fetchQueueKeysOn(await requireStaffClient()),
  });

  // Step 2: the switch shows the new choice at once and goes back if the save fails.
  const save = useMutation({
    mutationFn: async (isOn: boolean) => {
      if (userId === null) throw new Error('Not signed in.');
      await saveQueueKeysOn(await requireStaffClient(), userId, isOn);
    },
    onMutate: (isOn: boolean) => {
      const before = queryClient.getQueryData<boolean>(queryKey);
      queryClient.setQueryData(queryKey, isOn);
      return { before };
    },
    onError: (_error, _isOn, context) => queryClient.setQueryData(queryKey, context?.before),
  });

  return {
    isOn: query.data ?? true,
    setOn: (isOn: boolean) => save.mutate(isOn),
    saveFailed: save.isError,
  };
}
