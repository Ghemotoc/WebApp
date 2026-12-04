/**
 * EditorSection: one folding group of fields in a staff editor, such as a page's hero or its
 * questions (story S1-E11-49, STAFF-7; staff redesign approved by Robert, 27 Nov 2026).
 *
 * It is the record pages' FoldingSection (S1-E11-48) with its own open state: every section
 * starts open, so nothing is hidden the first time an editor opens, and an editor can fold away
 * what they are not working on. A section that holds a field the server refused opens by itself,
 * so "Publish" can put the focus on that field (criterion 5).
 * Who uses it: HomePageEditor first; the other editors move onto it in S1-E11-55. What it calls:
 * FoldingSection.
 */
import { useState, type ReactNode } from 'react';

import { FoldingSection } from '../record/FoldingSection';

/** What a section needs. */
interface EditorSectionProps {
  /** The section's name ("Hero"). */
  title: string;
  /** One line shown while it is folded ("Headline: Write the story only you can tell"). */
  summary?: string;
  /** True while a field inside it has a problem; the section then stays open. */
  hasProblem?: boolean;
  children: ReactNode;
}

/**
 * Renders the section, open until the editor folds it.
 *
 * @returns the folding section
 */
export function EditorSection({
  title,
  summary,
  hasProblem = false,
  children,
}: EditorSectionProps) {
  // Step 1: open by default; the heading button folds and unfolds it.
  const [isOpen, setIsOpen] = useState(true);
  // Step 2: a refused field keeps its section open, so the field can take the focus.
  const isShown = isOpen || hasProblem;
  return (
    <FoldingSection
      title={title}
      summary={summary}
      isOpen={isShown}
      onToggle={() => setIsOpen(!isShown)}
    >
      {children}
    </FoldingSection>
  );
}
