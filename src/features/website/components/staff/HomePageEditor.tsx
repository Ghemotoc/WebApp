/**
 * HomePageEditor: Website › Home page, the editor for one market's home page in one language
 * (story S1-E11-06 criteria 2 to 8; architecture 1.8.6).
 *
 * The admin edits the hero, "Why write here", the safety lines and the questions heading, with a
 * counter on every field and a live preview of the hero beside them. The fields sit in folding
 * sections with the preview at the right, the staff editor pattern (S1-E11-49). Save draft keeps the work;
 * Publish (or Schedule, for a later date) sends it live at 00:00 Romanian time on the "show from"
 * date. Earlier versions can be restored as a draft.
 * Who shows it: WebsiteAdminPage, after the market and language are picked.
 * What it calls: useWebsiteEditor('home_page'), then EditorColumns, EditorSection, CountedField,
 * HeroPreview, PublishControls and VersionHistory.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import type { Json } from '@/lib/database.types';
import { homePageContentSchema, type HomePageContent } from '@/schemas/websiteContent';

import type { ContentVersion } from '../../api/websiteContentStore';
import { useWebsiteEditor, type WebsiteEditorState } from '../../hooks/useWebsiteEditor';
import { labelPartsOf, textAt, withTextAt } from '../../lib/contentPaths';
import { problemAt } from '../../lib/fieldProblems';
import {
  bandFields,
  bandNames,
  emptyHomePage,
  heroFields,
  sectionFields,
  withEveryPart,
  type HomePageField,
} from '../../lib/homePageFields';
import { romaniaDateOf, sortEntryVersions } from '../../lib/versionState';

import { EditorSection } from '@/features/staff/components/editor/EditorSection';
import { EditorColumns } from '@/features/staff/components/editor/StaffEditorLayout';

import { CountedField } from './CountedField';
import { HeroPreview } from './HeroPreview';
import { PublishControls } from './PublishControls';
import { SearchFieldsBox } from './SearchFieldsBox';
import { VersionHistory } from './VersionHistory';
import { languageAttributes } from '@/lib/text-direction';

/** What the editor needs. */
interface HomePageEditorProps {
  marketCode: string;
  language: string;
}

/**
 * Reads a version's content as a home page, or an empty one.
 *
 * @returns the content
 */
function homePageOf(version: ContentVersion | null): HomePageContent {
  const parsed = homePageContentSchema.safeParse(version?.content);
  if (!parsed.success) return emptyHomePage();
  // A version saved before the "Your rights" card (LOOK-2) or the bands (LOOK-3) existed gets
  // empty fields for them.
  return withEveryPart(parsed.data);
}

/**
 * Gives a field's label, numbered when it is one of several ("Short point 2").
 *
 * @returns the label function
 */
function useHomeFieldLabel() {
  const { t } = useTranslation('websiteAdmin');
  return (path: string) => {
    const { labelKey, number } = labelPartsOf(path);
    // A band's field ("writeBand.points.2.title") shares one label with the band's name in it.
    const [first, ...rest] = labelKey.split('.');
    const isBand = bandNames.some((name) => name === first);
    if (isBand) {
      const band = t(`home.fields.bandNames.${first ?? ''}`);
      return t(`home.fields.band.${rest.join('.')}`, { band, number: number ?? 1 });
    }
    return t(`home.fields.${labelKey}`, { number: number ?? 1 });
  };
}

/** What the form needs. */
interface HomePageFormProps extends HomePageEditorProps {
  initial: HomePageContent;
  initialShowFrom: string;
  today: string;
  state: WebsiteEditorState;
}

/**
 * A group of fields.
 *
 * @returns the fields
 */
function FieldGroup({
  fields,
  page,
  language,
  state,
  onChange,
}: {
  fields: HomePageField[];
  page: HomePageContent;
  language: string;
  state: WebsiteEditorState;
  onChange: (path: string, value: string) => void;
}) {
  const labelOf = useHomeFieldLabel();
  const problemOf = (path: string) => problemAt(state.failure, path);
  return (
    <div className="grid gap-4 md:grid-cols-2">
      {fields.map((field) => (
        <div key={field.path} className={field.isMultiline ? 'md:col-span-2' : undefined}>
          <CountedField
            id={`home-${field.path.replaceAll('.', '-')}`}
            label={labelOf(field.path)}
            value={textAt(page, field.path)}
            limit={field.limit}
            isMultiline={field.isMultiline}
            rows={2}
            {...languageAttributes(language)}
            serverProblem={problemOf(field.path)}
            onChange={(value) => onChange(field.path, value)}
          />
        </div>
      ))}
    </div>
  );
}

/**
 * The home page with one text changed.
 *
 * @param page - the page as it is
 * @param path - the field's path ("lede", "whyCards.2.body")
 * @param value - the new text
 * @returns a new page; the old one is left as it was
 */
