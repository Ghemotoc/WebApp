/**
 * ActionIcon: the line icons inside messages, moderator mail and notifications (bundles G8c and
 * G8d): Block, Send, Settings, a plus for "New chat" and "Write to the moderators", an "i" for
 * notes, a tick for "Mark all as read", and the notification kinds as the board draws them (an
 * open book for stories, a speech bubble for replies, a person for follows, a shield for staff
 * and a lock for "Always on").
 *
 * Why not in NavIcon: NavIcon is in the bundle every page loads (the tab bar and top bar use it),
 * and the chapter reader has a script budget (e2e/reader-performance.spec.ts). These icons are
 * only needed on the pages that show them, so they travel with those pages instead.
 * Same drawing rules as NavIcon: a 24 px grid, a 1.8 px stroke in the current text colour, hidden
 * from screen readers because the button or link beside it carries the words.
 * Who uses it: ChatMessages, MessageComposer, the Inbox (NEWLOOK-9a), MailReplyForm,
 * MyMailPage, NewMailPage, and in notifications NotificationIcon; the class and teacher check
 * pages (G8e); and, since NO-DOODLES replaced the old hand-drawn icon set, every screen that used
 * it (the home page hero and safety lines, sign-up, log-in ways, story stats, the writer
 * dashboard, the chapter editor's insert buttons, forum locks, export status and the profile's
 * safety card); and the forum
 * reply's formatting toolbar (GAPS-16b: link, quote, list); Story Atlas's "Category colours"
 * (palette, CALM-9, board E25); and a landing page's steps (target, pen, book; CALM-9, board A10);
 * and Story Atlas's Delete on a note (bin, user stories bundle 6, board E31); and the Marketing
 * page's Download PNG and Download SVG (download, board E32); and the series label on Story Atlas
 * lists (books, PREMIUM-2b, board E42); and the missing parts of a classic (missing, boards B21
 * and B22); and the story lists' "Filter and sort" (filter, NEWLOOK-4b); and the chapter editor's
 * History and "Copy its text" (history, copy, board D20, NEWLOOK-7b); and Story Atlas's "Make a
 * series" (folder, board E20, NEWLOOK-8a; the "Free while we test" note's gift went in V87); the
 * premium note (gem, board E44, NEWLOOK-8b); and the Home box of tips for new members (openBook, comment,
 * chart, board A16); and the home page's passage buttons and Classes part (shuffle, clipboard,
 * trophy, S1-E11-85).
 */
import type { SVGProps } from 'react';

