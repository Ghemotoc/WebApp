/**
 * ForumSearchFilters: "Narrow it down", the box beside the forum search's results (board F02 of
 * the website new look, NEWLOOK-9b; story S1-E8-10: filter by forum and author; BOOKS-7: the
 * order).
 *
 * Board F02 (kit .lbox, .fset): an outlined box with three plain choices that apply at once,
 * without an Apply button: Forum (Any forum, then each forum, as radios), Author (a username) and
 * Sort (Best match, Newest first, Most replies, as radios). A radio opens the new search straight
 * away; the author applies when the reader presses Enter or leaves the field, so a search doesn't
 * run on every letter (docs/board-fixes.md). Each change is a new address, so Back undoes it.
 * Who shows it: ForumSearchPage. What it calls: useForumIndex, useSpaceList, the address helpers
 * and the router.
 */
import { useId, useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router';

import { choiceRowClassName } from '@/components/ui/choiceRowStyles';
import { TextInput } from '@/components/ui/TextInput';
import { useSpaceList } from '@/features/spaces/hooks/useSpaces';

import { forumSearchSorts, type ForumSearchQuery } from '../api/forumSearch';
import { useForumIndex } from '../hooks/useForumIndex';
import {
  forumRadioChoices,
  forumSearchAddress,
  forumSearchFromAddress,
  spaceFilterOptions,
} from '../lib/forumSearchAddress';
import { useForumsTranslation } from '../registerForumsTranslations';

/** How many spaces are read to name a space that is searched now. */
const listedSpaces = 50;

/** One choice of a radio group. */
interface RadioChoice {
  value: string;
  label: string;
}

/**
 * The radio picked now. A pick shows at once, before the new address arrives: the choice lives
 * in the address, and without this the radio would spring back until the navigation ends. A new
 * address (back button, shared link) wins again.
 *
 * @param chosen - the value the address holds
 * @returns the value to show and its setter
 */
function usePickedValue(chosen: string) {
  const [picked, setPicked] = useState({ value: chosen, from: chosen });
  // Step 1: the address changed since the last pick: follow it.
  if (picked.from !== chosen) setPicked({ value: chosen, from: chosen });
  return {
    value: picked.from === chosen ? picked.value : chosen,
    set: (value: string) => setPicked({ value, from: chosen }),
  };
}

/**
 * A group of radios with its legend (kit .fset): 20 px radios in the control colour, one under
 * the other, each row at least 32 px tall (CLAUDE.md rule 9).
 *
 * @returns the fieldset
 */
function RadioGroup({
  legend,
  name,
  choices,
  chosen,
  onPick,
}: {
  legend: string;
  name: string;
  choices: RadioChoice[];
  chosen: string;
  onPick: (value: string) => void;
}) {
  const picked = usePickedValue(chosen);
  return (
    <fieldset className="m-0 flex flex-col gap-1 border-0 p-0">
      <legend className="mb-2 p-0 type-label text-ink-heading">{legend}</legend>
      {choices.map((choice) => (
        <label key={choice.value} className={`${choiceRowClassName} font-normal`}>
          <input
            type="radio"
            name={name}
            value={choice.value}
            checked={picked.value === choice.value}
            onChange={() => {
              picked.set(choice.value);
              onPick(choice.value);
            }}
            className="size-5 shrink-0 cursor-pointer accent-(--link)"
          />
          {choice.label}
        </label>
      ))}
    </fieldset>
  );
}

/**
 * The forum choices: Any forum, the forums, and a space when one is searched now (FORUMS-2c).
 *
 * @param chosenSlug - the forum or space searched now, or null
 * @returns the choices
 */
function useForumChoices(chosenSlug: string | null): RadioChoice[] {
  const { t } = useForumsTranslation();
  const { entries } = useForumIndex();
  const { spaces } = useSpaceList(listedSpaces);
  const spaceChoices = (spaces ?? []).map((space) => ({
    forumSlug: space.forumSlug,
    name: space.name,
  }));
  // A space shows as a choice only while it is searched (opened from the space's own page).
  const chosenSpace = spaceFilterOptions(
    spaceChoices,
    (name) => t('search.spaceOption', { name }),
    chosenSlug,
  ).filter((choice) => choice.value === chosenSlug);
  return [...forumRadioChoices(entries ?? [], chosenSlug, t('search.allForums')), ...chosenSpace];
}

/**
 * The author field: applies on Enter or when the reader leaves it.
 *
 * @returns the small form
 */
function AuthorFilter({
  query,
  onApply,
}: {
  query: ForumSearchQuery;
  onApply: (author: string) => void;
}) {
  const { t } = useForumsTranslation();
  const id = useId();
  const [author, setAuthor] = useState(query.authorHandle ?? '');

  /** Runs the search with the author typed, unless it hasn't changed. */
  function apply() {
    if (author.trim() !== (query.authorHandle ?? '').trim()) onApply(author);
  }

  /** Enter applies it, as the board's "at once". */
  function handleSubmit(event: FormEvent) {
    event.preventDefault();
    apply();
  }

  return (
    <form onSubmit={handleSubmit}>
      <TextInput
        id={`${id}-author`}
        label={t('search.author')}
        placeholder={t('search.authorPlaceholder')}
        value={author}
        onChange={(event) => setAuthor(event.target.value)}
        onBlur={apply}
      />
    </form>
  );
}

/**
 * Renders the box.
 *
 * @param props.query - the search shown now
 * @returns the box with the three choices
 */
export function ForumSearchFilters({ query }: { query: ForumSearchQuery }) {
  const { t } = useForumsTranslation();
  const navigate = useNavigate();
  const forumChoices = useForumChoices(query.forumSlug);
  // Ids and radio names made per box, so a second search box on a page could never clash.
  const id = useId();
  const sortChoices = forumSearchSorts.map((sort) => ({
    value: sort,
    label: t(`search.sort.${sort}`),
  }));

  /**
   * Opens the search with one choice changed. The other choices are read from the address as it
   * is now, not from `query`: React Router renders a new address inside a transition, so a second
   * choice made quickly after the first (Any forum, then an author) would otherwise be built on
   * the render before it and bring the first choice back.
   */
  function open(change: Partial<ForumSearchQuery>) {
    const current = forumSearchFromAddress(new URLSearchParams(window.location.search));
    void navigate(forumSearchAddress({ ...current, ...change }));
  }

  return (
    <section
      aria-labelledby={`${id}-heading`}
      className="flex flex-col gap-6 rounded-card border border-hairline p-6"
    >
      <h2 id={`${id}-heading`} className="m-0 type-subheading">
        {t('search.narrow')}
      </h2>
      <RadioGroup
        legend={t('search.forum')}
        name={`${id}-forum`}
        choices={forumChoices}
        chosen={query.forumSlug ?? ''}
        onPick={(value) => open({ forumSlug: value === '' ? null : value })}
      />
      {/* A new address starts the field afresh from it. */}
      <AuthorFilter
        key={query.authorHandle ?? ''}
        query={query}
        onApply={(author) => open({ authorHandle: author })}
      />
      <RadioGroup
        legend={t('search.sortLabel')}
        name={`${id}-sort`}
        choices={sortChoices}
        chosen={query.sort ?? 'best'}
        onPick={(value) =>
          open({ sort: forumSearchSorts.find((sort) => sort === value) ?? 'best' })
        }
      />
    </section>
  );
}
