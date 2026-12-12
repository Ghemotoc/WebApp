/**
 * ShowcaseBubble: one person's line inside a product picture, as the kit's `.pcm` draws it
 * (bundle LANDING-CTA; boards A10d and A10f): the name in the label weight, then the words, in an
 * Isabelline bubble. A highlighted line (the writer answering in a thread) sits on the right in
 * the raspberry fill with white words, the way the board marks the writer's own reply.
 * Who shows it: ShowcaseEditor and ShowcaseForum. What it calls: nothing.
 */
import { cn } from '@/lib/utils';

import type { ShowcaseLine } from '../../lib/showcaseLines';

/**
 * Renders one line as a bubble.
 *
 * @param props.line - the name, the words and whether it is the highlighted one
 * @returns the bubble
 */
export function ShowcaseBubble({ line }: { line: ShowcaseLine }) {
  return (
    <p
      className={cn(
        'm-0 max-w-[85%] rounded-field px-4 py-2 type-body wrap-anywhere',
        line.isHighlighted ? 'self-end bg-plum-to text-on-plum' : 'self-start bg-surface text-ink',
      )}
    >
      {line.name !== '' && <b className="font-semibold">{line.name} </b>}
      {line.words}
    </p>
  );
}
