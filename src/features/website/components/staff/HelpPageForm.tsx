/**
 * HelpPageForm: one help page being written (story S1-E11-12 criteria 1, 5, 6 and 7).
 *
 * A web address (only for a new page; an address never changes once used), a title, one of the six
 * groups (S1-E20-04; kept once for every language, HelpGroupField) and the body in the safe Markdown subset, with a preview beside it, then the search and share
 * fields (S1-E11-37). Legal wording is marked, and the
 * editor reminds the admin it must match the legal documents. Links to our own pages are checked
 * when publishing; a broken one is named.
 * Who shows it: HelpEditor. What it calls: the editor state's act() and
 * useHelpGroupChoice.
 */
import { useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import type { Json } from '@/lib/database.types';
import { helpPageLimits, type HelpGroupKey, type HelpPageContent } from '@/schemas/websiteContent';

import { useHelpGroupChoice } from '../../hooks/useHelpGroupChoice';
import type { HelpPlacesState } from '../../hooks/useHelpPlaces';
import type { WebsiteEditorState } from '../../hooks/useWebsiteEditor';
import type { DraftInput } from '../../api/websiteContentStore';
import { problemAt } from '../../lib/fieldProblems';

import { AddressField } from './AddressField';
import { CountedField } from './CountedField';
import { HelpGroupField } from './HelpGroupField';
import { LegalWordingBox } from './LegalWordingBox';
import { MarkdownField } from './MarkdownField';
import { PublishControls } from './PublishControls';
import { SearchFieldsBox } from './SearchFieldsBox';
import { languageAttributes } from '@/lib/text-direction';

/** What the form needs. */
export interface HelpPageFormProps {
  marketCode: string;
  language: string;
  /** The page's address, or null for a new page (the admin types one). */
  entryKey: string | null;
  initial: HelpPageContent;
  initialShowFrom: string;
  today: string;
  state: WebsiteEditorState;
  /** The groups and which page is in which. */
  places: HelpPlacesState;
}

/** What the page's fields need. */
interface HelpPageFieldsProps {
  page: HelpPageContent;
  language: string;
  labelOf: (path: string) => string;
  problemOf: (path: string) => string | null;
  onChange: (next: HelpPageContent) => void;
  /** The field for the page's group, beside the title. */
  groupField: ReactNode;
}

/**
 * The page's title and group (side by side from 768 px), the legal wording box and the body
 * with its preview.
 *
 * @returns the fields
 */
function HelpPageFields({
  page,
  language,
  labelOf,
  problemOf,
  onChange,
  groupField,
}: HelpPageFieldsProps) {
  return (
    <>
      <div className="grid gap-4 md:grid-cols-2">
        <CountedField
          id="help-title"
          label={labelOf('title')}
          value={page.title}
          limit={helpPageLimits.title}
          {...languageAttributes(language)}
          serverProblem={problemOf('title')}
          onChange={(title) => onChange({ ...page, title })}
        />
        {groupField}
      </div>
      <LegalWordingBox
        isLegal={page.isLegal}
        onChange={(isLegal) => onChange({ ...page, isLegal })}
      />
      <MarkdownField
        id="help-body"
        label={labelOf('body')}
        value={page.body}
        limit={helpPageLimits.body}
        rows={14}
        language={language}
        serverProblem={problemOf('body')}
        onChange={(body) => onChange({ ...page, body })}
      />
      {/* The search and share fields (S1-E11-37): empty ones use the title and first lines. */}
      <SearchFieldsBox
        idPrefix="help"
        search={page.search}
        language={language}
        problemOf={problemOf}
        onChange={(search) => onChange({ ...page, search })}
      />
    </>
  );
}

/**
 * The version to save, from what the form holds.
 *
 * @param page - the page's text
 * @param place - its address, country, language and first day
 * @returns the draft
 */
function draftOf(
  page: HelpPageContent,
  place: { address: string; marketCode: string; language: string; showFrom: string },
): DraftInput {
  return {
    kind: 'help_page',
    entryKey: place.address,
    marketCode: place.marketCode,
    languageCode: place.language,
    content: page as unknown as Json,
    showFrom: place.showFrom,
    showUntil: null,
  };
}

/**
 * Renders the form.
 *
 * @returns the fields, the preview and the publish block
 */
export function HelpPageForm({
  marketCode,
  language,
  entryKey,
  initial,
  initialShowFrom,
  today,
  state,
  places,
}: HelpPageFormProps) {
  const { t } = useTranslation('websiteAdmin');
  const [page, setPage] = useState(initial);
  const [address, setAddress] = useState(entryKey ?? '');
  const [showFrom, setShowFrom] = useState(initialShowFrom);
  const group = useHelpGroupChoice(places, entryKey);
  /** Moves the page to a group, and keeps the group's name in the page's own text. */
  function chooseGroup(key: HelpGroupKey, name: string) {
    group.choose(key);
    setPage({ ...page, section: name });
  }
  const problemOf = (path: string) => problemAt(state.failure, path);
  const labelOf = (path: string) => t(`help.fields.${path}`, { defaultValue: path });
  const draft = draftOf(page, { address, marketCode, language, showFrom });
  return (
    <div className="flex flex-col gap-4">
      {entryKey === null && (
        <AddressField
          id="help-address"
          label={t('help.fields.address')}
          hint={t('help.addressHint')}
          value={address}
          onChange={setAddress}
        />
      )}
      <HelpPageFields
        page={page}
        language={language}
        labelOf={labelOf}
        problemOf={problemOf}
        onChange={setPage}
        groupField={
          <HelpGroupField
            places={places}
            language={language}
            isNewPage={entryKey === null}
            chosen={group.chosen}
            onChoose={chooseGroup}
          />
        }
      />
      <PublishControls
        idPrefix="help"
        draft={draft}
        onShowFromChange={setShowFrom}
        today={today}
        state={group.savingWith(state, address)}
        labelOf={labelOf}
      />
    </div>
  );
}
