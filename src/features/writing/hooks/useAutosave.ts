/**
 * useAutosave: saves the chapter draft half a second after the writer stops typing (board D05,
 * user story 5.5: "Saving (after half a second)"), at once when the editor loses focus, and
 * tries again every 10 seconds while a save failed or is waiting (story S1-E3-02a; "Not saved
 * yet. Trying again"). It keeps a copy on the device while anything is unsaved and handles a
 * version conflict (story S1-E3-02b).
 *
 * Who calls it: ChapterEditorPage, which gives it a way to read the current title and body and
 * whether the browser is online (useOnlineStatus, S1-E1-05).
 * What it calls: the zod schema (src/schemas/chapter.ts), then api/chapters.ts →
 * save_chapter_draft(); for a Recipe chapter (COOK-2) it then saves the fields with the version the
 * text save answered (api/layoutFields.ts → save_chapter_layout_fields()), so the text and the
 * fields move together; lib/draftStore.ts keeps and forgets the device copy.
 * The version: the hook keeps the draft_version the last save returned, so the database can
 * tell a save from a stale copy (a conflict). On a conflict saving stops until the writer
 * chooses: keepMine() saves this device's text over the other one, acceptOther() takes the
 * other device's version (the screen loads its text first).
 * States, shown by SaveStatus: idle, unsaved, saving, saved (with the time), offline (kept on
 * this device), conflict, failed, notActive and invalid (the rule that was broken).
 */
import { useCallback, useEffect, useRef, useState, type MutableRefObject } from 'react';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import { chapterDraftSchema } from '@/schemas/chapter';

import { saveChapterDraft, type SaveDraftResult } from '../api/chapters';
import { saveChapterLayoutFields } from '../api/layoutFields';
import { forgetDraftOnDevice } from '../lib/draftStore';

import { useDeviceKeep } from './useDeviceKeep';

/** How often a failed or waiting save is tried again (board D05: "retries every 10 seconds"). */
export const AUTOSAVE_INTERVAL_MILLISECONDS = 10_000;

/** The pause after the last keystroke before the draft saves (board D05, user story 5.5). */
export const AUTOSAVE_PAUSE_MILLISECONDS = 500;

/** What the save status can be. */
export type SaveState =
  | { kind: 'idle' }
  | { kind: 'unsaved' }
  | { kind: 'saving' }
  | { kind: 'saved'; at: Date; wordCount: number }
  | { kind: 'offline' }
  | { kind: 'conflict'; serverVersion: number }
  | { kind: 'failed' }
  | { kind: 'notActive' }
  | { kind: 'invalid'; messageKey: string };

/**
 * The status to show for a save's answer.
 *
 * @param result - what save_chapter_draft() answered
 * @returns the state
 */
function stateFor(result: SaveDraftResult): SaveState {
  if (result.status === 'saved') {
    return { kind: 'saved', at: new Date(result.savedAt), wordCount: result.wordCount };
  }
  if (result.status === 'conflict') return { kind: 'conflict', serverVersion: result.version };
  if (result.status === 'not_active') return { kind: 'notActive' };
  return { kind: 'failed' };
}

/** What the hook needs: the chapter, a way to read the screen and the connection. */
export interface AutosaveOptions {
  chapterCode: string;
  /** The draft_version the text on screen is based on (the server's, or a device copy's). */
  initialVersion: number;
  /** True when the screen opened with unsaved text from the device copy, so it saves soon. */
  startsWithChanges?: boolean;
  /** Reads the current title and body (as Markdown) from the editor. */
  readDraft: () => { title: string; body: string };
  /** False while the browser is offline: nothing is sent, the device copy holds the text. */
  isOnline?: boolean;
  /**
   * A Recipe chapter's fields to save after the text (COOK-2), or null for every other layout.
   * Read at each save, like readDraft.
   */
  readLayoutFields?: () => Json | null;
}

/** The values the save, the timers and the conflict exits share, held in refs. */
interface AutosaveRefs {
  version: MutableRefObject<number>;
  hasChanges: MutableRefObject<boolean>;
  isSaving: MutableRefObject<boolean>;
  /** True when a save was asked for while another was in flight: it runs as soon as that ends. */
  isSaveWaiting: MutableRefObject<boolean>;
  isStopped: MutableRefObject<boolean>;
  isOnline: MutableRefObject<boolean>;
  readDraft: MutableRefObject<() => { title: string; body: string }>;
  readLayoutFields: MutableRefObject<() => Json | null>;
}

/**
 * Refs, not state: the interval and the blur handler must see the latest values without
 * re-creating themselves on every keystroke.
 *
 * @returns the refs, with isOnline and readDraft kept current on every render
 */
