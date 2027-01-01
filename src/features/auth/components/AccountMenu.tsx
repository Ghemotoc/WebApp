/**
 * AccountMenu: the signed-in person's button in the top bar (story S1-E2-05;
 * design/boards/Main.dc.html shows a round avatar button there).
 *
 * The panel starts with a card holding the person's avatar, name and @username, one link to their
 * own public profile (DESIGN, Robert, 26 Nov 2026), then
 * "Edit profile" (Settings › Profile), Settings, the Writers' hub (S1-E21-01), Resources (G9a) and Log out (bundle NAV-1; Robert, 6 Nov 2026,
 * 18:40 UTC: "when you press on the name, it should go to the public profile. But then, in the
 * dropdown, you also have the option to go to the settings profile"). Before a username is chosen
 * there is no public profile yet, so the name row and "Edit profile" are left out.
 *
 * How it works: a disclosure, not an ARIA menu: the button says whether the panel is open
 * (aria-expanded) and the panel holds an ordinary link and button, so Tab and Enter work as
 * everywhere else. Escape closes it and puts focus back on the button; clicking elsewhere closes
 * it too. The button is the person's own avatar: their drawn avatar, or their initials on the glass
 * bead in their colour (bundle G4 SHELL; PersonAvatar); its accessible name is "Account and
 * settings" (the simplified design, bundle CALM-2; TopBar/README.md) followed by the initials on
 * the bead ("Account and settings, AW"; WCAG 2.5.3, label in name).
 * Who shows it: AccountLinks, once someone is signed in, with the shown name and username.
 * What it calls: api/signIn.ts → signOutHere(); after logging out it goes to the home page.
 */
import { useEffect, useRef, useState, type RefObject } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { Notice } from '@/components/ui/Notice';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { initialsOf } from '@/features/people/lib/formatting';
import { getSupabaseClient } from '@/lib/supabase';

import { signOutHere } from '../api/signIn';

/** The panel's rows: links and buttons look the same. */
const rowClasses =
  'flex min-h-11 w-full items-center rounded-field px-3 text-left type-body font-semibold text-ink-heading no-underline hover:bg-tint';

/**
 * Closes the open panel on a click outside it, or on Escape (which puts focus back on the button).
 *
 * @param isOpen - whether the panel is open
 * @param close - closes it
 * @param buttonRef - the account button, to take focus back after Escape
 * @returns the ref to put on the menu's wrapper
 */
function useClosePanel(
  isOpen: boolean,
  close: () => void,
  buttonRef: RefObject<HTMLButtonElement | null>,
) {
  const wrapperRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!isOpen) return undefined;
    function handlePointerDown(event: PointerEvent) {
      if (!wrapperRef.current?.contains(event.target as Node)) close();
    }
    function handleKeyDown(event: KeyboardEvent) {
      if (event.key !== 'Escape') return;
      close();
      buttonRef.current?.focus();
    }
    document.addEventListener('pointerdown', handlePointerDown);
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('pointerdown', handlePointerDown);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [isOpen, close, buttonRef]);
  return wrapperRef;
}

/**
 * The panel's first row: a card with the person's avatar, name, @username and "View public
 * profile", the whole card one link to their public profile (/u/<username>), the page other people
 * see. It sits on the box colour with the box edge, so it reads as a card on the white menu, and
 * turns the soft-button lilac on hover (Robert, DESIGN card, 26 Nov 2026, 21:07 UTC: "Isabelline
 * card, one big link"; the look lives in the profile-card class in index.css).
 *
 * @param props.name - the shown name (pen name, or the username when there is none)
 * @param props.handle - the username, without the @
 * @param props.onOpen - closes the panel once the link is followed
 * @returns the profile card
 */
function ProfileRow({
  name,
  handle,
  onOpen,
}: {
  name: string;
  handle: string;
  onOpen: () => void;
}) {
  const { t } = useTranslation();
  return (
    <Link
      to={`/u/${encodeURIComponent(handle)}`}
      className="profile-card mb-2 flex items-center gap-3 rounded-field border p-3 text-left no-underline"
      onClick={onOpen}
    >
      {/* The card's words are its accessible name ("Ana Writer @inkwolf Public profile"): an
          aria-label that left out the name or the @username would break WCAG 2.5.3 (label in
          name), which axe checks. */}
      {/* Step 1: the same avatar as everywhere else, 44 px. */}
      <PersonAvatar name={name} handle={handle} size="card" />
      {/* Step 2: the name, the username and the words that say what the card does. */}
      <span className="flex min-w-0 flex-1 flex-col">
        <span className="truncate type-body font-semibold text-ink-heading">{name}</span>
        <span className="truncate type-meta text-ink-muted">@{handle}</span>
        <span className="type-meta font-semibold text-link underline">{t('nav.viewProfile')}</span>
      </span>
      {/* Step 3: the arrow says the card opens a page. */}
      <ChevronRightIcon className="shrink-0 text-accent" />
    </Link>
  );
}