/** Each icon's drawing, in a 24 by 24 box. */
const drawings = {
  // Block: a circle with a line through it (bundle G8c).
  block: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="m5.6 5.6 12.8 12.8" />
    </>
  ),
  // Send: a paper plane (bundle G8c).
  send: (
    <>
      <path d="M22 2 11 13" />
      <path d="M22 2 15 22l-4-9-9-4z" />
    </>
  ),
  // Share: one point linked to two others (APPS-HUB-2, board B01 of the app canvas).
  share: (
    <>
      <circle cx="18" cy="5" r="2.5" />
      <circle cx="6" cy="12" r="2.5" />
      <circle cx="18" cy="19" r="2.5" />
      <path d="m8.2 10.8 7.6-4.4" />
      <path d="m8.2 13.2 7.6 4.4" />
    </>
  ),
  // Settings: a cog (bundle G8c).
  settings: (
    <>
      <circle cx="12" cy="12" r="3" />
      <path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z" />
    </>
  ),
  // Story settings: three sliders, as the new look's Chapters page draws them (board D03, NEWLOOK-7a).
  // Two scripts: "Manage languages" on Story settings (board D07, NEWLOOK-7a).
  translate: (
    <>
      <path d="M4 5h9" />
      <path d="M8.5 3v2" />
      <path d="M6 5c0 4 3 7 6 8" />
      <path d="M11 5c0 4-3 8-6 9" />
      <path d="M13 21l4-9 4 9" />
      <path d="M14.5 18h5" />
    </>
  ),
  sliders: (
    <>
      <path d="M4 6h9" />
      <path d="M17 6h3" />
      <circle cx="15" cy="6" r="2" />
      <path d="M4 12h3" />
      <path d="M11 12h9" />
      <circle cx="9" cy="12" r="2" />
      <path d="M4 18h11" />
      <path d="M19 18h1" />
      <circle cx="17" cy="18" r="2" />
    </>
  ),
  // Write to someone: a plus (bundle G8c, "New chat" and "Write to the moderators").
  plus: (
    <>
      <path d="M12 5v14" />
      <path d="M5 12h14" />
    </>
  ),
  // The menu at the left of a tablet: a page with a side part, which the button opens and closes. Only
  // the apps draw it (S1-E16-18g, board A01).
  sideMenu: (
    <>
      <path d="M4 5h16v14H4z" />
      <path d="M10 5v14" />
    </>
  ),
  // A list that stands beside the page on a tablet: its button opens and closes it. Only the apps draw
  // it (S1-E16-33, boards D01 and D05).
  sideList: (
    <>
      <path d="M4 6h16" />
      <path d="M4 12h10" />
      <path d="M4 18h10" />
      <path d="M20 9l-3 3 3 3" />
    </>
  ),
  // Fewer: a minus, beside plus on the recipe reader's servings scaler (COOK-2b, board K01).
  minus: <path d="M5 12h14" />,
  // Bug: a beetle with feelers and legs, on the quiet "Report a bug" tab (TRIAL-FEEDBACK; Robert,
  // 26 Nov 2026). Drawn after Lucide's "bug" (ISC licence).
  bug: (
    <>
      <path d="m8 2 1.9 1.9" />
      <path d="M14.1 3.9 16 2" />
      <path d="M9 7.1V6a3 3 0 1 1 6 0v1.1" />
      <path d="M12 20c-3.3 0-6-2.7-6-6v-3a4 4 0 0 1 4-4h4a4 4 0 0 1 4 4v3c0 3.3-2.7 6-6 6" />
      <path d="M12 20v-9" />
      <path d="M6.5 9C4.6 8.8 3 7.1 3 5" />
      <path d="M6 13H2" />
      <path d="M3 21c0-2.1 1.7-3.9 3.8-4" />
      <path d="M20.97 5c0 2.1-1.6 3.8-3.5 4" />
      <path d="M22 13h-4" />
      <path d="M17.2 17c2.1.1 3.8 1.9 3.8 4" />
    </>
  ),
  // Grip: six dots in two columns, the handle a card is dragged by (CALM-9, board E28).
  grip: (
    <g fill="currentColor" stroke="none">
      <circle cx="9" cy="6" r="1.3" />
      <circle cx="15" cy="6" r="1.3" />
      <circle cx="9" cy="12" r="1.3" />
      <circle cx="15" cy="12" r="1.3" />
      <circle cx="9" cy="18" r="1.3" />
      <circle cx="15" cy="18" r="1.3" />
    </g>
  ),
  // More: three dots in a row, a card's menu button (CALM-9, board E28).
  more: (
    <g fill="currentColor" stroke="none">
      <circle cx="5" cy="12" r="1.4" />
      <circle cx="12" cy="12" r="1.4" />
      <circle cx="19" cy="12" r="1.4" />
    </g>
  ),
  // Information: an "i" in a circle (bundle G8c, the linked decision on "Write to the moderators").
  info: (
    <>
      <circle cx="12" cy="12" r="10" />
      <path d="M12 16v-4" />
      <path d="M12 8h.01" />
    </>
  ),
  // Done: a tick (bundle G8d, "Mark all as read").
  check: <path d="M5 12.5l4.5 4.5L19 7" />,
  // Languages: a globe (TRANSLATE-1b, the "Read in" switch).
  globe: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M3 12h18" />
      <path d="M12 3a14 14 0 0 1 0 18a14 14 0 0 1 0-18z" />
    </>
  ),
  // Stories: an open book (bundle G8d, Notifications board).
  book: (
    <>
      <path d="M5 4h10a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3z" />
      <path d="M5 17a3 3 0 0 1 3-3h10" />
    </>
  ),
  // An open book, two pages from the spine: the story world on "What readers see" (NEWLOOK-8b,
  // board E33).
  openBook: (
    <>
      <path d="M3 5h6a3 3 0 0 1 3 3v12a2 2 0 0 0-2-2H3z" />
      <path d="M21 5h-6a3 3 0 0 0-3 3v12a2 2 0 0 1 2-2h7z" />
    </>
  ),
  // Books on a shelf, two upright and one leaning: "From the series" on Story Atlas lists
  // (PREMIUM-2b, board E42).
  books: (
    <>
      <path d="M4 4h4v16H4z" />
      <path d="M10 4h4v16h-4z" />
      <path d="m16 5.2 3.4-1 3 14.8-3.4 1z" />
    </>
  ),
  // Replies: a speech bubble (bundle G8d).
  comment: <path d="M4 5h16v11H9l-5 4z" />,
  // Bar chart: the story stats tip in the Home box of tips for new members (board A16; the genres
  // tip uses openBook and the comment tip uses comment, above).
  chart: <path d="M4 20V10M10 20V4M16 20v-7M2 20h20" />,
  // Follows: a person (bundle G8d).
  person: (
    <>
      <circle cx="12" cy="8" r="4" />
      <path d="M4 21a8 8 0 0 1 16 0" />
    </>
  ),
  // Staff and decisions: a shield (bundle G8d).
  shield: <path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z" />,
  // Always on: a padlock (bundle G8d).
  lock: (
    <>
      <rect x="5" y="11" width="14" height="9" rx="2" />
      <path d="M8 11V8a4 4 0 0 1 8 0v3" />
    </>
  ),
  // The icons below replaced the old hand-drawn icon set in bundle NO-DOODLES (Robert, 9 Nov
  // 2026: no doodles anywhere), drawn the same way as the rest.
  // Reading time and "in progress": a clock.
  clock: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M12 7v5l3 2" />
    </>
  ),
  // A document with a folded corner and two lines (board J08's status note, NEWLOOK-12b).
  document: <path d="M6 3h9l4 4v14H6zM14 3v5h5M9 13h7M9 17h5" />,
  // A recent search: a clock with an arrow turning back (board A07, NEWLOOK-4c).
  history: <path d="M3 12a9 9 0 1 0 3-6.7L3 8M3 3v5h5M12 7v5l3 2" />,
  // Copy: two squares, one over the other (History's "Copy its text", board D20, NEWLOOK-7b).
  copy: <path d="M8 8h12v12H8zM16 8V4H4v12h4" />,
  // A footnote (board D13, NEWLOOK-7b): three lines of text with a small raised mark.
  footnote: <path d="M4 7h10M4 12h16M4 17h8M18 3v5M16.5 4.5 18 3" />,
  // Likes: a heart.
  heart: <path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z" />,
  // Email: an envelope.
  mail: (
    <>
      <rect x="3" y="5" width="18" height="14" rx="2" />
      <path d="m3.5 6.5 8.5 6.5 8.5-6.5" />
    </>
  ),
  // Pictures: a framed mountain and sun.
  picture: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2" />
      <circle cx="9" cy="9.5" r="1.8" />
      <path d="m3.5 18 6-6 4 4 3-3 4 4" />
    </>
  ),
  // Certificates and "yours to keep": a rosette.
  award: (
    <>
      <circle cx="12" cy="9" r="6" />
      <path d="m8.5 14-1.5 7 5-3 5 3-1.5-7" />
    </>
  ),
  // A real person, not an algorithm: a flag.
  flag: (
    <>
      <path d="M5 21V4" />
      <path d="M5 4h11l-2 4 2 4H5" />
    </>
  ),
  // Reads: an eye.
  /** A crossed-out eye: words kept hidden (a comment marked as a spoiler, board B03). */
  eyeOff: (
    <>
      <path d="M3 3l18 18" />
      <path d="M10.6 5.1A10 10 0 0 1 12 5c6.5 0 10 7 10 7a17 17 0 0 1-3.2 4.1" />
      <path d="M6.6 6.6C3.8 8.4 2 12 2 12s3.5 7 10 7c1.7 0 3.2-.5 4.5-1.1" />
    </>
  ),
  eye: (
    <>
      <path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z" />
      <circle cx="12" cy="12" r="3" />
    </>
  ),
  // Followers: two people.
  people: (
    <>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20a6.5 6.5 0 0 1 13 0" />
      <path d="M16 4.6a3.5 3.5 0 0 1 0 6.8" />
      <path d="M18 14a6.5 6.5 0 0 1 3.5 6" />
    </>
  ),
  // Writing and drawing: a pen.
  pen: (
    <>
      <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L8 18l-4 1 1-4z" />
      <path d="m14.5 5.5 3 3" />
    </>
  ),
  // Delete: a bin (board E31's Delete on a note).
  bin: (
    <>
      <path d="M4 7h16" />
      <path d="M9 7V4h6v3" />
      <path d="m6 7 1 13h10l1-13" />
    </>
  ),
  // Download: an arrow down onto a line (board E32).
  download: (
    <>
      <path d="M12 4v11" />
      <path d="m7 10 5 5 5-5" />
      <path d="M5 20h14" />
    </>
  ),
  // Music: a note.
  music: (
    <>
      <path d="M9 18V5l11-2v13" />
      <circle cx="6.5" cy="18" r="2.5" />
      <circle cx="17.5" cy="16" r="2.5" />
    </>
  ),
  // Video: a play button in a frame.
  video: (
    <>
      <rect x="3" y="5" width="18" height="14" rx="2" />
      <path d="m10 9 5 3-5 3z" />
    </>
  ),
  // A place: a map pin ("Set in" on the new story form, CALM-9, board D02).
  pin: (
    <>
      <path d="M12 21s-7-6.2-7-11.5a7 7 0 0 1 14 0C19 14.8 12 21 12 21z" />
      <circle cx="12" cy="9.5" r="2.5" />
    </>
  ),
  // Story Atlas: a folded map (CALM-9a, board D01).
  // Fiction: an open book seen from above (board D16's Fiction card).
  fiction: (
    <>
      <path d="M12 7c-2-1.6-5-2.2-9-2v13c4-.2 7 .4 9 2 2-1.6 5-2.2 9-2V5c-4-.2-7 .4-9 2z" />
      <path d="M12 7v13" />
    </>
  ),
  // Non-fiction: a page with a folded corner and two lines (board D16).
  nonfiction: (
    <>
      <path d="M6 3h9l4 4v14H6z" />
      <path d="M14 3v5h5" />
      <path d="M9 13h7" />
      <path d="M9 17h5" />
    </>
  ),
  // Poetry: two quotation marks (board D16).
  poetry: (
    <>
      <path d="M10 7H6a2 2 0 0 0-2 2v3h6V7z" />
      <path d="M10 12c0 3-1.5 5-5 5" />
      <path d="M20 7h-4a2 2 0 0 0-2 2v3h6V7z" />
      <path d="M20 12c0 3-1.5 5-5 5" />
    </>
  ),
  // Plays: two people, a cast (board D16).
  plays: (
    <>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20c.8-3.5 3.3-5.5 6.5-5.5s5.7 2 6.5 5.5" />
      <circle cx="17" cy="9" r="2.5" />
      <path d="M17 14.5c2.4.2 4 1.8 4.5 4.5" />
    </>
  ),
  // Next: an arrow to the right (board D16's Next).
  arrowRight: (
    <>
      <path d="M5 12h14" />
      <path d="m13 6 6 6-6 6" />
    </>
  ),
  // Back: an arrow to the left (board D02's Back).
  arrowLeft: (
    <>
      <path d="M19 12H5" />
      <path d="m11 6-6 6 6 6" />
    </>
  ),
  // A class: a mortarboard (board D04's Join a class).
  school: (
    <>
      <path d="M2 9l10-5 10 5-10 5z" />
      <path d="M6 11v5c3 2 9 2 12 0v-5" />
      <path d="M22 9v6" />
    </>
  ),
  // A blank page with a pen: the first story starts with one chapter (board D04's empty box).
  write: (
    <>
      <path d="M12 20h9" />
      <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z" />
    </>
  ),
  map: (
    <>
      <path d="M9 4 3 6v14l6-2 6 2 6-2V4l-6 2z" />
      <path d="M9 4v14" />
      <path d="M15 6v14" />
    </>
  ),
  // New character: a person with a plus (CALM-9a, board E21).
  personPlus: (
    <>
      <circle cx="9" cy="8" r="3.5" />
      <path d="M2.5 20a6.5 6.5 0 0 1 13 0" />
      <path d="M19 8v6" />
      <path d="M16 11h6" />
    </>
  ),
  // A story's start page in the Atlas ("At a glance"): a house (CALM-9a).
  home: (
    <>
      <path d="M4 11 12 4l8 7" />
      <path d="M6 10v10h12V10" />
    </>
  ),
  // Ideas: a spark of eight short rays (CALM-9a).
  spark: (
    <>
      <path d="M12 3v4" />
      <path d="M12 17v4" />
      <path d="M3 12h4" />
      <path d="M17 12h4" />
      <path d="m6 6 2.5 2.5" />
      <path d="m15.5 15.5 2.5 2.5" />
      <path d="m18 6-2.5 2.5" />
      <path d="M8.5 15.5 6 18" />
    </>
  ),
  // Marketing: a star (CALM-9a).
  star: <path d="m12 3 2.8 5.8 6.2.9-4.5 4.4 1 6.3L12 17.5 6.5 20.4l1-6.3L3 9.7l6.2-.9z" />,
  // Link: two chain links (bundle GAPS-16b; board 5.2's formatting toolbar).
  link: (
    <>
      <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71" />
      <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71" />
    </>
  ),
  // Quote: two quotation marks (GAPS-16b).
  quote: (
    <>
      <path d="M3 21c3 0 7-1 7-8V5c0-1.25-.76-2-2-2H4c-1.25 0-2 .75-2 2v6c0 1.25.75 2 2 2h3c0 4-2 6-4 6" />
      <path d="M14 21c3 0 7-1 7-8V5c0-1.25-.76-2-2-2h-4c-1.25 0-2 .75-2 2v6c0 1.25.75 2 2 2h3c0 4-2 6-4 6" />
    </>
  ),
  // Target: three rings round a dot, for a goal (a landing page's first step, CALM-9, board A10).
  target: (
    <>
      <circle cx="12" cy="12" r="9" />
      <circle cx="12" cy="12" r="5" />
      <circle cx="12" cy="12" r="1" />
    </>
  ),
  // Undo: an arrow curling back to the left (the chapter editor's toolbar, board D05).
  undo: (
    <>
      <path d="M9 14 4 9l5-5" />
      <path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11" />
    </>
  ),
  // List: three dots, each with a line (GAPS-16b).
  list: (
    <>
      <path d="M8 6h13M8 12h13M8 18h13" />
      <path d="M3 6h.01M3 12h.01M3 18h.01" />
    </>
  ),
  // Table: a grid of three rows and two columns (PREMIUM-4, board D22's "Download CSV").
  table: (
    <>
      <rect x="3" y="4" width="18" height="16" rx="2" />
      <path d="M3 10h18M3 15h18M12 4v16" />
    </>
  ),
  // Palette: a painter's palette with three paint dots (CALM-9, board E25's "Category colours").
  palette: (
    <>
      <path d="M12 3a9 9 0 1 0 0 18c1.4 0 2-1 2-2 0-.6-.3-1-.6-1.4-.3-.4-.6-.8-.6-1.4 0-1.1.9-2 2-2H17a4 4 0 0 0 4-4c0-4.1-4-7.2-9-7.2z" />
      <path d="M7.5 11.5h.01M10 7.5h.01M15 7.5h.01" />
    </>
  ),
  // Missing: a dashed circle, for a part of a classic that isn't in the library (B21, B22).
  missing: <circle cx="12" cy="12" r="8" strokeDasharray="3 3" />,
  // Filter: a funnel, on "Filter and sort" of the story lists (NEWLOOK-4b, boards A05, A06, A09).
  filter: <path d="M4 5h16l-6 8v6l-4-2v-4z" />,
  // Moon and sun: the footer's Night and Day button (NEWLOOK-2; every board's footer).
  moon: <path d="M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z" />,
  sun: (
    <>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </>
  ),
  // Refresh: a circling arrow, on the Classics page's "Another passage" (NEWLOOK-4e, board A18).
  refresh: <path d="M20 11a8 8 0 1 0-2.3 5.7M20 4v7h-7" />,
  // Search: a magnifier, on the Classics page's "Search the classics" (NEWLOOK-4e, board A18).
  search: (
    <>
      <circle cx="11" cy="11" r="7" />
      <path d="m20 20-3.5-3.5" />
    </>
  ),
  // Bookmark: a ribbon, on the reader's "You stopped 93% of the way" offer (NEWLOOK-5b, board B18).
  bookmark: <path d="M6 3h12v18l-6-4-6 4z" />,
  // Folder: Story Atlas's "Make a series" (NEWLOOK-8a, board E20).
  folder: <path d="M3 6h7l2 2h9v11H3z" />,
  // Gem: the premium note, once premium closes (NEWLOOK-8b, board E44).
  gem: <path d="M6 3h12l4 6-10 12L2 9zM2 9h20M10 3 8 9l4 12 4-12-2-6" />,
  // Shuffle: two crossing arrows, on the home page's "Another passage" (S1-E11-85).
  shuffle: (
    <>
      <path d="m18 14 4 4-4 4M18 2l4 4-4 4" />
      <path d="M2 18h2a4 4 0 0 0 3.3-1.7l5.4-8.6A4 4 0 0 1 16 6h6" />
      <path d="M2 6h2a4 4 0 0 1 3.6 2.2M22 18h-6a4 4 0 0 1-3.3-1.8l-.4-.5" />
    </>
  ),
  // Tasks: a clipboard with a tick, in the home page's Classes part (S1-E11-85).
  clipboard: (
    <>
      <rect x="8" y="2" width="8" height="4" rx="1" />
      <path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2" />
      <path d="m9 14 2 2 4-4" />
    </>
  ),
  // Competitions: a cup, in the home page's Classes part (S1-E11-85).
  trophy: (
    <>
      <path d="M6 2h12v7a6 6 0 0 1-12 0zM4 22h16" />
      <path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6M18 9h1.5a2.5 2.5 0 0 0 0-5H18" />
      <path d="M10 14.7V17c0 .6-.5 1-1 1.2-1.1.5-2 2-2 3.8M14 14.7V17c0 .6.5 1 1 1.2 1.1.5 2 2 2 3.8" />
    </>
  ),
} as const;

/** The icons there are. */
export type ActionIconName = keyof typeof drawings;

/**
 * Draws one icon at the size given (default 16 px) in the current text colour.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @returns the SVG element
 */
export function ActionIcon({
  name,
  size = 16,
  ...svgProps
}: SVGProps<SVGSVGElement> & { name: ActionIconName; size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      {drawings[name]}
    </svg>
  );
}
