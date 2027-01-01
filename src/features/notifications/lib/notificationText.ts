/**
 * What one notification says and where it leads (story S1-E7-01; board 6.2).
 *
 * Who calls it: NotificationRow. It takes the translation function, so the words live in the
 * locale files (CLAUDE.md rule 4) and this file only picks which line fits.
 * Each row has: who did it ("inkwolf", "ilinca.r, corbu and 10 others", "Moderation team:"),
 * what happened, a quote when there is one, the one action and its address.
 */
import type { TFunction } from 'i18next';

import { commentHash } from '@/lib/comment-link';
import { paragraphHash } from '@/lib/paragraph-link';
import { chapterPhrase } from '@/lib/chapter-kinds';

import type { AppNotification } from '../api/notifications';

import { commentsResumedText } from './commentsResumedText';
import { dataRequestNoticeText } from './dataRequestNoticeText';
import { landingEntriesOpenText } from './landingEntriesOpenText';
import { assignmentDueText } from './assignmentDueText';
import { firstReaderAnsweredText, firstReaderInvitedText } from './firstReaderText';
import { forumReplyText } from './forumReplyText';
import { homeCommentInvitedText } from './homeCommentInvitedText';
import { liveSessionSoonText } from './liveSessionSoonText';
import { rankReachedText } from './rankReachedText';
import { pictureOpenedText } from './pictureOpenedText';
import { profileChangeText } from './profileChangeText';
import { staffChangeText } from './staffChangeText';

/** A row's words and link. */
export interface NotificationText {
  who: string;
  what: string;
  quote: string | null;
  /** The pill under a grouped row, such as "12 reactions". */
  grouped: string | null;
  actionLabel: string | null;
  href: string | null;
}

/**
 * The people part: one name, two names, or two names and how many others.
 *
 * @param t - the notifications translation function
 * @param notification - the row
 * @returns for example "corbu", "corbu and ilinca.r", "corbu, ilinca.r and 10 others"
 */
export function whoDidIt(t: TFunction, notification: AppNotification): string {
  const [first, second] = notification.actors.map((actor) => actor.displayName);
  if (first === undefined) return t('who.someone');
  if (second === undefined) return first;
  const others = notification.actorCount - 2;
  if (others <= 0) return t('who.two', { first, second });
  return t('who.many', { first, second, count: others });
}

/**
 * How many people the sentence names, so its verb agrees with them (S1-E18-20): "inkwolf a publicat",
 * "inkwolf și corbu au publicat". It follows the names whoDidIt() writes, so a row with one name left
 * keeps the singular even when more people were counted.
 *
 * @param notification - the row
 * @returns the count for the text's plural form, at least 1
 */
export function peopleNamed(notification: AppNotification): number {
  if (notification.actors.length < 2) return 1;
  return Math.max(2, notification.actorCount);
}

/**
 * Where the chapter lives, for a link.
 *
 * @param notification - the row
 * @returns "/s/<story>/<chapter>", or null when the row has no chapter
 */
function chapterAddress(notification: AppNotification): string | null {
  if (notification.story === null || notification.chapter === null) return null;
  return `/s/${notification.story.slug}/${notification.chapter.code}`;
}

/**
 * Where a row about a comment goes: the chapter, opened at the comment's paragraph thread when
 * it was left on a paragraph (IDEAS-1e; idea IDEA-20261031-2), or at "on an earlier version"
 * when the writer has since changed that paragraph; a comment on the whole chapter opens at the
 * comment itself (E11). A comment that is gone opens the chapter.
 *
 * @param notification - the row
 * @returns the address, or null when the row names no chapter
 */
function commentAddress(notification: AppNotification): string | null {
  const address = chapterAddress(notification);
  if (address === null) return null;
  if (notification.commentPlace !== null) {
    return `${address}${paragraphHash(notification.commentPlace)}`;
  }
  if (notification.commentId === null) return address;
  return `${address}${commentHash(notification.commentId)}`;
}

