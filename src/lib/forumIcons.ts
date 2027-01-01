/**
 * The 62 icons a forum or a space can show, in their five groups (S1-E20-28; Robert, 1 Jan 2027,
 * 14:59 to 15:07 UTC; handoff 2027-01-01_forum-icons). The database holds the same list in
 * is_forum_icon() and refuses any other name; forumIcons.test.ts compares the two.
 * Who calls it: ForumIcon, the icon choice of the forum and space forms. It calls nothing.
 */

/** The icon a forum or space shows until somebody picks another. */
export const defaultForumIcon = 'chats-circle';

/** The groups in the order the choice shows them. The names are in the forumIcons locale files. */
export const forumIconGroups = [
  {
    key: 'writing',
    icons: [
      'pen-nib',
      'book-open',
      'notebook',
      'feather',
      'mask-happy',
      'quotes',
      'arrows-left-right',
      'translate',
      'envelope-open',
      'text-aa',
      'scissors',
      'target',
    ],
  },
  {
    key: 'stories',
    icons: [
      'sword',
      'rocket-launch',
      'heart',
      'detective',
      'ghost',
      'hourglass',
      'mountains',
      'map-trifold',
      'castle-turret',
      'scroll',
      'fingerprint',
      'smiley',
    ],
  },
  {
    key: 'people',
    icons: [
      'books',
      'chats-circle',
      'graduation-cap',
      'hand-waving',
      'users-three',
      'lightbulb',
      'trophy',
      'microphone-stage',
      'calendar-blank',
      'coffee',
      'megaphone',
      'lifebuoy',
    ],
  },
  {
    key: 'hobbies',
    icons: [
      'music-notes',
      'film-slate',
      'game-controller',
      'palette',
      'camera',
      'cooking-pot',
      'soccer-ball',
      'globe-hemisphere-west',
      'desktop',
      'flask',
      't-shirt',
      'puzzle-piece',
    ],
  },
  {
    key: 'nature',
    icons: [
      'paw-print',
      'cat',
      'bird',
      'tree',
      'flower',
      'waves',
      'moon',
      'plant',
      'sun',
      'leaf',
      'snowflake',
      'fire',
      'buildings',
      'house-line',
    ],
  },
] as const;

/** Every name, in the order of the groups. */
export const forumIconNames: readonly string[] = forumIconGroups.flatMap((group) => group.icons);
