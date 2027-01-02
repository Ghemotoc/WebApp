/**
 * HeadlineLines: the two lines of the home page headline, the first in the heading colour and the
 * second in the look's accent (bundle LOGO-2; Robert, 11 Nov 2026: asked to drop the underline and
 * colour the two lines like the main company website: one line Revolver, one line violet).
 *
 * Since the new look (NEWLOOK-3b; board A02, approved by Robert 4 Dec 2026, 19:39 UTC) that is
 * Revolver (#2A0E33, --heading) then raspberry (#CA064B, the link colour; #FF6B9A at night), in
 * place of the website's violet of LOGO-2. The gold underline under one chosen word (S1-E11-06) is gone; the
 * stored "underlined word" stays in older page versions but nothing draws it.
 * The raspberry line is italic (S1-E20-29, `headline-accent` in src/styles/index.css).
 * The two lines are blocks with a space between, so the heading reads as one sentence.
 * Since canvas Version 57 (Robert, 11 Dec 2026, 17:18 UTC: "Read more. Write more. Talk about
 * it.") each sentence of the first line takes its own line, so the hero shows "Read more." /
 * "Write more." / "Talk about it." with the last in raspberry. A first line of one sentence draws
 * as before.
 * Who uses it: LandingHero and the editor's HeroPreview. It calls sentencesOf() (src/lib/sentences.ts).
 */
import { sentencesOf } from '@/lib/sentences';

/** What the headline needs. */
interface HeadlineLinesProps {
  first: string;
  second: string;
}

/**
 * Renders the two lines, to sit inside the caller's heading element.
 *
 * The heading element itself takes `headline-with-accent`, for the room between the lines.
 *
 * @param first - the first line, already with the product name filled in
 * @param second - the second line, already with the product name filled in
 * @returns the two lines
 */
export function HeadlineLines({ first, second }: HeadlineLinesProps) {
  return (
    <>
      {sentencesOf(first).map((sentence) => (
        <span key={sentence.key}>
          <span className="block text-ink-heading">{sentence.text}</span>{' '}
        </span>
      ))}
      <span className="block headline-accent" data-headline-line="second">
        {second}
      </span>
    </>
  );
}