function withHomeText(page: HomePageContent, path: string, value: string): HomePageContent {
  return withTextAt(page as unknown as Json, path, value) as unknown as HomePageContent;
}

/** What one folding section of home page fields needs. */
type HomeSectionProps = { title: string; summary?: string } & Parameters<typeof FieldGroup>[0];

/**
 * One folding section of home page fields (the hero, the sections under it or the bands), on
 * the staff editor pattern (S1-E11-49). It opens by itself while one of its fields is refused.
 *
 * @returns the section
 */
function HomeSection({ title, summary, ...groupProps }: HomeSectionProps) {
  const hasProblem = groupProps.fields.some(
    (field) => problemAt(groupProps.state.failure, field.path) !== null,
  );
  return (
    <EditorSection title={title} summary={summary} hasProblem={hasProblem}>
      <FieldGroup {...groupProps} />
    </EditorSection>
  );
}

/**
 * The folding sections of text: the hero, the sections under it, the bands (LOOK-3) and the
 * search and share fields (S1-E11-37).
 *
 * @returns the sections
 */
function HomeSections({
  page,
  setPage,
  ...props
}: Omit<Parameters<typeof FieldGroup>[0], 'fields'> & {
  setPage: (change: (current: HomePageContent) => HomePageContent) => void;
}) {
  const { t } = useTranslation('websiteAdmin');
  const headline = `${page.headlineFirst} ${page.headlineSecond}`.trim();
  return (
    <>
      <HomeSection
        title={t('home.heroLegend')}
        summary={headline}
        fields={heroFields}
        page={page}
        {...props}
      />
      <HomeSection title={t('home.sectionsLegend')} fields={sectionFields} page={page} {...props} />
      <HomeSection title={t('home.bandsLegend')} fields={bandFields} page={page} {...props} />
      <EditorSection title={t('search.legend')}>
        <SearchFieldsBox
          idPrefix="home"
          isTitleShownBySection
          search={page.search}
          language={props.language}
          problemOf={(path) => problemAt(props.state.failure, path)}
          onChange={(search) => setPage((current) => ({ ...current, search }))}
        />
      </EditorSection>
    </>
  );
}

/**
 * The fields, the preview and the publish block for one version being edited: the folding
 * sections in the middle and the live hero preview at the right (S1-E11-49 criterion 1).
 *
 * @returns the form
 */
function HomePageForm({
  marketCode,
  language,
  initial,
  initialShowFrom,
  today,
  state,
}: HomePageFormProps) {
  const labelOf = useHomeFieldLabel();
  const [page, setPage] = useState(initial);
  const [showFrom, setShowFrom] = useState(initialShowFrom);
  const change = (path: string, value: string) =>
    setPage((current) => withHomeText(current, path, value));
  const draft = {
    kind: 'home_page' as const,
    entryKey: 'home',
    marketCode,
    languageCode: language,
    content: page as unknown as Json,
    showFrom,
    showUntil: null,
  };
  return (
    <div data-editor-form="">
      <EditorColumns preview={<HeroPreview page={page} language={language} />}>
        <HomeSections
          page={page}
          setPage={setPage}
          language={language}
          state={state}
          onChange={change}
        />
        <PublishControls
          idPrefix="home"
          draft={draft}
          onShowFromChange={setShowFrom}
          today={today}
          state={state}
          labelOf={labelOf}
        />
      </EditorColumns>
    </div>
  );
}

/**
 * Renders the editor for the market and language.
 *
 * @returns the editor and its history
 */
export function HomePageEditor({ marketCode, language }: HomePageEditorProps) {
  const { t } = useTranslation('websiteAdmin');
  const state = useWebsiteEditor('home_page', marketCode);
  const today = romaniaDateOf(new Date());
  const versions = state.versions.filter(
    (version) => version.entryKey === 'home' && version.languageCode === language,
  );
  const entry = sortEntryVersions(versions, today);
  const source = entry.draft ?? entry.scheduled ?? entry.live;
  if (state.isLoading) return <p className="m-0 text-ink-muted">{t('loading')}</p>;
  return (
    <div className="flex flex-col gap-8">
      <HomePageForm
        key={`${marketCode}-${language}-${source?.id ?? 'new'}-${source?.updatedAt ?? ''}`}
        marketCode={marketCode}
        language={language}
        initial={homePageOf(source)}
        initialShowFrom={entry.draft?.showFrom ?? today}
        today={today}
        state={state}
      />
      <VersionHistory
        entry={entry}
        state={state}
        describe={(version) =>
          `${homePageOf(version).headlineFirst} ${homePageOf(version).headlineSecond}`
        }
      />
    </div>
  );
}
