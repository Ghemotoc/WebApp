/**
 * GuidesStaffPage: Staff › Guides, where content editors write writing guides and review each
 * other's, and the owner and admins publish them (story GUIDES-4; staff boards S10 and S11;
 * architecture 1.8.3, "Writing guides").
 *
 * Tabs (links, so each has its own address): Drafts (/staff/guides), Waiting for review, Published,
 * Due for review, Areas and Authors. A language picker sits above them: a guide is written in one
 * language at a time, and English is the main one (LOCALISE-1). Plain components (staff screens).
 * Staff without the Guides area see why; the database refuses their changes anyway.
 * Who shows it: the router, inside StaffLayout. What it calls: useGuideEditor and the list and
 * panel below.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, Navigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { Select } from '@/components/ui/Select';
import { useSession } from '@/features/auth/hooks/useSession';
import { useMyStaffAccess } from '@/features/staff/hooks/useMyStaffAccess';
import {
  inPickerOrder,
  mainContentLanguage,
  useInterfaceLanguages,
} from '@/features/website/hooks/useInterfaceLanguages';
import { romaniaDateOf } from '@/features/website/lib/versionState';
import { registerWebsiteAdminTranslations } from '@/features/website/registerWebsiteAdminTranslations';
import { languageMenuName } from '@/lib/language-names';
import { cn } from '@/lib/utils';
import { guidesHomeAreaKey, type GuideContentKind } from '@/schemas/guides';

import { useGuideEditor, useGuideVersions } from '../../hooks/useGuideEditor';
import {
  englishContentOf,
  entriesOfTab,
  guideEditorEntries,
  guideEditorTabs,
  newestContentOf,
  titleOfContent,
  type GuideEditorEntry,
  type GuideEditorTab,
} from '../../lib/guideEditorLists';
import { registerGuidesAdminTranslations } from '../../registerGuidesAdminTranslations';

import { GuideEditorPanel, type GuideEditorPanelProps } from './GuideEditorPanel';
import { GuideEntryList } from './GuideEntryList';
import type { GuideChoices } from './guideFieldsProps';

/** The entry being edited: its kind and address (null while a new one has none yet). */
interface Editing {
  kind: GuideContentKind;
  entryKey: string | null;
}

/**
 * The address of a tab.
 *
 * @param tab - the tab
 * @returns its address; Drafts is the page itself
 */
function tabHref(tab: GuideEditorTab): string {
  return tab === 'drafts' ? '/staff/guides' : `/staff/guides/${tab}`;
}

/**
 * The tab links.
 *
 * @returns the navigation
 */
