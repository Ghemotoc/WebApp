/**
 * Adds the sign-up and log-in texts (the "auth" namespace) to the translations when an auth
 * component first renders (stories S1-E2-01 and S1-E2-05; moved out of the first download in
 * NEWLOOK-5b).
 *
 * Why not with the rest: only someone signing up, logging in, resetting a password or changing
 * a country reads these texts, but they used to travel with every first page, the chapter reader
 * included, which took the reader's cold download over its budget (scripts/check-bundle-size.ts).
 * The auth pages load in their own files, so their texts now travel with them, both languages
 * together. Same pattern as the editor's texts (src/features/writing/registerEditorTranslations.ts).
 * Who calls it: every component that shows auth text, through useAuthTranslation(): the pages in
 * src/features/auth/components and the parts other screens borrow (CountryFields in Settings,
 * SocialButtons and PasswordInput on the staff sign-in and the account deletion check).
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishAuth from '@/locales/en/auth.json';
import romanianAuth from '@/locales/ro/auth.json';

const authTranslations = createNamespaceTranslations('auth', romanianAuth, englishAuth);

/**
 * Registers the auth texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerAuthTranslations = authTranslations.register;

/**
 * useTranslation('auth'), after making sure the auth texts are registered.
 *
 * @returns what useTranslation('auth') returns: t and the i18n instance
 */
export const useAuthTranslation = authTranslations.useNamespaceTranslation;
