/**
 * LandingWriteSketch: the editor made small, in the Write band of "Everything a story needs"
 * (NEWLOOK-3b; board A02: "Write holds the real editor made small (Prose, Poem, Play, Aa, a
 * chapter title, the story text and a word count), with nothing pre-written; Keep it: join free
 * saves nothing until the visitor joins").
 *
 * The title and story fields take typing and the word count follows it; nothing is saved or sent
 * anywhere. The toolbar is the editor's picture, drawn as words and line icons a screen reader
 * skips, because its buttons would do nothing here. The one action is the link to join.
 * Who uses it: LandingStoryParts. What it calls: countSketchWords.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

import { countSketchWords } from '../../lib/sketchWords';

/** The editor's toolbar as a picture: the three kinds, then the Aa button. */
function SketchToolbar() {
  const { t } = useTranslation();
  const kinds = ['prose', 'poem', 'play'] as const;
  return (
    <div
      aria-hidden="true"
      className="flex flex-wrap items-center gap-2 border-b border-hairline bg-paper px-4 py-2"
    >
      <span className="flex overflow-hidden rounded-field border border-control-border">
        {kinds.map((kind, position) => (
          <span
            key={kind}
            className={`px-3 py-2 type-meta font-semibold ${
              position === 0 ? 'bg-chip-on text-chip-on-text' : 'text-ink-heading'
            }`}
          >
            {t(`website.landing.sketch.${kind}`)}
          </span>
        ))}
      </span>
      <span className="ml-auto px-3 type-label text-ink-heading">Aa</span>
    </div>
  );
}

/**
 * Renders the small editor.
 *
 * @param props.button - the join link's words, from the CMS
 * @returns the editor
 */
export function LandingWriteSketch({ button }: { button: string }) {
  const { t } = useTranslation();
  const [title, setTitle] = useState('');
  const [text, setText] = useState('');
  const words = countSketchWords(text);
  return (
    <div className="flex min-w-0 flex-col overflow-hidden rounded-card border border-hairline bg-story-paper text-ink">
      <SketchToolbar />
      <div className="flex flex-col gap-3 px-6 py-6 lg:px-8">
        <label htmlFor="landing-sketch-title" className="sr-only">
          {t('website.landing.sketch.titleLabel')}
        </label>
        <input
          id="landing-sketch-title"
          value={title}
          onChange={(event) => setTitle(event.target.value)}
          placeholder={t('website.landing.sketch.titlePlaceholder')}
          className="w-full border-0 bg-transparent p-0 font-story type-heading text-ink-heading placeholder:text-ink-muted"
        />
        <label htmlFor="landing-sketch-text" className="sr-only">
          {t('website.landing.sketch.textLabel')}
        </label>
        <textarea
          id="landing-sketch-text"
          value={text}
          rows={6}
          onChange={(event) => setText(event.target.value)}
          placeholder={t('website.landing.sketch.textPlaceholder')}
          className="w-full resize-none border-0 bg-transparent p-0 font-story type-reading text-ink placeholder:text-ink-muted"
        />
      </div>
      <div className="flex flex-wrap items-center gap-3 border-t border-hairline bg-paper px-4 py-3 lg:pl-8">
        <p className="m-0 flex-1 type-meta text-ink-muted" aria-live="polite">
          {t('website.landing.sketch.words', { count: words })}
        </p>
        <Link to="/sign-up" className={buttonClassName()}>
          {button}
        </Link>
      </div>
    </div>
  );
}
