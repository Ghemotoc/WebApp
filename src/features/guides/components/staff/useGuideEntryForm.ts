/**
 * useGuideEntryForm: the shared state of the guide, area and author forms: the values, the new
 * entry's address, the "Show from" date and whether anything changed (story GUIDES-4).
 *
 * Who calls it: GuideForm, GuideAreaForm and GuideAuthorForm. What it calls: the editor's act(),
 * through run(), which tells the panel a new entry's address once its first save worked.
 */
import { useState } from 'react';

import type { GuideContentKind } from '@/schemas/guides';

import type { GuideDraftInput } from '../../api/staff/guideEditor';
import type { GuideEditorAction, GuideEditorState } from '../../hooks/useGuideEditor';
import type { GuideEditorEntry } from '../../lib/guideEditorLists';

/** What every entry form receives from the panel. */
export interface GuideEntryFormProps {
  kind: GuideContentKind;
  /** The entry as stored, or null for a new one. */
  entry: GuideEditorEntry | null;
  language: string;
  today: string;
  state: GuideEditorState;
  mayPublish: boolean;
  /** Called with a new entry's address once it is saved, so the panel follows it. */
  onAddressUsed: (entryKey: string) => void;
}

/**
 * Holds one form's state.
 *
 * @param props - the form's props
 * @param initial - the values to start from
 * @param startsChanged - true when those values already differ from the stored ones, as when the
 *   English guide changed since a translation was saved (S1-E11-125)
 * @returns the values and their setters, the draft to send and run()
 */
export function useGuideEntryForm<Values>(
  props: GuideEntryFormProps,
  initial: Values,
  startsChanged = false,
) {
  const { kind, entry, language, state, onAddressUsed } = props;
  const [values, setValues] = useState(initial);
  const [address, setAddress] = useState(entry?.entryKey ?? '');
  const [showFrom, setShowFrom] = useState(entry?.versions.draft?.showFrom ?? props.today);
  const [isChanged, setIsChanged] = useState(startsChanged);
  /** Builds the draft from the values as they are saved. */
  const draftOf = (content: GuideDraftInput['content']): GuideDraftInput => ({
    kind,
    entryKey: address,
    languageCode: language,
    content,
    showFrom,
  });
  /** Runs an action; a new entry's first successful save makes the panel follow its address. */
  const run = (action: GuideEditorAction) => {
    void state.act(action).then((worked) => {
      if (worked && entry === null) onAddressUsed(address);
    });
  };
  return {
    values,
    setValues: (next: Values) => {
      setValues(next);
      setIsChanged(true);
    },
    address,
    setAddress,
    setShowFrom: (date: string) => {
      setShowFrom(date);
      setIsChanged(true);
    },
    isChanged,
    draftOf,
    run,
  };
}
