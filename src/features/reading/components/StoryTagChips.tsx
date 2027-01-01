/**
 * StoryTagChips: "Tags" on the story page (S1-E5-01; redrawn to board B01 in NEWLOOK-5a, kit
 * `.tagrow .tag`): each tag as a 32 px box in the box fill, "#mystery", a link to the page of
 * stories with that tag. A story started from a writing prompt carries the prompt's tag first
 * (S1-E11-105): a link to the prompt's own page (S1-E11-129), or for a weekly or campaign
 * prompt to the page with the earlier ones, open on it, for members and visitors alike (S1-E11-107).
 * Who shows it: StoryPage, first in the row under the columns. What it calls: useTagCatalogue for
 * the tag's name in the interface language (CMS-1e); the link keeps the stored name, which the
 * tag page finds in any language.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { listAddress, plainList } from '@/features/discovery/lib/listAddresses';
import { useTagCatalogue } from '@/features/tags/hooks/useTagCatalogue';
import { earlierPromptsPath, onePromptPath } from '@/lib/promptLibrary';
import { promptTagName, type StoryPrompt } from '@/lib/promptTagName';

/** The look of every box in the row, link or not. */
const tagBoxClasses =
  'inline-flex h-8 items-center rounded-field bg-surface px-3 type-meta font-semibold whitespace-nowrap text-ink no-underline';

/**
 * Where a prompt's tag leads.
 *
 * @param prompt - the prompt
 * @returns the page of a library prompt, or a weekly or campaign prompt's place among the earlier ones
 */
function promptAddressOf(prompt: StoryPrompt): string {
  return prompt.address === null
    ? `${earlierPromptsPath}#${prompt.promptId}`
    : onePromptPath(prompt.address);
}

/**
 * The tag of the prompt the story was started from.
 *
 * @param props.prompt - the prompt
 * @returns its short name, or its kind when it has none
 */
function PromptTag({ prompt }: { prompt: StoryPrompt }) {
  const { t, i18n } = useTranslation('reading');
  const kindName =
    prompt.kind === 'weekly' ? t('storyPage.weeklyPrompt') : t('storyPage.campaignPrompt');
  const tag = promptTagName(prompt.names, i18n.language) ?? {
    name: kindName,
    language: i18n.language,
  };
  return (
    <Link
      to={promptAddressOf(prompt)}
      aria-label={t('storyPage.promptTagLabel', { name: tag.name })}
      className={`${tagBoxClasses} hover:underline`}
    >
      <span lang={tag.language}>{tag.name}</span>
    </Link>
  );
}

/**
 * Renders the section.
 *
 * @param props.tags - the story's tags, as the writer typed them
 * @param props.prompt - the writing prompt it was started from, or null
 * @returns the section, or nothing when the story has no tags and no prompt
 */
export function StoryTagChips({ tags, prompt }: { tags: string[]; prompt: StoryPrompt | null }) {
  const { t } = useTranslation('reading');
  const { showTag } = useTagCatalogue();
  if (tags.length === 0 && prompt === null) return null;
  return (
    <section aria-labelledby="story-tags-heading" className="grid content-start gap-4">
      <h2 id="story-tags-heading" className="m-0 type-heading text-ink-heading">
        {t('storyPage.tags')}
      </h2>
      <ul aria-label={t('storyPage.tags')} className="m-0 flex list-none flex-wrap gap-2 p-0">
        {prompt !== null && (
          <li>
            <PromptTag prompt={prompt} />
          </li>
        )}
        {tags.map((tag) => (
          <li key={tag}>
            <Link
              to={listAddress(plainList('tag', tag))}
              className={`${tagBoxClasses} hover:underline`}
            >
              {t('storyPage.tagLink', { tag: showTag(tag) })}
            </Link>
          </li>
        ))}
      </ul>
    </section>
  );
}
