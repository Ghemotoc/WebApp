/**
 * Which texts may not wait for their translation (story S1-E19-04; the rule is Laura's and Nora's,
 * 2 Jan 2027).
 *
 * The test for a new text: does it give a member a duty, a right, a warning or a choice about their
 * data? Then it goes live in every language together. Does it only explain or offer a feature? Then
 * English may go first.
 * Who calls it: checkWaitingList() in check-i18n-keys.ts. What it calls: nothing.
 * To change a list, ask the owners of the legal and safety texts first.
 */

/** Files that the server reads as they are, so a missing word would stay empty. */
const filesTheServerReads = ['email', 'statements', 'linkCards'];

/** Files whose every text goes out in every language together. */
const filesInEveryLanguage = [
  'accountCopy',
  'accountDeletion',
  'adultGate',
  'ageProof',
  'appReporting',
  'auth',
  'dataExport',
  'legal',
  'matureGate',
  'notices',
  'parentConsent',
  'privacy',
  'reporting',
  'safety',
  'teamMessage',
];

/**
 * The same for parts of files that also hold other texts. An entry covers every key that starts
 * with it, so "account:ageCheck" covers "account:ageCheck.heading".
 */
const keysInEveryLanguage = [
  // Joining, age, parents and what staff decided about an account.
  'account:ageCheck',
  'account:birthday',
  'account:finishAccountNotice',
  'account:onboarding.safety',
  'account:parentConsent',
  'account:sanction',
  'appProfile:askParent',
  'appSignIn:ageCheck',
  'appStates:ageQuestion',
  'dataRequests:parent',
  'loginMethods:ageLine',
  // The names of the ratings and content labels, and what they mean.
  'atlas:series.rating',
  'atlas:series.reader',
  'reading:storyPage.rating',
  'writing:labels',
  'writing:rating',
  // Who may write to whom, age groups and blocking.
  'appSettings:adultsOff',
  'appSettings:letAdults',
  'messages:about',
  'messages:block',
  'messages:rules',
  'messages:settings',
  'people:blockDialog',
  'people:safety',
  'spaces:form.whoHint',
  'spaces:form.whoJoins',
  'spaces:how.ages',
  // Reports, decisions and appeals, and ready messages from staff to a member.
  'mail:new',
  'moderation:decisionEmails',
  'moderation:message',
  'moderation:safeguarding',
  'notifications:appealOutcomes',
  'notifications:automaticDecisions',
  'notifications:decisions',
  'notifications:reportOutcomes',
  'notifications:statementDecisions',
  'support:new.safety',
  // Choices about emails and notifications.
  'notifications:emailSettings',
  'notifications:unsubscribe',
];

/**
 * Why a text may not wait for its translation.
 *
 * @param entry - the text as on the waiting list, "file:key"
 * @returns the reason in plain words, or undefined when English may go first
 */
export function reasonNotToWait(entry: string): string | undefined {
  const [fileName = ''] = entry.split(':');
  if (filesTheServerReads.includes(fileName)) {
    return "can't wait: the server writes it, so it needs every language";
  }
  const isInEveryLanguage =
    filesInEveryLanguage.includes(fileName) ||
    keysInEveryLanguage.some((start) => entry.startsWith(start));
  return isInEveryLanguage
    ? "can't wait: this text goes out in every language together"
    : undefined;
}