function GuideTabs({ current }: { current: GuideEditorTab }) {
  const { t } = useTranslation('guidesAdmin');
  return (
    <nav aria-label={t('tabs.label')}>
      <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
        {guideEditorTabs.map((tab) => (
          <li key={tab}>
            <Link
              to={tabHref(tab)}
              aria-current={tab === current ? 'page' : undefined}
              className={cn(
                'inline-flex h-11 items-center rounded-full border border-control-border px-6 type-body font-semibold no-underline',
                tab === current ? 'bg-primary text-on-primary' : 'bg-surface text-ink-heading',
              )}
            >
              {t(`tabs.${tab}`)}
            </Link>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/**
 * The drop-downs' choices: the areas (not the Guides home), the authors and the guides.
 *
 * @param entries - every entry in the language
 * @returns the choices
 */
function choicesOf(entries: GuideEditorEntry[]): GuideChoices {
  const optionsOf = (kind: GuideContentKind) =>
    entries
      .filter((entry) => entry.kind === kind && entry.entryKey !== guidesHomeAreaKey)
      .map((entry) => ({
        value: entry.entryKey,
        label: titleOfContent(newestContentOf(entry)) || entry.entryKey,
      }));
  return {
    areas: optionsOf('guide_area'),
    authors: optionsOf('guide_author'),
    guides: optionsOf('guide'),
  };
}

/**
 * The language the guides are written in: English first, then the interface's other languages.
 *
 * @returns the drop-down
 */
function GuideLanguagePicker({
  language,
  onChange,
}: {
  language: string;
  onChange: (code: string) => void;
}) {
  const { t, i18n } = useTranslation('guidesAdmin');
  const languages = inPickerOrder(useInterfaceLanguages());
  return (
    <div className="w-fit">
      <Select
        id="guides-language"
        label={t('language')}
        isLabelAbove
        options={languages.map((code) => ({
          value: code,
          label: languageMenuName(code, i18n.language),
        }))}
        value={language}
        onChange={onChange}
      />
    </div>
  );
}

/**
 * The open entry. A translation follows the English guide, so the English versions are read before
 * the form is drawn (S1-E11-125).
 *
 * @returns the editor, or the loading and problem messages of the English versions
 */
function OpenEntry(props: Omit<GuideEditorPanelProps, 'englishContent' | 'myUserId'>) {
  const { t } = useTranslation('guidesAdmin');
  const { userId } = useSession();
  const english = useGuideVersions(mainContentLanguage);
  const { entry, today } = props;
  if (english.isPending) return <p className="m-0 text-ink-muted">{t('loading')}</p>;
  if (english.isError) return <Notice tone="error">{t('loadFailed')}</Notice>;
  return (
    <GuideEditorPanel
      {...props}
      englishContent={englishContentOf(english.data.versions, entry?.entryKey ?? null, today)}
      myUserId={userId}
    />
  );
}

/**
 * The language picker, the tabs and the list or the open entry.
 *
 * @returns the working area
 */
function GuidesWorkspace({ tab, mayPublish }: { tab: GuideEditorTab; mayPublish: boolean }) {
  const { t } = useTranslation('guidesAdmin');
  const [language, setLanguage] = useState(mainContentLanguage);
  const [editing, setEditing] = useState<Editing | null>(null);
  const state = useGuideEditor(language);
  const today = romaniaDateOf(new Date());
  const entries = guideEditorEntries(state.versions, state.reviews, today);
  /** Opens an entry, or a new one, with the last message cleared. */
  const open = (next: Editing | null) => {
    state.reset();
    setEditing(next);
  };
  const editedEntry =
    entries.find((entry) => entry.kind === editing?.kind && entry.entryKey === editing.entryKey) ??
    null;
  return (
    <div className="flex flex-col gap-6">
      <GuideLanguagePicker
        language={language}
        onChange={(code) => {
          setLanguage(code);
          open(null);
        }}
      />
      {editing === null && <GuideTabs current={tab} />}
      {state.isLoading && <p className="m-0 text-ink-muted">{t('loading')}</p>}
      {state.loadFailure !== null && <Notice tone="error">{t('loadFailed')}</Notice>}
      {!state.isLoading && editing === null && (
        <GuideEntryList
          tab={tab}
          entries={entriesOfTab(entries, tab, today)}
          onEdit={(entry) => open({ kind: entry.kind, entryKey: entry.entryKey })}
          onNew={(kind) => open({ kind, entryKey: null })}
        />
      )}
      {!state.isLoading && editing !== null && (
        <OpenEntry
          kind={editing.kind}
          entry={editedEntry}
          language={language}
          today={today}
          state={state}
          mayPublish={mayPublish}
          choices={choicesOf(entries)}
          onAddressUsed={(entryKey) => setEditing({ kind: editing.kind, entryKey })}
          onBack={() => open(null)}
        />
      )}
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the Guides screen
 */
export function GuidesStaffPage() {
  const { i18n } = useTranslation();
  registerWebsiteAdminTranslations(i18n);
  registerGuidesAdminTranslations(i18n);
  const { t } = useTranslation('guidesAdmin');
  const { tab = 'drafts' } = useParams();
  const { access, isKnown } = useMyStaffAccess();
  const mayActOn = (area: string) =>
    access.areas.some((allowed) => allowed.area === area && allowed.access === 'act');
  // An address for a tab that doesn't exist opens Drafts instead of an empty page.
  if (!(guideEditorTabs as readonly string[]).includes(tab))
    return <Navigate to="/staff/guides" replace />;
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-12">
      <title>{t('documentTitle')}</title>
      <div className="flex max-w-[760px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('heading')}</h1>
        <p className="m-0 text-ink-muted">{t('intro')}</p>
        <Link
          to="/staff/audit-log?action=guide."
          className="inline-flex min-h-6 items-center type-body text-link underline"
        >
          {t('auditLink')}
        </Link>
      </div>
      {isKnown && !mayActOn('guides') && <Notice tone="error">{t('notAllowed')}</Notice>}
      {isKnown && mayActOn('guides') && (
        <GuidesWorkspace tab={tab as GuideEditorTab} mayPublish={mayActOn('guides_publish')} />
      )}
    </PageContainer>
  );
}
