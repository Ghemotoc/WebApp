/**
 * Adds the Inbox text (the "inbox" namespace) to the translations when the Inbox first renders
 * (bundle NEWLOOK-9a).
 *
 * Why not with the rest: the page loads only when opened, so its text stays out of every other
 * page's first download (the same pattern as the notifications and messages texts).
 * Who calls it: every component in src/features/inbox/components, through useInboxTranslation().
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishInbox from '@/locales/en/inbox.json';
import romanianInbox from '@/locales/ro/inbox.json';

const inboxTranslations = createNamespaceTranslations('inbox', romanianInbox, englishInbox);

/**
 * Registers the Inbox texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerInboxTranslations = inboxTranslations.register;

/**
 * useTranslation('inbox'), after making sure the texts are registered.
 *
 * @returns what useTranslation('inbox') returns: t and the i18n instance
 */
export const useInboxTranslation = inboxTranslations.useNamespaceTranslation;
