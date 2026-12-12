/**
 * JoinPromptSocialLinks: "or join with" and the Google, Apple and Microsoft tiles at the end of
 * the join prompt (board A19, kit `.hjor` and `.hjsoc`), only for the providers switched on
 * (social_login and each provider's own switch, SOCIAL-1).
 *
 * Each tile is a link to the Join page, not a sign-in of its own: joining with Google still asks
 * for the date of birth and the Terms first (DOB-1b, useSignUpForm.continueWith), which only the
 * Join page has (board-fixes row A19). The logos are the providers' own, unchanged (DoD design
 * rules), on the same white 56 x 48 tiles as the Join page.
 * Who shows it: JoinPromptDialog. What it calls: OrDivider, the logos and the flag.
 */
import { Link } from 'react-router';

import appleLogo from '@/assets/brands/apple.svg';
import googleLogo from '@/assets/brands/google.svg';
import microsoftLogo from '@/assets/brands/microsoft.svg';
import discordLogo from '@/assets/brands/discord.svg';
import { OrDivider } from '@/features/auth/components/OrDivider';
import { useSocialProviders } from '@/features/auth/hooks/useSocialProviders';
import type { SocialProvider } from '@/features/auth/api/socialSignIn';

import { useJoinPromptTranslation } from '../registerJoinPromptTranslations';

/** The tiles, in board order (A19; Discord since SOCIAL-2): logo and accessible name. */
const tiles: { key: SocialProvider; logo: string; labelKey: string }[] = [
  { key: 'google', logo: googleLogo, labelKey: 'dialog.joinWithGoogle' },
  { key: 'apple', logo: appleLogo, labelKey: 'dialog.joinWithApple' },
  { key: 'azure', logo: microsoftLogo, labelKey: 'dialog.joinWithMicrosoft' },
  { key: 'discord', logo: discordLogo, labelKey: 'dialog.joinWithDiscord' },
];

/** What the tiles need. */
interface JoinPromptSocialLinksProps {
  /** The Join page's address, with the page to come back to. */
  joinPath: string;
  /** Called when a tile is followed, so the dialog closes. */
  onFollow: () => void;
}

/**
 * Renders the divider and the tiles, or nothing while social log-in is off.
 *
 * @returns the tiles, or nothing
 */
export function JoinPromptSocialLinks({ joinPath, onFollow }: JoinPromptSocialLinksProps) {
  const { t } = useJoinPromptTranslation();
  const switchedOn = useSocialProviders();
  // Only the providers set up and switched on get a tile (SOCIAL-1); none means no divider either.
  const shownTiles = tiles.filter((tile) => switchedOn.includes(tile.key));
  if (shownTiles.length === 0) return null;
  return (
    <>
      <OrDivider label={t('dialog.orJoinWith')} />
      <ul
        aria-label={t('dialog.otherWays')}
        className="m-0 flex list-none flex-wrap items-center justify-center gap-3 p-0"
      >
        {shownTiles.map((tile) => (
          <li key={tile.key}>
            <Link
              to={joinPath}
              onClick={onFollow}
              aria-label={t(tile.labelKey)}
              className="inline-flex h-12 w-14 items-center justify-center rounded-field border border-control-border bg-white"
            >
              <img src={tile.logo} alt="" width={20} height={20} />
            </Link>
          </li>
        ))}
      </ul>
    </>
  );
}
