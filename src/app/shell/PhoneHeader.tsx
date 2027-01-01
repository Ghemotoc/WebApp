/**
 * PhoneHeader: header B, the narrow-screen header on every page where a person browses
 * (bundle G4 SHELL; handoff "App header and tab bar": "Header B (every other screen): logo pill on
 * the left; on the right a pill with bell, chats and avatar (44px each, dot when something is
 * new)"; canvas Discover board). Since design books item 16 the dot is a small count, 1 to 9 then 9+.
 *
 * Below 1024 px AppLayout draws this instead of the website top bar (since 12 Dec 2026 the same
 * flat lilac strip, no longer floating pills), together with the floating
 * TabBar at the bottom. The logo pill is the link home ("/", since user story 1.1); the right-hand pill holds the chats
 * button and the bell (one Inbox button since NEWLOOK-9a) and the account avatar while signed in,
 * in the top bar's order, or "Log in" and "Join for free" for a
 * visitor. Each control is 44 px, the handoff's touch size (WCAG 2.5.8 asks for 24 px at least).
 * On the getting-in pages (Log in, Join, password reset and so on) it holds the logo alone: a
 * "Log in" button on the log-in page would lead nowhere (Robert, 22 Dec 2026).
 * Who uses it: AppLayout. What it calls: BrandMark, InboxHeaderLink (the chats button and the
 * bell until NEWLOOK-9a) and AccountLinks.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { brand } from '@/config/brand';
import { AccountLinks } from '@/features/auth/components/AccountLinks';
import { useSession } from '@/features/auth/hooks/useSession';
import { BrandMark } from '@/features/branding/components/BrandMark';
import { InboxHeaderLink } from '@/features/inbox/components/InboxHeaderLink';
import { useHomeAddress } from '@/features/hub/hooks/useHomeAddress';

/** What header B takes. */
interface PhoneHeaderProps {
  /** True on the getting-in pages: the logo alone, without the account tools. */
  isLogoOnly?: boolean;
}

/**
 * Renders header B.
 *
 * @returns the header with the logo pill and, unless it is logo only, the account pill
 */
export function PhoneHeader({ isLogoOnly = false }: PhoneHeaderProps) {
  const { t } = useTranslation();
  // The logo opens Home at "/": the member's Home signed in, the public home page signed out (1.1).
  const homeAddress = useHomeAddress();
  const isSignedIn = useSession().userId !== null;
  return (
    // One flat matte lilac strip across the screen, like the website top bar (site-bar): the page
    // never shows behind or between the logo and the account tools. It replaces NAV-1's floating
    // pills (10 Nov 2026), which let headings slide under them once the new look dropped the blur
    // (Robert's phone screenshot, 12 Dec 2026, 22:48 UTC).
    // The page draws under a phone's status bar (viewport-fit=cover, bundle CALM-1), so the strip
    // starts 8 px below the notch or status bar, not under it (env() is 0 where there is none).
    <header className="site-bar sticky top-0 z-30 flex items-center justify-between gap-2 border-b px-4 pt-[calc(8px+env(safe-area-inset-top))] pb-2">
      {/* The logo pill: the way home, named for screen readers as on the board. Under
          400 px it gives up its side room, so the longer Romanian "Log in" fits (S1-E11-86). Under
          360 px a member sees the cat alone, so Inbox and the account stay on one line in every
          language (S1-E4-17). */}
      <Link
        to={homeAddress}
        aria-label={t('shell.home', { productName: brand.productName })}
        className="inline-flex h-13 items-center rounded-field pr-4 pl-3 max-[400px]:px-0 font-heading type-subheading font-bold text-ink-heading no-underline"
      >
        <BrandMark hidesNameWhenNarrow={!isLogoOnly && isSignedIn} />
      </Link>
      {/* The account pill. A group with a name, so a screen reader hears what the round buttons
          are for before it reaches them. It wraps rather than pushing the page sideways when
          its contents are long (CLAUDE.md rule 21). */}
      {!isLogoOnly && (
        <div
          role="group"
          aria-label={t('shell.accountTools')}
          className="flex min-h-13 flex-wrap items-center justify-end gap-1 p-1"
        >
          {/* The Inbox, then the account, in the top bar's order (NEWLOOK-9a). */}
          <InboxHeaderLink />
          <AccountLinks />
        </div>
      )}
    </header>
  );
}
