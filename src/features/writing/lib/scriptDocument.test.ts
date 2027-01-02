/**
 * Tests for the film script's document helpers (S1-E3-25): stored Markdown to script lines and
 * back, typed and pasted lines, and the footer's counts.
 */
import { describe, expect, it } from 'vitest';

import { editorDocumentToMarkdown, markdownToEditorDocument } from './chapterMarkdown';
import {
  autoKindOf,
  countScriptLines,
  fromScriptDocument,
  pastedKindOf,
  toScriptDocument,
} from './scriptDocument';

const stored = [
  '### INT. Kitchen - night',
  'Mara puts the kettle on.',
  '**Mara**',
  '> (quietly)',
  '> You came back.',
  '## CUT TO:',
].join('\n\n');

/** The kinds of the script's lines, in order. */
function kindsOf(markdown: string) {
  const script = toScriptDocument(markdownToEditorDocument(markdown));
  return (script.content ?? []).map((node) => node.attrs?.kind);
}

describe('a stored script', () => {
  it('opens as the six kinds of line', () => {
    expect(kindsOf(stored)).toEqual([
      'scene',
      'action',
      'character',
      'bracket',
      'dialogue',
      'transition',
    ]);
  });

  it('is saved as the same text, with the words as typed', () => {
    const script = toScriptDocument(markdownToEditorDocument(stored));
    expect(editorDocumentToMarkdown(script)).toBe(stored);
    expect(editorDocumentToMarkdown(fromScriptDocument(script))).toBe(stored);
  });

  it('counts the scenes and the lines of dialogue', () => {
    const script = toScriptDocument(markdownToEditorDocument(stored));
    expect(countScriptLines(script)).toEqual({ scenes: 1, lines: 1 });
  });
});

describe('typing and pasting a script', () => {
  it('makes a scene from INT. or EXT. and a transition from TO:', () => {
    expect(autoKindOf('int. the lift')).toBe('scene');
    expect(autoKindOf('EXT. STREET')).toBe('scene');
    expect(autoKindOf('SMASH CUT TO:')).toBe('transition');
    expect(autoKindOf('He walks to: the door')).toBeNull();
  });

  it('reads a short line in capitals as a name and what follows it as speech', () => {
    expect(pastedKindOf('MARA', 'action')).toBe('character');
    expect(pastedKindOf('(quietly)', 'character')).toBe('bracket');
    expect(pastedKindOf('You came back.', 'bracket')).toBe('dialogue');
    expect(pastedKindOf('THE END.', 'action')).toBe('action');
  });
});
