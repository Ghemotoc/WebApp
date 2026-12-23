/**
 * ChapterPictureNodeView: a picture inside the chapter editor (story S1-E3-09; board 4.3,
 * "Inserted picture").
 *
 * It draws the frame (a soft paper card with a 1 px border and 16 px padding) around
 * ChapterPictureCard, and keeps what the writer changes in the text's own block.
 * Who uses it: the chapterPicture node (lib/chapterPictureNode.ts) through TipTap's React node
 * views. What it calls: ChapterPictureCard.
 */
import { NodeViewWrapper, type NodeViewProps } from '@tiptap/react';

import { useEditorTranslation } from '../registerEditorTranslations';

import { ChapterPictureCard } from './ChapterPictureCard';

/**
 * Renders the picture block.
 *
 * @returns the card, which the writer can't type into (only its field and button take input)
 */
export function ChapterPictureNodeView({ node, updateAttributes, deleteNode }: NodeViewProps) {
  const { t } = useEditorTranslation();
  return (
    <NodeViewWrapper
      as="figure"
      contentEditable={false}
      aria-label={t('picture.label')}
      className="my-6 flex flex-col gap-4 rounded-card border border-border bg-paper p-4 type-body leading-normal"
    >
      <ChapterPictureCard
        pictureId={String(node.attrs.pictureId ?? '')}
        alt={String(node.attrs.alt ?? '')}
        onAltChange={(alt) => updateAttributes({ alt })}
        onReplaced={(pictureId) => updateAttributes({ pictureId })}
        onRemove={() => deleteNode()}
      />
    </NodeViewWrapper>
  );
}
