/**
 * HeadlineLines: the two lines of the home page headline, the first in the heading colour and the
 * second in the look's accent (bundle LOGO-2; Robert, 11 Nov 2026: asked to drop the underline and
 * colour the two lines like the main company website: one line Revolver, one line violet).
 *
 * Since the new look (NEWLOOK-3b; board A02, approved by Robert 4 Dec 2026, 19:39 UTC) that is
 * Revolver (#2A0E33, --heading) then raspberry (#BA1650, the link colour; #FF6B9A at night), in
 * place of the website's violet of LOGO-2. The gold underline under one chosen word (S1-E11-06) is gone; the
 * stored "underlined word" stays in older page versions but nothing draws it.
 * The two lines are blocks with a space between, so the heading reads as one sentence.
 * Who uses it: LandingHero and the editor's HeroPreview. It calls nothing.
 */

/** What the headline needs. */
interface HeadlineLinesProps {
  first: string;
  second: string;
}

/**
 * Renders the two lines, to sit inside the caller's heading element.
 *
 * @param first - the first line, already with the product name filled in
 * @param second - the second line, already with the product name filled in
 * @returns the two lines
 */
export function HeadlineLines({ first, second }: HeadlineLinesProps) {
  return (
    <>
      <span className="block text-ink-heading">{first}</span>{' '}
      <span className="block text-link" data-headline-line="second">
        {second}
      </span>
    </>
  );
}