/** What AccountMenu needs to know about the signed-in person. */
interface AccountMenuProps {
  /** The first letter of the person's name, or "?" before setup. */
  initial: string;
  /** The shown name, or null before a username is chosen. */
  name: string | null;
  /** The username without the @, or null before one is chosen. */
  handle: string | null;
}

/**
 * Logs this device out and goes home, remembering a failure so the panel can say so.
 *
 * @param onDone - closes the panel once logged out
 * @returns the log-out action and whether it failed
 */
function useLogOut(onDone: () => void) {
  const navigate = useNavigate();
  const [logOutFailed, setLogOutFailed] = useState(false);

  /** Logs this device out, then goes home. */
  async function logOut() {
    try {
      const client = await getSupabaseClient();
      if (client !== null) await signOutHere(client);
      onDone();
      void navigate('/');
    } catch {
      setLogOutFailed(true);
    }
  }

  return { logOut, logOutFailed };
}

/**
 * Renders the button and, when open, the panel.
 *
 * @param props - see AccountMenuProps
 * @returns the account menu
 */
export function AccountMenu({ initial, name, handle }: AccountMenuProps) {
  const { t } = useTranslation();
  const { t: promptLinksText } = usePromptLinksTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const wrapperRef = useClosePanel(isOpen, closePanel, buttonRef);
  const { logOut, logOutFailed } = useLogOut(closePanel);

  /** Closes the panel. */
  function closePanel() {
    setIsOpen(false);
  }

  return (
    <div ref={wrapperRef} className="relative">
      <button
        ref={buttonRef}
        type="button"
        aria-expanded={isOpen}
        aria-controls="account-menu-panel"
        aria-label={t('nav.accountWithInitials', { initials: initialsOf(name ?? initial) })}
        onClick={() => setIsOpen(!isOpen)}
        className="inline-flex size-11 items-center justify-center rounded-full"
      >
        {/* The same bead (or drawn avatar) as beside the person's name everywhere else. The
            initials on it end the button's name ("Account and settings, AW"), because WCAG
            2.5.3 (label in name) asks that text a person can see is also in what they can say
            to voice control. */}
        <PersonAvatar name={name ?? initial} handle={handle} size="large" />
      </button>
      <div
        id="account-menu-panel"
        hidden={!isOpen}
        className="absolute top-full right-0 z-20 mt-2 w-64 rounded-card border border-border bg-surface p-2 shadow-popover"
      >
        {/* Step 1: the public profile, then where to edit it (NAV-1); drawn only while open, so
            a closed menu adds no second @username to a page such as Settings. */}
        {isOpen && handle !== null && (
          <>
            <ProfileRow name={name ?? handle} handle={handle} onOpen={closePanel} />
            <Link to="/settings#profile" className={rowClasses} onClick={closePanel}>
              {t('nav.editProfile')}
            </Link>
          </>
        )}
        {/* Step 2: every setting, the Writers' hub, Resources (writers' rights and the how-to guides, G9a; Robert,
            9 Nov 2026: "a separate Resources page from the avatar menu"), and logging out. */}
        <Link to="/settings" className={rowClasses} onClick={() => setIsOpen(false)}>
          {t('nav.settings')}
        </Link>
        <Link to="/hub" className={rowClasses} onClick={() => setIsOpen(false)}>
          {promptLinksText('writersHub')}
        </Link>
        <Link to="/resources" className={rowClasses} onClick={() => setIsOpen(false)}>
          {t('nav.resources')}
        </Link>
        <button type="button" className={rowClasses} onClick={() => void logOut()}>
          {t('nav.logOut')}
        </button>
        {logOutFailed && <Notice tone="error">{t('nav.logOutFailed')}</Notice>}
      </div>
    </div>
  );
}