function useAutosaveRefs(options: AutosaveOptions): AutosaveRefs {
  const refs: AutosaveRefs = {
    version: useRef(options.initialVersion),
    hasChanges: useRef(options.startsWithChanges === true),
    isSaving: useRef(false),
    isSaveWaiting: useRef(false),
    isStopped: useRef(false),
    isOnline: useRef(options.isOnline ?? true),
    readDraft: useRef(options.readDraft),
    readLayoutFields: useRef(options.readLayoutFields ?? noLayoutFields),
  };
  refs.isOnline.current = options.isOnline ?? true;
  refs.readDraft.current = options.readDraft;
  refs.readLayoutFields.current = options.readLayoutFields ?? noLayoutFields;
  return refs;
}

/** Prose, plays and poems have no fields to save. */
function noLayoutFields(): Json | null {
  return null;
}

/**
 * Saves a Recipe chapter's fields after its text went through (COOK-2), and answers the save as
 * one result: the fields' newer version when they saved, a conflict or a refusal when they didn't.
 * A chapter whose layout changed meanwhile ("wrong_layout") keeps the text's result.
 *
 * @param client - the shared Supabase client
 * @param context - the chapter and the refs (the fields come from readLayoutFields)
 * @param textResult - what save_chapter_draft() answered
 * @returns the result applyResult() shows
 */
async function withLayoutFields(
  client: AppSupabaseClient,
  { chapterCode, refs }: AutosaveContext,
  textResult: SaveDraftResult,
): Promise<SaveDraftResult> {
  const fields = refs.readLayoutFields.current();
  if (textResult.status !== 'saved' || fields === null) return textResult;
  // The text is saved: keep its version now, so a failed fields save can't leave this device on
  // the old version (its next text save would then look like a conflict with itself).
  refs.version.current = textResult.version;
  const fieldsResult = await saveChapterLayoutFields(
    client,
    chapterCode,
    fields,
    textResult.version,
  );
  switch (fieldsResult.status) {
    case 'saved':
      return { ...textResult, version: fieldsResult.version };
    case 'conflict':
      return { status: 'conflict', version: fieldsResult.version, savedAt: null };
    case 'wrong_layout':
      return textResult;
    default:
      return { status: fieldsResult.status };
  }
}

/** What the save and the conflict exits work on, passed as one bundle. */
interface AutosaveContext {
  chapterCode: string;
  refs: AutosaveRefs;
  device: ReturnType<typeof useDeviceKeep>;
  setState: (state: SaveState) => void;
}

/**
 * Applies a save's answer: the new version (and the device copy goes unless the writer typed
 * meanwhile), a conflict (saving stops) or a refusal (the changes stay).
 *
 * When the writer typed while the save was in flight, the status goes back to "Unsaved changes"
 * instead of "Saved": the newer words are still waiting for the next save (FINAL-1; before, the
 * status said "Saved" until the next keystroke or tick).
 */
function applyResult({ refs, device, setState }: AutosaveContext, result: SaveDraftResult) {
  if (result.status === 'saved') {
    refs.version.current = result.version;
    if (refs.hasChanges.current) {
      setState(refs.isOnline.current ? { kind: 'unsaved' } : { kind: 'offline' });
      return;
    }
    device.forget();
  }
  if (result.status === 'conflict') refs.isStopped.current = true;
  if (result.status === 'not_active' || result.status === 'not_found')
    refs.hasChanges.current = true;
  setState(stateFor(result));
}

/**
 * Checks what is on screen against the rules (rule 8), or says which rule broke.
 *
 * @returns the checked draft, or null after setting the "invalid" state
 */
function checkedDraft({ refs, setState }: AutosaveContext) {
  const checked = chapterDraftSchema.safeParse({
    ...refs.readDraft.current(),
    expectedVersion: refs.version.current,
  });
  if (checked.success) return checked.data;
  setState({
    kind: 'invalid',
    messageKey: checked.error.issues[0]?.message ?? 'errors.saveFailed',
  });
  return null;
}

/**
 * Sends one save: checks the draft, sends it and applies the answer.
 *
 * @param context - the refs, the device copy and the state setter
 * @returns when the answer is applied
 */
async function sendOnce(context: AutosaveContext): Promise<void> {
  const { chapterCode, refs, setState } = context;
  // Step 1: offline, nothing is sent; the device copy already holds the text.
  if (!refs.isOnline.current) return setState({ kind: 'offline' });
  // Step 2: the rules (rule 8).
  const draft = checkedDraft(context);
  if (draft === null) return;
  // Step 3: send. Changes made while the save is in flight are kept for the next one.
  refs.isSaving.current = true;
  refs.hasChanges.current = false;
  setState({ kind: 'saving' });
  try {
    const client = await requireClient();
    const textResult = await saveChapterDraft(client, chapterCode, draft);
    applyResult(context, await withLayoutFields(client, context, textResult));
  } catch {
    // No connection, or the database refused: keep the changes and try again next time.
    refs.hasChanges.current = true;
    setState(refs.isOnline.current ? { kind: 'failed' } : { kind: 'offline' });
  } finally {
    refs.isSaving.current = false;
  }
}

