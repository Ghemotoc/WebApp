/**
 * ShowcaseClassSpace: a private class space as the teacher sees it, drawn small for the Classes
 * page's hero (bundle LANDING-CTA; board A10g, kit `.pasg`, `.plist`): the class's name and its
 * privacy line, the task with its due date, the pupils' hand-ins as label and value rows with a
 * fine line between them (definition of done, design rules) and the points left this week.
 * Every word comes from the hero's showcase_* fields; the pupils' names are pen names from the
 * copy, never real people.
 * Who shows it: LandingShowcase. What it calls: showcaseLinesOf.
 */
import { showcaseLinesOf, type ShowcaseWords } from '../../lib/showcaseLines';

/**
 * Renders the class space drawing.
 *
 * @param props.words - the picture's words
 * @returns the drawing
 */
export function ShowcaseClassSpace({ words }: { words: ShowcaseWords }) {
  const pupils = showcaseLinesOf(words.lines);
  return (
    <div className="flex flex-col gap-3 bg-surface-inner p-6">
      {/* Step 1: the class and who can see it. */}
      <div className="flex flex-wrap items-center gap-2 border-b border-hairline pb-3">
        <span className="min-w-0 flex-1 type-label text-ink-heading wrap-anywhere">
          {words.label}
        </span>
        {words.status !== '' && <span className="type-meta text-ink-muted">{words.status}</span>}
      </div>
      {/* Step 2: the task and when it is due (the due line in the link colour, as the board
          draws a deadline; only a deadline takes a colour, CALM-2). */}
      <div className="flex flex-col gap-1 rounded-field bg-tint px-4 py-3">
        {words.title !== '' && (
          <span className="type-card-title text-ink-heading wrap-anywhere">{words.title}</span>
        )}
        {words.text !== '' && (
          <span className="type-meta font-semibold text-link wrap-anywhere">{words.text}</span>
        )}
      </div>
      {/* Step 3: each pupil's hand-in as a row: the pen name, then the state. */}
      <dl className="m-0 flex flex-col">
        {pupils.map((pupil, position) => (
          <div
            key={`${String(position)}-${pupil.name}`}
            className="flex flex-wrap justify-between gap-2 border-b border-hairline py-2"
          >
            <dt className="type-label text-ink-heading">{pupil.name}</dt>
            <dd className="m-0 type-meta text-ink-muted">{pupil.words}</dd>
          </div>
        ))}
      </dl>
      {words.meta !== '' && <p className="m-0 type-meta text-ink-muted">{words.meta}</p>}
    </div>
  );
}
