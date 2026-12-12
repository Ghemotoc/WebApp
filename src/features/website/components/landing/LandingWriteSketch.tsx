/**
 * LandingWriteSketch: the editor made small, in the Write band of "Everything a story needs"
 * (NEWLOOK-3b; board A02: "Write holds the real editor made small (Prose, Poem, Play, Aa, a
 * chapter title, the story text and a word count), with nothing pre-written; Keep it: join free
 * saves nothing until the visitor joins").
 *
 * Every part works, so a visitor can try the editor before joining (BUGS, Robert, 12 Dec 2026:
 * "You cannot press on the double A's. You cannot change between poem and play."):
 * - Prose, Poem and Play are a real radio group (CompactSegments, the editor's own track). The
 *   pick changes the story field's prompt, so the visitor sees how each layout starts.
 * - Aa is a real menu button (MenuButton) with Small, Medium and Large; the pick sets the story
 *   field's text size, as the reader's Text size does (an inline font size, never a size class).
 * - The title and story fields take typing and the word count follows it.
 * Nothing is saved or sent anywhere. The one action is the link to join.
 * Who uses it: LandingStoryParts. What it calls: CompactSegments, MenuButton, countSketchWords.
 */
import { useState, type CSSProperties } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CompactSegments } from '@/components/ui/CompactSegments';
import { MenuButton } from '@/components/ui/MenuButton';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { countSketchWords } from '../../lib/sketchWords';

/** The three layouts, in the editor's order (board D05). */
const sketchKinds = ['prose', 'poem', 'play'] as const;
type SketchKind = (typeof sketchKinds)[number];

/** The three text sizes the Aa menu offers. */
const sketchSizes = ['small', 'medium', 'large'] as const;
type SketchSize = (typeof sketchSizes)[number];

/**
 * The story field's text size for each pick. Medium is left to `type-reading` (20/34, 17/28 on
 * phones), so it matches the real editor; Small and Large step one size down and up from it.
 */
const sizeStyles: Record<SketchSize, CSSProperties | undefined> = {
  small: { fontSize: '17px', lineHeight: '28px' },
  medium: undefined,
  large: { fontSize: '24px', lineHeight: '38px' },
};

/** The story field's prompt for each layout: a poem starts line by line, a play with a name. */
const placeholderKeys: Record<SketchKind, string> = {
  prose: 'website.landing.sketch.textPlaceholder',
  poem: 'website.landing.sketch.poemPlaceholder',
  play: 'website.landing.sketch.playPlaceholder',
};

/** What the toolbar needs: the current picks and their changes. */
interface SketchToolbarProps {
  kind: SketchKind;
  onKindChange: (kind: SketchKind) => void;
  size: SketchSize;
  onSizeChange: (size: SketchSize) => void;
}

/** The editor's toolbar: the three layouts, then the Aa menu at the right. */
function SketchToolbar({ kind, onKindChange, size, onSizeChange }: SketchToolbarProps) {
  const { t } = useTranslation();
  return (
    <div className="flex flex-wrap items-center gap-2 border-b border-hairline bg-paper px-4 py-2">
      <CompactSegments<SketchKind>
        legend={t('website.landing.sketch.layoutLabel')}
        name="landing-sketch-layout"
        options={sketchKinds.map((value) => ({
          value,
          label: t(`website.landing.sketch.${value}`),
        }))}
        value={kind}
        onChange={onKindChange}
      />
      <div className="ml-auto">
        {/* "Aa" is a picture of the action; the button's name is "Text size" (WCAG 2.5.3 is met
            because the visible letters are not words). */}
        <MenuButton
          label={t('website.landing.sketch.textSize')}
          isLabelTheButtonName
          align="end"
          triggerClassName="inline-flex min-h-11 items-center rounded-field px-3 type-label text-ink-heading hover:bg-tint"
          items={sketchSizes.map((value) => ({
            key: value,
            label: t(`website.landing.sketch.sizes.${value}`),
            isChecked: value === size,
            onSelect: () => onSizeChange(value),
          }))}
        >
          <span aria-hidden="true">Aa</span>
        </MenuButton>
      </div>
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
  const [kind, setKind] = useState<SketchKind>('prose');
  const [size, setSize] = useState<SketchSize>('medium');
  const words = countSketchWords(text);
  return (
    <div className="flex min-w-0 flex-col overflow-hidden rounded-card border border-hairline bg-story-paper text-ink">
      <SketchToolbar kind={kind} onKindChange={setKind} size={size} onSizeChange={setSize} />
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
          placeholder={t(placeholderKeys[kind])}
          data-layout={kind}
          style={sizeStyles[size]}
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
