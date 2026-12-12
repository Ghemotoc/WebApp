/**
 * SocialButtons: "Continue with Google", "Continue with Apple", "Continue with Microsoft"
 * and "Continue with Discord" (story S1-E2-09, SOCIAL-2; boards SignIn.dc.html "Log in another way" and Main.dc.html "Join with another
 * account").
 *
 * Each button carries the provider's own full-colour logo, unchanged (DoD design rules: brand
 * logos are never redrawn or recoloured). The buttons stay light in night mode too, because the
 * providers' brand guidelines ask for their logo on a light or black button, never on our colours.
 * Who shows it: SocialSignUp and OtherWaysToLogIn, only while the social_login flag is on, as one
 * centred row of logo tiles at the end of the card (look "row", boards H01 and H05, kit `.hjsoc`,
 * NEWLOOK-11), and Settings › Delete account (S1-E13-03) with only the providers the person has
 * connected, as a list of labelled buttons (look "list"). In the row each tile is named by its
 * words ("Continue with Google") for screen readers.
 * What it calls: onChoose, with the provider; the caller decides between sign-up and log-in.
 */
import type { ReactNode } from 'react';

import appleLogo from '@/assets/brands/apple.svg';
import discordLogo from '@/assets/brands/discord.svg';
import googleLogo from '@/assets/brands/google.svg';
import microsoftLogo from '@/assets/brands/microsoft.svg';

import type { SocialProvider } from '../api/socialSignIn';
import { useSocialProviders } from '../hooks/useSocialProviders';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

/** Each provider's logo file. */
const logoOf: Record<SocialProvider, string> = {
  google: googleLogo,
  apple: appleLogo,
  azure: microsoftLogo,
  discord: discordLogo,
};

/** Each provider's button text key in auth.json. */
const labelKeyOf: Record<SocialProvider, string> = {
  google: 'social.continueWithGoogle',
  apple: 'social.continueWithApple',
  azure: 'social.continueWithMicrosoft',
  discord: 'social.continueWithDiscord',
};

/** What the buttons need. */
interface SocialButtonsProps {
  /** The group's name for screen readers ("Log in another way"). */
  groupLabel: string;
  /** Called with the provider pressed. */
  onChoose: (provider: SocialProvider) => void;
  /** True while a sign-up or log-in is on its way, so a second press does nothing. */
  isBusy: boolean;
  /** Which providers to show; by default the ones switched on (useSocialProviders, SOCIAL-1). */
  providers?: SocialProvider[];
  /** "row": logo tiles in one centred row (join and log in); "list": labelled buttons. */
  look?: 'row' | 'list';
  /** More buttons at the end of the row, such as the passkey on the log-in page. */
  children?: ReactNode;
}

/** The two looks: the row's 56 x 48 tiles (kit `.hjsoc .s`) and the list's full-width buttons. */
const lookClasses = {
  row: {
    group: 'flex flex-wrap items-center justify-center gap-3',
    button:
      'inline-flex h-12 w-14 items-center justify-center rounded-field border border-control-border bg-white hover:bg-[#F4F0EC] disabled:opacity-60',
  },
  list: {
    group: 'flex flex-col gap-3',
    button:
      'inline-flex h-12 items-center justify-center gap-3 rounded-full border border-[#8E7B99] bg-white px-4 font-body type-body font-semibold text-[#1F1F1F] hover:bg-[#F4F0EC] disabled:opacity-60',
  },
};

/**
 * Renders a button for each provider shown.
 *
 * @returns a labelled group of buttons
 */
export function SocialButtons({
  groupLabel,
  onChoose,
  isBusy,
  providers,
  look = 'list',
  children,
}: SocialButtonsProps) {
  const { t } = useAuthTranslation();
  const switchedOn = useSocialProviders();
  // Settings › Delete account passes the connected providers; every other caller shows the ones
  // switched on, so Apple stays hidden until its developer account exists (SOCIAL-1).
  const shownProviders = providers ?? switchedOn;
  const classes = lookClasses[look];
  const isRow = look === 'row';
  return (
    <div role="group" aria-label={groupLabel} className={classes.group}>
      {shownProviders.map((provider) => (
        <button
          key={provider}
          type="button"
          disabled={isBusy}
          onClick={() => onChoose(provider)}
          // In the row the tile shows only the logo, so its words become its name.
          aria-label={isRow ? t(labelKeyOf[provider]) : undefined}
          className={classes.button}
        >
          <img
            src={logoOf[provider]}
            alt=""
            aria-hidden="true"
            width={isRow ? 22 : 20}
            height={isRow ? 22 : 20}
          />
          {!isRow && t(labelKeyOf[provider])}
        </button>
      ))}
      {children}
    </div>
  );
}