/**
 * "Chapter 15 of The Salt Mine Choir", the phrase most rows share.
 *
 * @param t - the notifications translation function
 * @param notification - the row
 * @returns the phrase, or the story's title alone when there is no chapter
 */
function chapterOfStory(t: TFunction, notification: AppNotification): string {
  const storyTitle = notification.story?.title ?? '';
  if (notification.chapter === null) return storyTitle;
  // CHAPTER-KINDS: "Chapter 3 of …" by number among chapters, or "the prologue of …".
  const place = notification.chapter.kindPlace ?? {
    kind: 'chapter' as const,
    kindNumber: notification.chapter.position,
  };
  return chapterPhrase(
    t,
    place,
    { numbered: 'chapterOfStory', named: 'chapterOfStoryNamed' },
    { story: storyTitle },
  );
}

/**
 * What was decided, in words: the statement's action for a decision outside a case, otherwise the
 * case's decision about its kind of item.
 *
 * @param t - the notifications translation function
 * @param notification - a moderation_decision row
 * @returns the sentence
 */
function decisionWhat(t: TFunction, notification: AppNotification): string {
  // ADULT-18b: the site closed 18+ work of a writer under 18 by itself, so no moderator is named.
  if (notification.statement?.isAutomatic === true) return t('automaticDecisions.hide');
  if (notification.decision === null && notification.statement !== null) {
    return t(`statementDecisions.${notification.statement.action}`);
  }
  const itemName = t(`items.${notification.item?.itemType ?? 'other'}`);
  return t(`decisions.${notification.decision ?? 'no_action'}`, { item: itemName });
}

/**
 * A moderation decision's words: what was decided about which kind of item (DSA art. 17: the
 * person hears about every decision), and "Read the reasons", which opens the statement of reasons on My
 * reports and decisions (S1-E10-04). A decision outside a case (a sanction from the account page,
 * a raised rating) has no item, so its words come from the statement's action.
 *
 * @param t - the notifications translation function
 * @param notification - a moderation_decision row
 * @returns the row's words
 */
function decisionText(t: TFunction, notification: AppNotification): NotificationText {
  const what = decisionWhat(t, notification);
  if (notification.statement !== null) {
    return {
      who: t(notification.statement.isAutomatic ? 'who.yourAccount' : 'who.moderationTeam'),
      what,
      quote: null,
      grouped: null,
      actionLabel: t('actions.readWhy'),
      href: `/my-reports#${notification.statement.reference}`,
    };
  }
  return {
    who: t('who.moderationTeam'),
    what,
    quote: null,
    grouped: null,
    actionLabel: notification.item?.address ? t('actions.seeIt') : null,
    href: notification.item?.address ?? null,
  };
}

/**
 * A message from the team on a safeguarding case (S1-E10-41). The row says only that there is one: its
 * words show after opening it in the Inbox, never in a list (PRIVACY, 1 January 2027).
 *
 * @param t - the notifications translation function
 * @param notification - a team_message row
 * @returns the row's words
 */
