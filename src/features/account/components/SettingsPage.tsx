/**
 * SettingsPage: Settings, screen 6.3 (story S1-E2-04 starts it; design/boards/Settings.dc.html;
 * split into groups with a side menu by bundle PROFILE-1, 6 Nov 2026: Robert, 11:21 UTC, "it's
 * very long, you need to scroll a lot, so I will need it to be compartmentalized a bit better").
 *
 * Who shows it: the router, at /settings; the top bar links here while signed in.
 * Since NEWLOOK-12a (boards J01 to J34) it uses the two columns of the new look's settings pages
 * (SettingsColumns): at the side the title, "Signed in as …" and the menu of seven groups
 * (SettingsNav); beside them a moderator's question about one of the person's reports when there
 * is one (S1-E10-08, first, so it is never missed) and the open group's panels, each an
 * Isabelline box (SettingsGroupPanel, which lists them). The address
 * says which group is open (/settings#privacy) and every older link to a panel
 * (/settings#teacher-badge) opens its group (hooks/useSettingsGroup.ts). The board's other tabs
 * (Language, My certificates) arrive with their stories, so only what works is shown
 * (docs/board-fixes.md).
 * Signed out, it says to log in; without a username, Profile links to setup.
 */
import { useTranslation } from 'react-i18next';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { SettingsColumns } from '@/components/ui/SettingsColumns';

import { ReportQuestionsSection } from '@/features/reporting/components/ReportQuestionsSection';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';

import { settingsPanelId, useSettingsGroup } from '../hooks/useSettingsGroup';
import { useMyNames } from '../hooks/useMyNames';
import { displayName } from '../lib/nameRules';

import { SettingsGroupPanel } from './SettingsGroupPanel';
import { SettingsNav } from './SettingsNav';

/**
 * The open group's panels, focusable so a pick in the menu can move the focus there.
 *
 * @param props.account - useMyNames's result, loaded
 * @returns the panels
 */
function SettingsGroups({ account }: { account: ReturnType<typeof useMyNames> }) {
  const { group } = useSettingsGroup();
  const { names } = account;
  if (names === null) return null;
  return (
    // Not a named region: each panel inside is one already, with its own heading. Each panel is
    // an Isabelline box (boards J01 to J34, NEWLOOK-12a; the flat panels of bundle 10 are gone).
    <div id={settingsPanelId} tabIndex={-1} className="flex min-w-0 flex-col gap-5 outline-none">
      <SettingsGroupPanel group={group} account={account} names={names} />
    </div>
  );
}

/**
 * The side column: the title, who is signed in and the menu (kit `.setp`, boards J01 to J34).
 *
 * @param props.account - useMyNames's result
 * @returns the side column's parts
 */
function SettingsSide({ account }: { account: ReturnType<typeof useMyNames> }) {
  const { t } = useTranslation('account');
  const { group } = useSettingsGroup();
  const names = account.names;

  /** After a pick, the focus moves to the group, so a keyboard or screen reader user lands there. */
  function focusPanel() {
    window.requestAnimationFrame(() =>
      document.getElementById(settingsPanelId)?.focus({ preventScroll: true }),
    );
  }

  return (
    <>
      {/* The board's plain title, with no eyebrow above it (COPY-1: an eyebrow never repeats
          its heading). */}
      <h1 className="m-0 type-title text-ink-heading break-words">{t('settings.heading')}</h1>
      {names?.handle !== undefined && names.handle !== null && (
        <p className="m-0 type-meta text-ink-muted">
          {t('settings.signedInAs', {
            name: displayName(names.handle, names.penName),
            handle: names.handle,
          })}
        </p>
      )}
      {account.names !== null && <SettingsNav open={group} onPick={focusPanel} />}
    </>
  );
}

/**
 * What sits beside the menu: a wait, a message, or the open group.
 *
 * @param props.account - useMyNames's result
 * @returns the page's main column
 */
function SettingsBody({ account }: { account: ReturnType<typeof useMyNames> }) {
  const { t } = useTranslation('account');
  if (!account.isKnown) return <PagePlaceholder shape="text" isInsidePage />;
  // A visitor goes straight to log in and comes back here (Robert, 12 Dec 2026).
  if (!account.isSignedIn) return <SignInRedirect />;
  if (account.loadFailed || account.names === null) {
    return <Notice tone="error">{t('errors.loadFailed')}</Notice>;
  }
  return (
    <>
      {/* A moderator's question about one of the person's reports (S1-E10-08), first, so it is
          never missed. */}
      <div className="empty:hidden">
        <ReportQuestionsSection />
      </div>
      <SettingsGroups account={account} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Settings screen
 */
export function SettingsPage() {
  const { t } = useTranslation('account');
  const account = useMyNames();
  return (
    <PageContainer className="tmc-rise relative pt-12 pb-6">
      <title>{t('settings.documentTitle')}</title>
      {/* The two columns of the new look's settings pages: the title and menu at the side, the
          open group's boxes beside them (SettingsColumns; boards J01 to J34). */}
      <SettingsColumns side={<SettingsSide account={account} />}>
        <SettingsBody account={account} />
      </SettingsColumns>
    </PageContainer>
  );
}
