/**
 * RenameField: a chapter's title as a field in its place (story S1-E3-31, board D25).
 *
 * Enter or leaving the field keeps the new title; Escape puts the old one back.
 * Who shows it: ReviewRow. What it calls: onKeep or onCancel.
 */
import { useEffect, useRef, useState } from 'react';

import { TitleLimitLine } from '@/components/ui/TitleLimitLine';
import { normaliseTypedText } from '@/lib/romanian-text';
import { useWritingLanguage } from '@/lib/writing-language';
import { MAXIMUM_CHAPTER_TITLE_LENGTH } from '@/schemas/chapter';

/** What the field needs. */
interface RenameFieldProps {
  /** The field's name for a screen reader. */
  label: string;
  title: string;
  /** Shown while the field is empty: what the chapter is called without a title. */
  placeholder: string;
  onKeep: (title: string) => void;
  onCancel: () => void;
}

/**
 * Renders the field, with the old title selected so typing replaces it.
 *
 * @returns the field and, once it is full, the line that says so
 */
export function RenameField({ label, title, placeholder, onKeep, onCancel }: RenameFieldProps) {
  const writingLanguage = useWritingLanguage();
  const [newTitle, setNewTitle] = useState(title);
  const inputRef = useRef<HTMLInputElement>(null);
  // Enter and Escape close the field, which then loses the focus: that must not count twice.
  const isClosed = useRef(false);
  const limitId = 'import-rename-limit';

  useEffect(() => inputRef.current?.select(), []);

  /** Closes the field once. */
  function close(finish: () => void) {
    if (isClosed.current) return;
    isClosed.current = true;
    finish();
  }

  return (
    <>
      <input
        ref={inputRef}
        type="text"
        {...writingLanguage}
        aria-label={label}
        aria-describedby={limitId}
        placeholder={placeholder}
        value={newTitle}
        maxLength={MAXIMUM_CHAPTER_TITLE_LENGTH}
        onChange={(event) => {
          normaliseTypedText(event.target);
          setNewTitle(event.target.value);
        }}
        onBlur={() => close(() => onKeep(newTitle))}
        onKeyDown={(event) => {
          // An Enter that only picks a word in a Japanese or Chinese keyboard isn't the end.
          if (event.nativeEvent.isComposing) return;
          if (event.key !== 'Enter' && event.key !== 'Escape') return;
          // The focus moves to "…", and the same Enter would press it and open its menu.
          event.preventDefault();
          close(event.key === 'Enter' ? () => onKeep(newTitle) : onCancel);
        }}
        className="field-box h-11 w-full px-4 font-body type-label font-semibold"
      />
      <TitleLimitLine id={limitId} value={newTitle} maximum={MAXIMUM_CHAPTER_TITLE_LENGTH} />
    </>
  );
}
