/**
 * Tests for TagInput (story S1-E3-22): a list with commas becomes one tag each, however it gets
 * into the field.
 */
import { fireEvent, screen } from '@testing-library/react';
import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';

import { useTagCatalogue } from '@/features/tags/hooks/useTagCatalogue';
import { renderWithProviders } from '@/test/renderWithProviders';

import { TagInput } from './TagInput';

vi.mock('@/features/tags/hooks/useTagCatalogue', () => ({ useTagCatalogue: vi.fn() }));

/** The field with a form around it that keeps the tags. */
function TagForm({ onTags }: { onTags: (tags: string[]) => void }) {
  const [tags, setTags] = useState<string[]>([]);
  return (
    <TagInput
      tags={tags}
      onChange={(next) => {
        setTags(next);
        onTags(next);
      }}
    />
  );
}

/** Draws the field and gives back the box to type in and what the form was told. */
function drawField() {
  vi.mocked(useTagCatalogue).mockReturnValue({
    showTag: (name: string) => name,
    isApproved: () => true,
    isLoaded: true,
    recommended: [],
  } as unknown as ReturnType<typeof useTagCatalogue>);
  const onTags = vi.fn();
  renderWithProviders(<TagForm onTags={onTags} />);
  return { field: screen.getByRole('textbox'), onTags };
}

describe('TagInput', () => {
  it('a pasted list longer than one tag may be becomes one tag for each name', () => {
    const { field, onTags } = drawField();
    fireEvent.paste(field, {
      clipboardData: { getData: () => 'smugglers, Adventure, a very long night by the sea, salt' },
    });
    expect(onTags).toHaveBeenLastCalledWith([
      'smugglers',
      'Adventure',
      'a very long night by the sea',
      'salt',
    ]);
  });

  it('a comma that comes without its key adds the tag and keeps the rest in the field', () => {
    const { field, onTags } = drawField();
    fireEvent.change(field, { target: { value: 'salt, sea, wi' } });
    expect(onTags).toHaveBeenLastCalledWith(['salt', 'sea']);
    expect(field).toHaveValue('wi');
  });
});
