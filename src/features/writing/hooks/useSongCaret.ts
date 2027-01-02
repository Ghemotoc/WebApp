/**
 * useSongCaret: what the bar and the "This poem" box need to know about a song (S1-E3-27; board
 * D34): whether the poem is one, and which part the stanza with the caret is.
 *
 * A poem is a song when the story's genre is Song lyrics or a stanza has a name already, so an
 * older song keeps its buttons after the genre changes.
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: songMode.ts and songParts.ts.
 */
import type { Editor } from '@tiptap/react';
import { useEffect, useState } from 'react';

import { songPartKindOf, type SongPartKind } from '@/lib/layout-words';

import { isSongChapter } from '../lib/songMode';
import { currentSongPart } from '../lib/songParts';

/** The song's state after the latest change. */
export interface SongCaret {
  isSong: boolean;
  /** The pressed button: the part of the stanza with the caret; null for none or another name. */
  kind: SongPartKind | null;
}

/** The state while the chapter isn't a poem. */
const notASong: SongCaret = { isSong: false, kind: null };

/** Reads the state from the editor as it is now. */
function readCaret(editor: Editor): SongCaret {
  const part = currentSongPart(editor.state);
  return {
    isSong: isSongChapter(editor),
    kind: part === null ? null : songPartKindOf(part.name),
  };
}

/**
 * Follows the caret in a song.
 *
 * @param editor - the chapter editor (null until TipTap is ready)
 * @param isPoem - true when the chapter's layout is Poem
 * @returns the state, refreshed after every change
 */
export function useSongCaret(editor: Editor | null, isPoem: boolean): SongCaret {
  const [caret, setCaret] = useState<SongCaret>(notASong);
  useEffect(() => {
    if (editor === null || !isPoem) {
      setCaret(notASong);
      return;
    }
    const follow = () => setCaret(readCaret(editor));
    follow();
    editor.on('transaction', follow);
    return () => {
      editor.off('transaction', follow);
    };
  }, [editor, isPoem]);
  return caret;
}
