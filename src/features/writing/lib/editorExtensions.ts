/**
 * The TipTap extensions the chapter editor runs (story S1-E3-02a; ADR 0005).
 *
 * Only the allowed formatting exists in the editor, so nothing else can be typed or pasted in:
 * paragraphs, headings 2 and 3, bold, italic, quote, bullet and numbered lists, the scene
 * break, links (http, https, mailto; never opened by a click inside the editor) and chapter
 * pictures (S1-E3-09, chapterPictureNode.ts) and music and video cards (S1-E3-10,
 * chapterEmbedNode.ts), footnotes (BOOKS-D05b, chapterFootnoteNode.ts), poem mode (MUST-2, poemMode.ts), which keeps a poem's lines,
 * and the play's speeches and directions with play mode (LAYOUTS-2, playNodes.ts, playMode.ts). Code, strike-through and underline are switched off because the stored Markdown subset has no
 * place for them (CLAUDE.md rule 8).
 * Bold and italic come from chapterEmphasis.ts, so a sum's asterisks stay (S1-E3-22).
 * Keyboard shortcuts follow board 4.3: Bold Ctrl+B and Italic Ctrl+I (TipTap's own), Heading
 * Ctrl+Alt+2, Quote Ctrl+Shift+9, List Ctrl+Shift+8, Link Ctrl+K, Scene break Ctrl+Enter, and
 * Footnote Ctrl+Alt+F (board D13, in chapterFootnoteNode.ts).
 * Who uses it: useChapterEditor (src/features/writing/hooks/).
 */
import { Extension } from '@tiptap/core';
import StarterKit from '@tiptap/starter-kit';

import { isAllowedLink } from './chapterMarkdown';
import { ChapterBold, ChapterItalic } from './chapterEmphasis';
import { ChapterEmbedNode } from './chapterEmbedNode';
import { ChapterFootnoteNode } from './chapterFootnoteNode';
import { ChapterPictureNode } from './chapterPictureNode';
import { playNodes } from './playNodes';
import { PlayMode } from './playMode';
import { PlaySoundNode } from './playSounds';
import { ScriptMode } from './scriptMode';
import { ScriptLineNode } from './scriptNodes';
import { PoemMode } from './poemMode';
import { SongMode } from './songMode';
import { SongPartNode } from './songParts';

/** What the shortcut extension needs from the screen: a way to open the link dialog. */
export interface ChapterShortcutOptions {
  openLinkDialog: () => void;
}

/**
 * The board's shortcuts that TipTap doesn't ship by default.
 */
const ChapterShortcuts = Extension.create<ChapterShortcutOptions>({
  name: 'chapterShortcuts',
  addOptions() {
    return { openLinkDialog: () => undefined };
  },
  addKeyboardShortcuts() {
    return {
      'Mod-Shift-9': () => this.editor.commands.toggleBlockquote(),
      'Mod-Enter': () => this.editor.commands.setHorizontalRule(),
      'Mod-k': () => {
        this.options.openLinkDialog();
        return true;
      },
    };
  },
});

/**
 * Builds the extension list.
 *
 * @param options - the link dialog opener
 * @returns the extensions, in the order TipTap wants them
 */
export function chapterEditorExtensions(options: ChapterShortcutOptions) {
  return [
    StarterKit.configure({
      heading: { levels: [2, 3] },
      code: false,
      codeBlock: false,
      strike: false,
      // Ours, below: the shipped ones turn "7 * 8 * 9" into italics (S1-E3-22).
      bold: false,
      italic: false,
      underline: false,
      link: {
        openOnClick: false,
        autolink: true,
        defaultProtocol: 'https',
        protocols: ['http', 'https', 'mailto'],
        // The same rule as the converters and the server: never javascript: or data:.
        isAllowedUri: (url) => isAllowedLink(url),
        // Links in stored text get these when displayed (rule 8); the editor keeps them too.
        HTMLAttributes: { rel: 'nofollow ugc noopener', target: '_blank' },
      },
    }),
    ChapterBold,
    ChapterItalic,
    ChapterShortcuts.configure(options),
    // Pictures (S1-E3-09): only through Insert › Picture, never pasted.
    ChapterPictureNode,
    ChapterEmbedNode,
    // Footnotes (BOOKS-D05b): only through the toolbar's fn button or Ctrl+Alt+F, never pasted.
    ChapterFootnoteNode,
    // Poem mode (MUST-2): idle until the chapter is switched to a poem.
    PoemMode,
    // A song's names over its stanzas (S1-E3-27): only in a poem.
    SongPartNode,
    SongMode,
    // The play's blocks and play mode (LAYOUTS-2): idle until the chapter is a play.
    ...playNodes,
    // An audio drama's Sound and Music lines (S1-E3-26): only in a play.
    PlaySoundNode,
    PlayMode,
    // The film script's lines and script mode (S1-E3-25): idle until the chapter is a script.
    ScriptLineNode,
    ScriptMode,
  ];
}
