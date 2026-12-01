/**
 * useStaffMenuState and useOpenMenuGroups: the folding side menu's state (story S1-E11-41).
 *
 * Who calls it: components/StaffSideMenu.tsx calls useStaffMenuState (the fold, which also narrows
 * the menu's column, and the remembered groups) and useOpenMenuGroups (which groups show their
 * links).
 * What it calls: lib/staffMenuMemory.ts (this device's memory for the signed-in staff account).
 */
import { useState } from 'react';

import { useSession } from '@/features/auth/hooks/useSession';

import {
  emptyStaffMenuMemory,
  readStaffMenuMemory,
  saveStaffMenuMemory,
  type StaffMenuMemory,
} from '../lib/staffMenuMemory';
import type { StaffMenuGroup } from '../staffAreas';

/** The menu's remembered state and the two ways to change it. */
export interface StaffMenuState {
  /** True when the menu is folded to the 64 px rail of icons (criterion 4). */
  isFolded: boolean;
  /** Folds or unfolds the menu, and remembers it on this device. */
  setFolded: (isFolded: boolean) => void;
  /** The groups the person opened or closed by hand (criterion 3). */
  groupChoices: StaffMenuMemory['groups'];
  /** Remembers that the person opened (true) or closed (false) a group. */
  chooseGroup: (group: StaffMenuGroup, isOpen: boolean) => void;
  /** Unfolds the menu with one group open, in one change (a group pressed on the rail). */
  unfoldWithGroup: (group: StaffMenuGroup) => void;
}

/**
 * Holds the side menu's state for the signed-in staff account on this device.
 *
 * @returns the state and its setters (nothing is read or saved while nobody is signed in)
 */
export function useStaffMenuState(): StaffMenuState {
  const { userId } = useSession();
  const [stored, setStored] = useState(() => ({
    userId,
    memory: userId === null ? emptyStaffMenuMemory : readStaffMenuMemory(userId),
  }));
  // Step 1: another account signed in on this device: read that account's own memory.
  let memory = stored.memory;
  if (stored.userId !== userId) {
    memory = userId === null ? emptyStaffMenuMemory : readStaffMenuMemory(userId);
    setStored({ userId, memory });
  }

  /** Step 2: every change is kept on screen and, where storage allows, on this device. */
  function remember(next: StaffMenuMemory) {
    setStored({ userId, memory: next });
    if (userId !== null) saveStaffMenuMemory(userId, next);
  }

  return {
    isFolded: memory.isFolded,
    setFolded: (isFolded) => remember({ ...memory, isFolded }),
    groupChoices: memory.groups,
    chooseGroup: (group, isOpen) =>
      remember({ ...memory, groups: { ...memory.groups, [group]: isOpen } }),
    unfoldWithGroup: (group) =>
      remember({ isFolded: false, groups: { ...memory.groups, [group]: true } }),
  };
}

/** Which groups show their links, and how to open or close one. */
export interface OpenMenuGroups {
  isOpen: (group: StaffMenuGroup) => boolean;
  toggle: (group: StaffMenuGroup) => void;
}

/**
 * Decides which groups are open.
 *
 * A group opens on its own when it holds the page being shown (criterion 1) or when it is urgent
 * (Safety while a removal order is open, criterion 6). Any other group follows the person's
 * remembered choice and starts closed. Closing a group that opened on its own keeps it closed
 * until another page opens, so the heading always works as a switch (criterion 3).
 *
 * @param menu - the remembered state from useStaffMenuState
 * @param autoOpenGroups - the groups that open on their own on this page
 * @param pathname - the page being shown, so a "closed here" choice ends when the page changes
 * @returns the open test and the switch
 */
export function useOpenMenuGroups(
  menu: StaffMenuState,
  autoOpenGroups: StaffMenuGroup[],
  pathname: string,
): OpenMenuGroups {
  const [closedHere, setClosedHere] = useState<{ pathname: string; groups: StaffMenuGroup[] }>({
    pathname,
    groups: [],
  });
  // Step 1: a new page forgets the "closed here" choices, so its own group opens again.
  const closedOnThisPage = closedHere.pathname === pathname ? closedHere.groups : [];

  /** Whether a group shows its links now. */
  function isOpen(group: StaffMenuGroup): boolean {
    // Step 2: the person's own "open" always wins.
    if (menu.groupChoices[group] === true) return true;
    // Step 3: otherwise only the page's group and an urgent group open, unless closed here.
    return autoOpenGroups.includes(group) && !closedOnThisPage.includes(group);
  }

  /** Opens a closed group or closes an open one, and remembers it. */
  function toggle(group: StaffMenuGroup) {
    const willOpen = !isOpen(group);
    menu.chooseGroup(group, willOpen);
    const others = closedOnThisPage.filter((closed) => closed !== group);
    setClosedHere({ pathname, groups: willOpen ? others : [...others, group] });
  }

  return { isOpen, toggle };
}
