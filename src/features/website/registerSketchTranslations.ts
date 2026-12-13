/**
 * Adds the home page sketch's texts (the "sketch" namespace) to the translations when the small
 * editor on the home page's Write band first renders (SKETCH-TOOLS; moved out of the first
 * download in LINKCARDS-FIT, 13 Dec 2026).
 *
 * Why not with the rest: these words (the toolbar's nine tools, the picture and link rows, the
 * layout and size choices) used to sit in the common namespace, which every first page
 * downloads, the chapter reader included. With the toolbar added they took the reader's cold
 * download over its budget (e2e/reader-performance.spec.ts, scripts/check-bundle-size.ts). The
 * home page loads in its own files, so these texts now travel with it, both languages together.
 * Same pattern as the auth texts (src/features/auth/registerAuthTranslations.ts).
 * Who calls it: LandingWriteSketch, LandingSketchToolbar and LandingSketchRows, through
 * useSketchTranslation(); lib/sketchChoices.ts names keys in this namespace.
 */
import { createNamespaceTranslations } from '@/lib/namespace-translations';
import englishSketch from '@/locales/en/sketch.json';
import romanianSketch from '@/locales/ro/sketch.json';

const sketchTranslations = createNamespaceTranslations('sketch', romanianSketch, englishSketch);

/**
 * Registers the sketch texts once; calling it again does nothing.
 *
 * @param i18n - the app's translation instance (from useTranslation())
 */
export const registerSketchTranslations = sketchTranslations.register;

/**
 * useTranslation('sketch'), after making sure the sketch texts are registered.
 *
 * @returns what useTranslation('sketch') returns: t and the i18n instance
 */
export const useSketchTranslation = sketchTranslations.useNamespaceTranslation;