/**
 * Builds the save: checks, sends and applies the answer. A save asked for while another is in
 * flight (the pause after typing ends during a slow save, or a toolbar click blurs the text and
 * changes it at once) waits and runs as soon as the first one ends, so the newest words never sit
 * unsaved until the next keystroke.
 *
 * @returns save(), stable for the chapter
 */
function useSave(context: AutosaveContext) {
  const { refs } = context;
  return useCallback(async () => {
    // Step 1: nothing to do after a conflict.
    if (refs.isStopped.current) return;
    // Step 2: a save in flight: remember the ask, it runs when that save ends.
    if (refs.isSaving.current) {
      refs.isSaveWaiting.current = true;
      return;
    }
    // Step 3: nothing changed, nothing to send.
    if (!refs.hasChanges.current) return;
    await sendOnce(context);
    // Step 4: run the asks that waited, while there are still changes to send.
    while (refs.isSaveWaiting.current && refs.hasChanges.current && !refs.isStopped.current) {
      refs.isSaveWaiting.current = false;
      await sendOnce(context);
    }
    refs.isSaveWaiting.current = false;
    // The refs and setState never change identity, so only the chapter and the device matter.
  }, [context.chapterCode, context.device]);
}

/**
 * The two ways out of a conflict (S1-E3-02b).
 *
 * @returns keepMine (this device's text replaces the other) and acceptOther (the screen loaded
 *   the other one; nothing is left to save)
 */
function useConflictExits(context: AutosaveContext, save: () => Promise<void>) {
  const { chapterCode, refs, device, setState } = context;
  const keepMine = useCallback(
    async (serverVersion: number) => {
      refs.version.current = serverVersion;
      refs.isStopped.current = false;
      refs.hasChanges.current = true;
      await save();
    },
    [refs, save],
  );
  const acceptOther = useCallback(
    (serverVersion: number) => {
      refs.version.current = serverVersion;
      refs.isStopped.current = false;
      refs.hasChanges.current = false;
      device.cancel();
      void forgetDraftOnDevice(chapterCode);
      setState({ kind: 'idle' });
    },
    [chapterCode, device, refs, setState],
  );
  return { keepMine, acceptOther };
}

/**
 * Runs the autosave.
 *
 * @returns state; markChanged (on every edit, saves after the pause); saveNow (on blur); isAllSaved (asked before
 *   publishing); readVersion (History's restore); keepMine and acceptOther (the two ways out of a conflict)
 */
export function useAutosave(options: AutosaveOptions) {
  const { chapterCode, isOnline = true } = options;
  const [state, setState] = useState<SaveState>(
    options.startsWithChanges === true ? { kind: 'unsaved' } : { kind: 'idle' },
  );
  const refs = useAutosaveRefs(options);
  const device = useDeviceKeep(chapterCode, refs.readDraft, refs.version);
  const context: AutosaveContext = { chapterCode, refs, device, setState };
  const save = useSave(context);
  const exits = useConflictExits(context, save);

  // The half-second pause: every edit restarts it, so a save goes once the writer stops typing.
  const pauseTimer = useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(pauseTimer.current), []);

  /** Every edit marks the draft as changed, keeps a copy on the device and restarts the pause. */
  const markChanged = useCallback(() => {
    refs.hasChanges.current = true;
    device.keepSoon();
    window.clearTimeout(pauseTimer.current);
    pauseTimer.current = window.setTimeout(() => void save(), AUTOSAVE_PAUSE_MILLISECONDS);
    setState((current) => {
      if (current.kind === 'saving' || current.kind === 'conflict') return current;
      return refs.isOnline.current ? { kind: 'unsaved' } : { kind: 'offline' };
    });
    // The refs never change identity.
  }, [device, save]);

  // The 10-second retry (board D05), and a save as soon as the connection comes back.
  useEffect(() => {
    const timer = window.setInterval(() => void save(), AUTOSAVE_INTERVAL_MILLISECONDS);
    return () => window.clearInterval(timer);
  }, [save]);
  useEffect(() => {
    if (isOnline) void save();
  }, [isOnline, save]);

  // Offline with unsaved words: the status says they are kept on this device.
  const shownState: SaveState = !isOnline && state.kind === 'unsaved' ? { kind: 'offline' } : state;
  /** True when the server has everything on screen: no changes waiting, no conflict, no save
   *  in flight. Publishing (S1-E3-03) asks this after saveNow(), so it publishes what was saved. */
  const isAllSaved = useCallback(
    () => !refs.hasChanges.current && !refs.isStopped.current && !refs.isSaving.current,
    // The refs never change identity.
    [],
  );

  /** The draft_version the text on screen is based on, for History's restore (NEWLOOK-7b). */
  const readVersion = useCallback(
    () => refs.version.current,
    // The refs never change identity.
    [],
  );

  return { state: shownState, markChanged, saveNow: save, isAllSaved, readVersion, ...exits };
}
