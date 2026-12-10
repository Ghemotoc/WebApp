/**
 * SpaceCount: the number beside a list's heading on the Spaces page ("More spaces 34", kit
 * `.count-l`; NEWLOOK-9b, board F06).
 *
 * Who uses it: SpacesJoinedSection and SpacesMoreSection. It calls nothing.
 */
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * Renders the number in the meta type, after the heading's words.
 *
 * @param props.count - how many spaces the list holds in all
 * @returns the number
 */
export function SpaceCount({ count }: { count: number }) {
  const { i18n } = useSpacesTranslation();
  return (
    <span className="ml-3 type-meta">{new Intl.NumberFormat(i18n.language).format(count)}</span>
  );
}
