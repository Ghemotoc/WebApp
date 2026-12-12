/**
 * The groups Settings is split into, one shown at a time (bundle PROFILE-1, 6 Nov 2026: Robert,
 * 11:21 UTC: "it's very long, you need to scroll a lot, so I will need it to be compartmentalized
 * a bit better"; seven groups since NEWLOOK-12a, the menu of boards J01 to J34).
 *
 * Each group has a key, which is also its address (/settings#privacy), and the anchors of the
 * panels inside it. Emails, notices and other screens link to those anchors (/settings#teacher-
 * badge, /settings#download-my-stories), so an anchor opens the group that holds it.
 * Who uses it: hooks/useSettingsGroup.ts and components/SettingsPage.tsx. What it calls: nothing.
 */

/**
 * Every group, in the order of the menu: the seven links of the new look's boards (NEWLOOK-12a,
 * J01 to J34: Account, Profile, Reading and look, Privacy and safety, Notifications, Plan, Data
 * and downloads). The older groups became parts of these: Appearance sits in Reading and look
 * (J05), Language, Help and support and Delete account in Account (J06, J14, J16), Messages in
 * Privacy and safety (J09).
 */
export const settingsGroupKeys = [
  // Email and logging in, signed-in devices, language, connected apps, help and the way out.
  'account',
  'profile',
  // The theme, then how chapters look, the reader's layout, reading days, writing days and
  // offline reading (READSET-1, board J34; J05 draws the theme first).
  'reading',
  // Who can find and message the member, what a parent agreed to and blocked accounts.
  'privacy',
  'notifications',
  // The member's plan and the comparison of the plans (board J27).
  'plan',
  'download-my-data',
] as const;

/** One group's key. */
export type SettingsGroupKey = (typeof settingsGroupKeys)[number];

/**
 * The group Settings opens on when the address names none: Profile, the board's "First screen"
 * (J01), though the menu lists Account first.
 */
export const firstSettingsGroup: SettingsGroupKey = 'profile';

/**
 * The anchors inside each group that other screens link to, besides the group's own key. Keep
 * this in step with the panels each group shows in SettingsGroupPanel.tsx. The keys of the
 * older groups (appearance, language, messages, support, delete-account) are anchors now, so
 * their addresses in emails and notices still open the right place.
 */
const anchorsOfGroup: Record<SettingsGroupKey, readonly string[]> = {
  // Ways to log in shows nothing while its sign-in flags are off; its old address
  // (/settings#ways-to-log-in, in emails) still opens Account.
  account: ['ways-to-log-in', 'language', 'reading-languages', 'support', 'delete-account'],
  profile: ['forum-signature', 'teacher-badge'],
  // Library's "Change in Settings" opens Reading days (READSET-2).
  reading: [
    'appearance',
    'chapter-look',
    'reader-layout',
    'reading-days',
    'writing-days',
    'offline-reading',
  ],
  privacy: ['parent-consent', 'messages'],
  notifications: [],
  plan: [],
  'download-my-data': ['download-my-stories', 'data-requests', 'archived-stories'],
};

/**
 * True when a text is one of the group keys.
 *
 * @returns whether it names a group
 */
function isGroupKey(text: string): text is SettingsGroupKey {
  return (settingsGroupKeys as readonly string[]).includes(text);
}

/**
 * The group an address's hash opens: the group it names, the group holding the anchor it names,
 * or the first group for anything else (no hash, or an unknown one).
 *
 * @param hash - the address's hash, with or without its leading "#"
 * @returns the group to show
 */
export function settingsGroupOfHash(hash: string): SettingsGroupKey {
  // Step 1: drop the "#"; anchors are plain words with hyphens, so nothing needs decoding.
  const anchor = hash.replace(/^#/, '');
  if (anchor === '') return firstSettingsGroup;
  // Step 2: a group's own key opens it.
  if (isGroupKey(anchor)) return anchor;
  // Step 3: an anchor inside a group opens that group.
  const holder = settingsGroupKeys.find((key) => anchorsOfGroup[key].includes(anchor));
  return holder ?? firstSettingsGroup;
}
