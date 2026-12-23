/**
 * WebsiteLink: a link that keeps the reader's language (LANG-1).
 *
 * On a page at "/ro/…", a link to "/help/reporting" goes to "/ro/help/reporting" and one to
 * "/contact" to "/ro/contact" (S1-E11-86). Links to pages with one address for every language
 * (Settings, the Legal centre) and links shown at a plain address are left as written.
 * Who uses it: the help centre and help pages, the home page's bands and footer, and CmsMarkdown
 * for the links staff write in CMS text. What it calls: useWebsiteLink.
 */
import type { ComponentPropsWithoutRef } from 'react';
import { Link } from 'react-router';

import { useWebsiteLink } from '../hooks/useWebsitePlace';

/** What the link needs: the router link's own props, with a text address. */
type WebsiteLinkProps = Omit<ComponentPropsWithoutRef<typeof Link>, 'to'> & { to: string };

/**
 * Renders the link.
 *
 * @param props.to - the page's own path, such as "/help" or "/discover"
 * @returns the router link
 */
export function WebsiteLink({ to, ...rest }: WebsiteLinkProps) {
  const linkTo = useWebsiteLink();
  return <Link to={linkTo(to)} {...rest} />;
}
