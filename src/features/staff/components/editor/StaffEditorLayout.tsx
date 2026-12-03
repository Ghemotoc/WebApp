/**
 * StaffEditorLayout and EditorColumns: the one shape of every staff editor page (story S1-E11-49
 * criterion 1, STAFF-7; staff redesign approved by Robert, 27 Nov 2026; staff canvas v12).
 *
 * StaffEditorLayout puts the market and language picker in a narrow column at the left and the
 * editor beside it. EditorColumns splits the editor itself: the folding sections of text in the
 * middle and the live preview at the right, which stays in view while the sections scroll. Staff
 * screens are drawn at desktop width only (Robert, 22 Nov 2026); on a narrower window the columns
 * stack in the same order: picker, text, preview.
 * Who uses it: WebsiteAdminPage (StaffEditorLayout) and HomePageEditor (EditorColumns) first; the
 * other editors move onto it in S1-E11-55. What it calls: nothing but the props.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

/** What the layout needs. */
interface StaffEditorLayoutProps {
  /** The market and language picker; left out for an editor with no market (interface text). */
  picker?: ReactNode;
  /** The editor. */
  children: ReactNode;
}

/**
 * Renders the picker column and the editor.
 *
 * @returns the two-column layout
 */
export function StaffEditorLayout({ picker, children }: StaffEditorLayoutProps) {
  // Without a picker the editor takes the whole width.
  if (picker === undefined) return <div className="flex min-w-0 flex-col gap-6">{children}</div>;
  return (
    <div
      data-editor-layout=""
      className="grid gap-6 lg:grid-cols-[220px_minmax(0,1fr)] lg:items-start"
    >
      <div className="lg:sticky lg:top-28">{picker}</div>
      <div className="flex min-w-0 flex-col gap-6">{children}</div>
    </div>
  );
}

/** What the columns need. */
interface EditorColumnsProps {
  /** The folding sections, the publish block under them. */
  children: ReactNode;
  /** The live preview. */
  preview: ReactNode;
}

/**
 * Renders the sections and the preview side by side.
 *
 * @returns the text and preview columns
 */
export function EditorColumns({ children, preview }: EditorColumnsProps) {
  const { t } = useTranslation('staff');
  return (
    <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_minmax(0,400px)] xl:items-start">
      <div className="flex min-w-0 flex-col gap-6">{children}</div>
      {/* The preview is a labelled region, so a screen reader can jump to it and back. */}
      <section aria-label={t('editor.previewLabel')} className="xl:sticky xl:top-28">
        {preview}
      </section>
    </div>
  );
}
