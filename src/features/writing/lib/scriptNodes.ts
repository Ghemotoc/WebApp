/**
 * The film script layout's block in the chapter editor (S1-E3-25): one node, `scriptLine`, with a
 * `kind` (scene, action, character, bracket, dialogue or transition). The stylesheet draws each
 * kind (src/styles/index.css, "the script layout"); the stored text is ordinary Markdown
 * (scriptDocument.ts turns these lines into it and back). Capitals come from the style only.
 * Who uses it: editorExtensions.ts. The keys and the paste rules are in scriptMode.ts.
 */
import { Node } from '@tiptap/core';

import { SCRIPT_KINDS, type ScriptKind } from '@/lib/chapter-script-blocks';

import { SCRIPT_LINE_NODE } from './scriptDocument';

/** True for one of the six kinds. */
function isScriptKind(value: string | null): value is ScriptKind {
  return SCRIPT_KINDS.some((kind) => kind === value);
}

/** One line of a script: inline content like a paragraph's. */
export const ScriptLineNode = Node.create({
  name: SCRIPT_LINE_NODE,
  group: 'block',
  content: 'inline*',
  defining: true,
  addAttributes() {
    return {
      kind: {
        default: 'action',
        parseHTML: (element) => {
          const kind = element.getAttribute('data-script');
          return isScriptKind(kind) ? kind : 'action';
        },
        renderHTML: ({ kind }) => ({ 'data-script': String(kind) }),
      },
    };
  },
  parseHTML() {
    // Ahead of the paragraph's own "p" rule (priority 50).
    return [{ tag: 'p[data-script]', priority: 60 }];
  },
  renderHTML({ node, HTMLAttributes }) {
    return [
      'p',
      { ...HTMLAttributes, class: `tmc-script-line tmc-script-${String(node.attrs.kind)}` },
      0,
    ];
  },
});
