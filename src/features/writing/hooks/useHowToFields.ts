/**
 * useHowToFields: a How-to chapter's fields while the writer fills them in (COOK-3a, board K02).
 *
 * The same shape as useRecipeFields: it holds the guide as typed (howToDraft.ts), tells the
 * autosave on every change, and gives the autosave two reads at each save: the fields
 * (save_chapter_layout_fields()) and the chapter's text written from them (howToToMarkdown), so
 * publishing, word counts, search, the teaser and the Word export work on a guide as on prose.
 * The problems ("Step 3 is empty", the missing parts) show only once the writer tries to publish
 * (design books item 9).
 * Who calls it: useFieldLayouts (the editor page). What it calls: howToDraft.ts, howToMarkdown.ts
 * and the editor's texts (editor.json, howTo.*).
 */
import { useRef, useState } from 'react';

import type { Json } from '@/lib/database.types';

import {
  howToDraftFrom,
  howToFieldsFrom,
  howToProblems,
  howToStartFromText,
  isHowToEmpty,
  type HowToDraft,
  type HowToProblems,
} from '../lib/howToDraft';
import { howToToMarkdown, type HowToTextLabels } from '../lib/howToMarkdown';
import type { FieldLayoutState } from '../lib/fieldLayoutSwitching';
import { useEditorTranslation } from '../registerEditorTranslations';

/** What the guide's boxes and the editor page need. */
export interface HowToFieldsState extends FieldLayoutState {
  draft: HowToDraft;
  /** What still keeps the guide from going live, worked out from the draft. */
  problems: HowToProblems;
  /** True once a publish was refused: the boxes then say what is missing. */
  isShowingProblems: boolean;
  /** True right after a written chapter's paragraphs became steps (the note above the steps). */
  cameFromText: boolean;
  /** A change: the next guide from the current one. */
  update: (change: (draft: HowToDraft) => HowToDraft) => void;
}

/** What the hook needs. */
export interface HowToFieldsOptions {
  /** chapters.draft_layout_fields as loaded. */
  saved: unknown;
  /** Called after every change, so the autosave knows (useAutosave.markChanged). */
  onChange: () => void;
}

/** "2 h 30 min" from whole minutes, in the interface language. */
function useDuration(): (minutes: number) => string {
  const { t } = useEditorTranslation();
  return (minutes) => {
    const hours = Math.floor(minutes / 60);
    const rest = minutes % 60;
    if (hours === 0) return t('howTo.minutes', { count: rest });
    if (rest === 0) return t('howTo.hours', { count: hours });
    return t('howTo.hoursAndMinutes', { hours, minutes: rest });
  };
}

/** The words the chapter's text is written with, in the writer's interface language. */
function useHowToTextLabels(): () => HowToTextLabels {
  const { t, i18n } = useEditorTranslation();
  const duration = useDuration();
  return () => ({
    difficulty: t('howTo.difficulty'),
    time: t('howTo.time'),
    makes: t('howTo.makes'),
    materials: t('howTo.materials'),
    tools: t('howTo.tools'),
    safetyNotes: t('howTo.safetyNotes'),
    steps: t('howTo.steps'),
    storyBehind: t('howTo.storyBehind'),
    level: (difficulty) => t(`howTo.levels.${difficulty}`),
    duration,
    check: (check) => t('howTo.checkLine', { check }),
    locale: i18n.language,
  });
}

/**
 * Starts the guide from what the chapter holds.
 *
 * @param options - the saved fields and the change callback
 * @returns the guide, its problems and the actions on it
 */
export function useHowToFields({ saved, onChange }: HowToFieldsOptions): HowToFieldsState {
  const [draft, setDraft] = useState(() => howToDraftFrom(saved));
  const [isShowingProblems, setShowingProblems] = useState(false);
  const [cameFromText, setCameFromText] = useState(false);
  // The latest guide, read by the autosave between renders (it saves on a timer).
  const draftRef = useRef(draft);
  const labels = useHowToTextLabels();

  /** Keeps the new guide on screen and for the next save. */
  function keep(next: HowToDraft) {
    draftRef.current = next;
    setDraft(next);
    onChange();
  }

  /** Shows a guide the server already has, so nothing is marked as changed (S1-E3-16). */
  function load(serverFields: unknown) {
    draftRef.current = howToDraftFrom(serverFields);
    setDraft(draftRef.current);
  }

  /** Paragraphs become steps, pictures included; the note above the steps says so. */
  function startFromText(text: string) {
    const { picture, steps } = howToStartFromText(text);
    if (steps.length === 0 && picture === null) return;
    setCameFromText(steps.length > 0);
    keep({ ...draftRef.current, picture, steps });
  }

  /** True when the guide can go live; otherwise the boxes start saying what is missing. */
  function checkBeforePublish(): boolean {
    const found = howToProblems(draftRef.current);
    const isReady = found.missing.length === 0 && found.emptySteps.length === 0;
    setShowingProblems(!isReady);
    return isReady;
  }

  return {
    draft,
    problems: howToProblems(draft),
    isShowingProblems,
    cameFromText,
    // A change from any box, worked out from the latest guide, never a stale one.
    update: (change) => keep(change(draftRef.current)),
    // The fields are plain JSON values (numbers, text, lists), so they pass as Json as they are.
    readFields: () => howToFieldsFrom(draftRef.current) as unknown as Json,
    readMarkdown: () => howToToMarkdown(howToFieldsFrom(draftRef.current), labels()),
    isEmpty: () => isHowToEmpty(draftRef.current),
    startFromText,
    load,
    checkBeforePublish,
  };
}
