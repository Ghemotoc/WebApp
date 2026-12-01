/**
 * ProfileWebsite: the person's website on their profile, "inkwolf.ro (opens in a new tab)", as
 * board C04-Profile draws it under the handle line (C04, user story 3.4).
 *
 * The link opens in a new tab with rel="nofollow ugc noopener" (CLAUDE.md rule 8: an address a
 * member typed), and its words say so for everyone, not only screen readers. The database keeps
 * only http and https addresses with a real host (set_my_headline_and_website()).
 * Who uses it: ProfileHeader. What it calls: websiteHost.
 */
import { usePeopleTranslation } from '../registerPeopleTranslations';

import { websiteHost } from '../lib/websiteHost';

/**
 * Renders the website line, or nothing when there is none.
 *
 * @param props.websiteUrl - the saved address, or null
 * @returns the line
 */
export function ProfileWebsite({ websiteUrl }: { websiteUrl: string | null }) {
  const { t } = usePeopleTranslation();
  if (websiteUrl === null) return null;
  return (
    <p className="m-0 type-body break-words">
      <a
        href={websiteUrl}
        target="_blank"
        rel="nofollow ugc noopener noreferrer"
        className="font-semibold text-link underline hover:text-link-hover"
      >
        {websiteHost(websiteUrl)}
      </a>{' '}
      <span className="type-meta text-ink-muted">{t('profile.opensInNewTab')}</span>
    </p>
  );
}
