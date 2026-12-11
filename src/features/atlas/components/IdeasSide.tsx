/**
 * IdeasSide: the Ideas page's right-hand column (board E31, NEWLOOK-8b).
 *
 * Two boxes, as the board draws them: "By kind", a white box counting every note by its kind
 * (the kit's .lbox with a .kcount list, a hairline between rows), and the sky "Where notes show"
 * box, which says that a note naming a character or an entry with [[their name]] also shows on
 * that page under Mentioned in (CharacterMentionsList).
 * Who uses it: IdeasPage, through AtlasFrame's aside. What it calls: nothing; the notes come as
 * a prop.
 */
import { ideaKinds, type StoryIdea } from '../api/ideas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the column.
 *
 * @param props.items - every note of the story, open and done
 * @returns the By kind box and the Where notes show box
 */
export function IdeasSide({ items }: { items: StoryIdea[] }) {
  const { t } = useAtlasTranslation();
  return (
    <>
      <section
        aria-labelledby="atlas-ideas-by-kind"
        className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-editor-paper p-6"
      >
        <h2
          id="atlas-ideas-by-kind"
          className="m-0 font-heading type-subheading font-semibold text-ink-heading"
        >
          {t('ideas.byKind.heading')}
        </h2>
        <ul className="m-0 flex list-none flex-col p-0">
          {ideaKinds.map((kind) => (
            <li
              key={kind}
              className="flex justify-between gap-3 border-b border-hairline py-2 type-body text-ink last:border-b-0"
            >
              {t(`ideas.byKind.${kind}`)}
              <b className="font-semibold text-ink-heading">
                {items.filter((item) => item.kind === kind).length}
              </b>
            </li>
          ))}
        </ul>
      </section>
      <section
        aria-labelledby="atlas-ideas-where"
        className="flex min-w-0 flex-col gap-2 rounded-card bg-card-sky p-5 text-on-card"
      >
        <h2 id="atlas-ideas-where" className="m-0 eyebrow-type text-on-card">
          {t('ideas.whereNotesShow.heading')}
        </h2>
        <p className="m-0 type-body">{t('ideas.whereNotesShow.body')}</p>
      </section>
    </>
  );
}