function teamMessageText(t: TFunction, notification: AppNotification): NotificationText {
  return {
    who: t('who.ourTeam'),
    what: t('what.teamMessage'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.openMessage'),
    href: `/inbox?note=${notification.id}`,
  };
}

/**
 * A report's outcome, for the person who sent it (S1-E10-04 criterion 2; DSA art. 16(5)): what
 * came of it in plain words, never which sanction someone else got.
 *
 * @param t - the notifications translation function
 * @param notification - a report_outcome row
 * @returns the row's words
 */
function reportOutcomeText(t: TFunction, notification: AppNotification): NotificationText {
  return {
    who: t('who.moderationTeam'),
    what: t(`reportOutcomes.${notification.outcome ?? 'acted'}`, {
      reference: notification.reportReference ?? '',
    }),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seeMyReports'),
    href: '/my-reports',
  };
}

/**
 * An appeal's outcome (S1-E10-07; DSA art. 20(5)): whether the decision stands or was changed,
 * with "Read the reasons", which opens the statement on My reports and decisions.
 *
 * @param t - the notifications translation function
 * @param notification - an appeal_decided row
 * @returns the row's words
 */
function appealText(t: TFunction, notification: AppNotification): NotificationText {
  const appeal = notification.appeal;
  return {
    who: t('who.moderationTeam'),
    what: t(`appealOutcomes.${appeal?.outcome ?? 'upheld'}`, {
      reference: appeal?.reference ?? '',
    }),
    quote: null,
    grouped: null,
    actionLabel: t('actions.readWhy'),
    href: appeal === null ? '/my-reports' : `/my-reports#${appeal.statementReference}`,
  };
}

/**
 * The moderation team answered the person's message (S1-E10-11): the subject as the quote and a
 * link to the thread. It never says who on the team wrote.
 *
 * @param t - the notifications translation function
 * @param notification - a moderator_mail_reply row
 * @returns the row's words
 */
function mailReplyText(t: TFunction, notification: AppNotification): NotificationText {
  const mail = notification.mail;
  return {
    who: t('who.moderationTeam'),
    what: t('what.mailReply'),
    quote: mail?.subject ?? null,
    grouped: null,
    actionLabel: t('actions.readReply'),
    href: mail === null ? '/moderator-mail' : `/moderator-mail/${mail.reference}`,
  };
}

/**
 * Staff took a new tag off the writer's story because they didn't approve it (CMS-1e; Robert,
 * 30 Oct 2026: "the writer is told"). It names the story, never the member of staff, and links to
 * the story's settings so the writer can pick another tag.
 *
 * @param t - the notifications translation function
 * @param notification - a tag_rejected row
 * @returns the row's words
 */
function tagRejectedText(t: TFunction, notification: AppNotification): NotificationText {
  const story = notification.story;
  return {
    who: t('who.moderationTeam'),
    what: t('what.tagRejected', { title: story?.title ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: t('actions.editTags'),
    href: story === null ? '/write' : `/write/s/${story.slug}/settings`,
  };
}

/**
 * Staff decided the person's manual age check (S1-E2-08b). It never says who decided; the result
 * and the reason are on the age check page.
 *
 * @param t - the notifications translation function
 * @returns the row's words
 */
function ageCheckDecidedText(t: TFunction): NotificationText {
  return {
    who: t('who.moderationTeam'),
    what: t('what.ageCheckDecided'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seeResult'),
    href: '/age-check',
  };
}

/**
 * The person's date of birth now says 18 or over while they hold only "13 or over" (S1-E2-08b,
 * criterion 10): an invitation to take an "18 or over" check.
 *
 * @param t - the notifications translation function
 * @returns the row's words
 */
function adultInviteText(t: TFunction): NotificationText {
  return {
    who: t('who.moderationTeam'),
    what: t('what.ageCheck18Invite'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.checkMyAge'),
    href: '/age-check',
  };
}

/**
 * The parent's separate yes to suggestions was given or withdrawn (S1-E2-03b, LOOK-4c). Staff can
 * also withdraw it, so the row says what changed, not who did it. Both lead to Settings › Privacy,
 * where the Suggest me switch shows where it stands.
 *
 * @param t - the notifications translation function
 * @param notification - the row; its kind says which
 * @returns the row's words
 */
function spotlightConsentText(t: TFunction, notification: AppNotification): NotificationText {
  const isAgreed = notification.kind === 'spotlight_consent_agreed';
  return {
    who: t('who.yourAccount'),
    what: isAgreed ? t('what.spotlightAgreed') : t('what.spotlightWithdrawn'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seePrivacy'),
    href: '/settings#privacy',
  };
}

/**
 * A parent or guardian agreed or withdrew their consent (S1-E2-03, criteria 2 and 5). Both lead
 * to the writer's consent page, which says what the account can do now.
 *
 * @param t - the notifications translation function
 * @param notification - the row; its kind says which
 * @returns the row's words
 */
function parentConsentText(t: TFunction, notification: AppNotification): NotificationText {
  const isAgreed = notification.kind === 'parental_consent_agreed';
  return {
    who: t('who.parentOrGuardian'),
    what: isAgreed ? t('what.parentConsentAgreed') : t('what.parentConsentWithdrawn'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seeMyAccount'),
    href: '/parent-consent',
  };
}

/**
 * A way to log in was connected or disconnected (S1-E2-09, criterion 4). The row never says which
 * one, so it reads the same whoever looks at the screen; Settings › Ways to log in lists them.
 *
 * @param t - the notifications translation function
 * @param notification - the row; its kind says which
 * @returns the row's words
 */
function loginMethodText(t: TFunction, notification: AppNotification): NotificationText {
  const isAdded = notification.kind === 'login_method_added';
  return {
    who: t('who.yourAccount'),
    what: isAdded ? t('what.loginMethodAdded') : t('what.loginMethodRemoved'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seeWaysToLogIn'),
    href: '/settings#ways-to-log-in',
  };
}

/**
 * Staff let the person in from the waiting list (WAITLIST-1): the account is open. The row leads
 * to Discover, the first place to start reading or writing.
 *
 * @param t - the notifications translation function
 * @returns the row's words and link
 */
function waitlistAdmittedText(t: TFunction): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: t('what.waitlistAdmitted'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.startExploring'),
    href: '/discover',
  };
}

/**
 * An email to an account nobody had used for a long time: a yearly or quarterly nudge, or the
 * notice 30 days before closing (INACTIVE-1, INACTIVE-2). It reaches the person by email; anyone
 * reading it here has logged in, which already keeps the account, so the row only says so. The
 * nudges and the notices read the same.
 *
 * @param t - the notifications translation function
 * @returns the row's words and link
 */
function accountUnusedText(t: TFunction): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: t('what.accountUnused'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.startExploring'),
    href: '/discover',
  };
}

/**
 * The email that told an unused account it had closed (INACTIVE-2). Anyone reading it here came
 * back and kept the account, so the row says it is open again.
 *
 * @param t - the notifications translation function
 * @returns the row's words and link
 */
function accountUnusedClosedText(t: TFunction): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: t('what.accountUnusedClosed'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.startExploring'),
    href: '/discover',
  };
}

/**
 * The Teacher badge request was decided (approved or turned down), or staff removed the badge
 * (S1-E2-11, criteria 6 and 8). The row leads to Settings › Teacher badge, which shows the
 * outcome, the team's reason and how to try again.
 *
 * @param t - the notifications translation function
 * @param notification - the row; its kind says which
 * @returns the row's words
 */
function teacherBadgeText(t: TFunction, notification: AppNotification): NotificationText {
  // A .edu.ro address is approved without anyone on the team, so a decision comes from "Your
  // account"; only a removal is always the team's.
  const isDecided = notification.kind === 'teacher_check_decided';
  return {
    who: isDecided ? t('who.yourAccount') : t('who.moderationTeam'),
    what: isDecided ? t('what.teacherCheckDecided') : t('what.teacherBadgeRemoved'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.seeTeacherBadge'),
    href: '/settings#teacher-badge',
  };
}

/**
 * The copy of the person's data is ready (S1-E13-02, criterion 3). The row leads to Settings ›
 * Download my data, where the download needs the person to be signed in.
 *
 * @param t - the notifications translation function
 * @returns the row's words
 */
function dataExportReadyText(t: TFunction): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: t('what.dataExportReady'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.downloadMyData'),
    href: '/settings#download-my-data',
  };
}

/**
 * The writer's Word files are ready (S1-E13-05, criterion 2). The row leads to Settings ›
 * Download my data › Download my stories, where the download needs the writer to be signed in.
 *
 * @param t - the notifications translation function
 * @returns the row's words
 */
function storiesExportReadyText(t: TFunction): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: t('what.storiesExportReady'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.downloadMyStories'),
    href: '/settings#download-my-stories',
  };
}

/**
 * The reader's own gentle reminder, on a day they haven't read their target yet (IDEAS-1b; idea
 * IDEA-20261031-13). The row leads to the Library, where the private streak is.
 *
 * @param t - the notifications translation function
 * @returns the row's words
 */
function readingReminderText(t: TFunction): NotificationText {
  return {
    who: t('who.yourLibrary'),
    what: t('what.readingReminder'),
    quote: null,
    grouped: null,
    actionLabel: t('actions.openLibrary'),
    href: '/library#reading-days',
  };
}

/**
 * Someone asked to join a space the reader runs (FORUMS-2c; board 5.3): "ana and 2 others asked
 * to join Fantasy writers' circle", with "See the requests", which opens the space at its list
 * of requests. Requests to one space within a day share one row.
 *
 * @param t - the notifications translation function
 * @param notification - a space_join_request row
 * @returns the row's words
 */
function spaceJoinRequestText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  return {
    who: whoDidIt(t, notification),
    // The count picks "a cerut" or "au cerut" in Romanian.
    what: t('what.spaceJoinRequest', {
      space: space?.name ?? '',
      count: peopleNamed(notification),
    }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.seeRequests'),
    href: space === null ? null : `/spaces/${space.slug}#join-requests`,
  };
}

/**
 * The reader was let into a space they asked to join (FORUMS-2c; board 5.3: "You'll get a
 * notification when you're in"). It never says who let them in, so a moderator's or a member of
 * staff's name is never shown.
 *
 * @param t - the notifications translation function
 * @param notification - a space_join_approved row
 * @returns the row's words
 */
function spaceJoinApprovedText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  return {
    who: t('who.yourAccount'),
    what: t('what.spaceJoinApproved', { space: space?.name ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.openSpace'),
    href: space === null ? null : `/spaces/${space.slug}`,
  };
}

/**
 * The owner of a space the reader belongs to asked them to help run it (BOOKS-7, user stories 7.7
 * and 7.10): "ana asked you to moderate Fantasy writers' circle", with "Open the space", where the
 * reader accepts or declines; the powers start only once they accept.
 *
 * @param t - the notifications translation function
 * @param notification - a space_moderator_invited row
 * @returns the row's words
 */
function spaceModeratorInvitedText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  return {
    who: whoDidIt(t, notification),
    what: t('what.spaceModeratorInvited', { space: space?.name ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.openSpace'),
    href: space === null ? null : `/spaces/${space.slug}`,
  };
}

/**
 * The owner of a space the reader moderates offered them the space (IDEAS-3e; idea
 * IDEA-20261102-7): "ana offered you Fantasy writers' circle", with "Open the space", where the
 * reader accepts or declines.
 *
 * @param t - the notifications translation function
 * @param notification - a space_handover_offered row
 * @returns the row's words
 */
function spaceHandoverOfferedText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  return {
    who: whoDidIt(t, notification),
    what: t('what.spaceHandoverOffered', { space: space?.name ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.openSpace'),
    href: space === null ? null : `/spaces/${space.slug}`,
  };
}

/**
 * Staff put the reader's story in Featured this week on Discover (S1-E5-10; Robert, 6 Nov 2026):
 * "Our team: your story “The Salt Mine Choir” is in Featured this week", with "Open the story".
 * It never names the staff member who picked it.
 *
 * @param t - the notifications translation function
 * @param notification - a story_featured row
 * @returns the row's words
 */
function storyFeaturedText(t: TFunction, notification: AppNotification): NotificationText {
  const story = notification.story;
  return {
    who: t('who.ourTeam'),
    what: t('what.storyFeatured', { story: story?.title ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: story === null ? null : t('actions.openStory'),
    href: story === null ? null : `/s/${story.slug}`,
  };
}

/**
 * A moderator asked the reader to change their forum signature or a space's banner picture within
 * 24 hours (S1-E8-08 criterion 3; Q29). The row quotes the reason and leads to the place to change
 * it: Settings › Forum signature, or the space's settings. It never names the moderator.
 *
 * @param t - the notifications translation function
 * @param notification - a customisation_change_requested row
 * @returns the row's words
 */
function changeRequestText(t: TFunction, notification: AppNotification): NotificationText {
  const request = notification.changeRequest;
  const signatureRow: NotificationText = {
    who: t('who.moderationTeam'),
    what: t('what.signatureChangeRequested'),
    quote: request?.reason ?? null,
    grouped: null,
    actionLabel: t('actions.changeIt'),
    href: '/settings#forum-signature',
  };
  // A banner picture is changed on its space's settings page.
  const space = request?.space ?? null;
  if (request?.item !== 'space_banner' || space === null) return signatureRow;
  return {
    ...signatureRow,
    what: t('what.bannerChangeRequested', { space: space.name }),
    href: `/spaces/${space.slug}/settings`,
  };
}

/**
 * A teacher signed a certificate for the reader in their class (CLASSES-e; S1-E8-12 criterion 1),
 * or staff issued one for a contest the reader entered (CONTESTS-13b2c; S1-E11-15 criterion 9),
 * named by its landing page's title. It leads to My certificates.
 *
 * @param t - the notifications translation function
 * @param notification - a certificate_issued row
 * @returns the sentence saying where the certificate came from
 */
function certificateIssuedWhat(t: TFunction, notification: AppNotification): string {
  // A class certificate names the class; a contest names its page; otherwise a plain sentence.
  if (notification.space !== null) {
    return t('what.certificateIssued', { space: notification.space.name });
  }
  const page = notification.landingPage;
  if (page === null) return t('what.certificateIssuedPlain');
  const title = t('pageLanguage') === 'ro' ? page.titles.ro : page.titles.en;
  return t('what.contestCertificateIssued', { title });
}

/**
 * The certificate_issued row: its words and the link to My certificates.
 *
 * @param t - the notifications translation function
 * @param notification - a certificate_issued row
 * @returns the row's words
 */
function certificateIssuedText(t: TFunction, notification: AppNotification): NotificationText {
  return {
    who: t('who.yourAccount'),
    what: certificateIssuedWhat(t, notification),
    quote: null,
    grouped: null,
    actionLabel: t('actions.openCertificates'),
    href: '/certificates',
  };
}

/**
 * The teacher's class was archived: its certificates stay, and the teacher can still export them
 * with real names for printing (CLASSES-e; CERT-1, board E04 V55, Robert 11 Dec 2026).
 *
 * @param t - the notifications translation function
 * @param notification - a class_archived row
 * @returns the row's words
 */
function classArchivedText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  return {
    who: t('who.yourAccount'),
    what: t('what.classArchived', { space: space?.name ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.openClassCertificates'),
    href: space === null ? null : `/spaces/${space.slug}/certificates`,
  };
}

/** The words for each class competition notice (bundle CLASS-POINTS, part 2; S1-E8-15). */
const classCompetitionWhat = {
  class_competition_won: 'what.classCompetitionWon',
  class_readers_choice: 'what.classReadersChoice',
  class_competition_results: 'what.classCompetitionResults',
} as const;

/**
 * A class competition's results are out: the Winner is told they won, a Readers' choice pupil
 * that classmates gave their chapters the most points, and everyone else in the class that the
 * results are out (S1-E8-15 criterion 10: the Winner is told first, then the class). The row
 * names the class only, never a score, and links to the class page, where the Winner card is.
 *
 * @param t - the notifications translation function
 * @param notification - a class_competition_won, class_readers_choice or
 *   class_competition_results row
 * @returns the row's words
 */
function classCompetitionText(t: TFunction, notification: AppNotification): NotificationText {
  const space = notification.space;
  const kind = notification.kind as keyof typeof classCompetitionWhat;
  return {
    who: t('who.yourAccount'),
    what: t(classCompetitionWhat[kind], { space: space?.name ?? '' }),
    quote: null,
    grouped: null,
    actionLabel: space === null ? null : t('actions.openSpace'),
    href: space === null ? null : `/spaces/${space.slug}`,
  };
}

/** The kinds with words of their own (the team's, the account's and the spaces') and the function for each. */
const teamTextFor: Partial<
  Record<AppNotification['kind'], (t: TFunction, notification: AppNotification) => NotificationText>
> = {
  moderation_decision: decisionText,
  team_message: teamMessageText,
  report_outcome: reportOutcomeText,
  appeal_decided: appealText,
  moderator_mail_reply: mailReplyText,
  tag_rejected: tagRejectedText,
  age_check_decided: ageCheckDecidedText,
  age_check_18_invite: adultInviteText,
  parental_consent_agreed: parentConsentText,
  parental_consent_withdrawn: parentConsentText,
  login_method_added: loginMethodText,
  login_method_removed: loginMethodText,
  teacher_check_decided: teacherBadgeText,
  teacher_badge_removed: teacherBadgeText,
  data_export_ready: dataExportReadyText,
  stories_export_ready: storiesExportReadyText,
  reading_reminder: readingReminderText,
  space_join_request: spaceJoinRequestText,
  space_join_approved: spaceJoinApprovedText,
  customisation_change_requested: changeRequestText,
  certificate_issued: certificateIssuedText,
  class_archived: classArchivedText,
  class_competition_won: classCompetitionText,
  class_readers_choice: classCompetitionText,
  class_competition_results: classCompetitionText,
  story_changed_by_staff: staffChangeText,
  profile_changed_by_staff: profileChangeText,
  data_request_confirm: dataRequestNoticeText,
  data_request_extended: dataRequestNoticeText,
  data_request_copy_ready: dataRequestNoticeText,
  picture_opened_by_staff: pictureOpenedText,
  landing_entries_open: landingEntriesOpenText,
  live_session_soon: liveSessionSoonText,
  home_comment_invited: homeCommentInvitedText,
  forum_reply: forumReplyText,
  assignment_due: assignmentDueText,
  rank_reached: rankReachedText,
  space_handover_offered: spaceHandoverOfferedText,
  space_moderator_invited: spaceModeratorInvitedText,
  story_featured: storyFeaturedText,
  spotlight_consent_agreed: spotlightConsentText,
  spotlight_consent_withdrawn: spotlightConsentText,
  waitlist_admitted: waitlistAdmittedText,
  account_unused_month: accountUnusedText,
  account_unused_week: accountUnusedText,
  account_unused_nudge: accountUnusedText,
  account_unused_closed: accountUnusedClosedText,
  comments_resumed: commentsResumedText,
  first_reader_invited: firstReaderInvitedText,
  first_reader_answered: firstReaderAnsweredText,
};

/**
 * The row's words and link, by kind.
 *
 * @param t - the notifications translation function
 * @param notification - the row
 * @param ownHandle - the reader's own username, for "See who" on new followers (null if unknown)
 * @returns what the row says and where its action goes
 */
export function notificationText(
  t: TFunction,
  notification: AppNotification,
  ownHandle: string | null,
): NotificationText {
  // Step 1: the moderation team's rows (decisions, report outcomes, appeals and mail replies) have
  // their own words and no people.
  const teamText = teamTextFor[notification.kind];
  if (teamText !== undefined) return teamText(t, notification);
  // Step 2: every other kind starts with who did it.
  const base = {
    who: whoDidIt(t, notification),
    quote: notification.commentExcerpt,
    grouped: null,
  };
  // The place, and how many people did it, which picks the verb's form.
  const where = { where: chapterOfStory(t, notification), count: peopleNamed(notification) };
  // Step 3: the kind decides the words and the one action.
  switch (notification.kind) {
    case 'new_chapter':
      return {
        ...base,
        what: t('what.newChapter', where),
        actionLabel: t('actions.readNow'),
        href: chapterAddress(notification),
      };
    case 'comment_on_chapter':
      return {
        ...base,
        what: t('what.commentOnChapter', where),
        actionLabel: t('actions.openChapter'),
        href: commentAddress(notification),
      };
    case 'comment_reply':
      return {
        ...base,
        what: t('what.commentReply', where),
        actionLabel: t('actions.reply'),
        href: commentAddress(notification),
      };
    case 'comment_reactions':
      return {
        ...base,
        what: t('what.commentReactions', where),
        grouped:
          notification.actorCount > 1
            ? t('grouped.reactions', { count: notification.actorCount })
            : null,
        actionLabel: t('actions.openChapter'),
        href: commentAddress(notification),
      };
    case 'story_finished':
    case 'story_completed':
      return finishedText(t, notification, base);
    case 'series_new_book':
      return seriesBookText(t, notification, base);
  }
  // Step 4: what is left is a new follower (the team's kinds were answered in step 1).
  return followerText(t, notification, ownHandle, base);
}

/**
 * A story finished, either way round: a reader finished the writer's story and says thanks
 * (story_finished; IDEAS-1c, idea IDEA-20261031-3), or a followed writer finished their story
 * ("inkwolf finished The Salt Mine Choir.", story_completed; BOOKS B06, user story 2.6). Fixed
 * words with the person's name, never any text of theirs; the action opens the story.
 *
 * @returns the row's words
 */
function finishedText(
  t: TFunction,
  notification: AppNotification,
  base: Pick<NotificationText, 'who' | 'quote' | 'grouped'>,
): NotificationText {
  const story = notification.story;
  return {
    ...base,
    // The writer's own "finished" names only the story; a reader's thanks says thank you too.
    what: t(
      notification.kind === 'story_completed' ? 'what.storyCompleted' : 'what.storyFinished',
      { story: story?.title ?? '', count: peopleNamed(notification) },
    ),
    actionLabel: story === null ? null : t('actions.openStory'),
    href: story === null ? null : `/s/${story.slug}`,
  };
}

/**
 * A book joined a series the reader follows ("inkwolf added Lacul de sub Turda to a series
 * you follow.", series_new_book; PREMIUM-2d). Fixed words with the book's title; the action
 * opens the book.
 *
 * @returns the row's words
 */
function seriesBookText(
  t: TFunction,
  notification: AppNotification,
  base: Pick<NotificationText, 'who' | 'quote' | 'grouped'>,
): NotificationText {
  const story = notification.story;
  return {
    ...base,
    what: t('what.seriesNewBook', { story: story?.title ?? '', count: peopleNamed(notification) }),
    actionLabel: story === null ? null : t('actions.openStory'),
    href: story === null ? null : `/s/${story.slug}`,
  };
}

/**
 * A new follower, or several: "See who" opens the reader's own profile, where their followers
 * are listed; a single follower's row opens that person's profile.
 *
 * @returns the row's words
 */
function followerText(
  t: TFunction,
  notification: AppNotification,
  ownHandle: string | null,
  base: Pick<NotificationText, 'who' | 'quote' | 'grouped'>,
): NotificationText {
  const firstHandle = notification.actors[0]?.handle ?? null;
  if (notification.actorCount > 1 && ownHandle !== null) {
    return {
      ...base,
      what: t('what.newFollower', { count: peopleNamed(notification) }),
      actionLabel: t('actions.seeWho'),
      href: `/u/${ownHandle}`,
    };
  }
  return {
    ...base,
    what: t('what.newFollower', { count: peopleNamed(notification) }),
    actionLabel: firstHandle === null ? null : t('actions.seeProfile'),
    href: firstHandle === null ? null : `/u/${firstHandle}`,
  };
}
