/**
 * AddPageAddress: "Add a page" under "Page titles and descriptions" on Staff › Website › Search
 * and sharing (bundle SEO-META-1).
 *
 * Staff paste a genre, tag, category or legal page's address (the whole link or only its path);
 * the page joins the list, opened, so they can write its words. An address that can't take words
 * here (a help page, a landing page, a story) says why beside the field, and the focus goes there
 * (design books item 9: the button never greys out).
 * Who shows it: PageSearchWordsSection. What it calls: addressFromTyped, takesPageSearchWords and
 * onAdd.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';
import { takesPageSearchWords } from '@/lib/pageSearchAddress';

import { addressFromTyped } from '../../lib/pageSearchCatalogue';

/** The field's id, for its error and the focus. */
const FIELD_ID = 'page-search-add-address';

/** Why an address can't be added, or null when it can. */
type AddressProblem = 'empty' | 'not_open' | 'listed' | null;

/**
 * Checks an address before it joins the list.
 *
 * @returns the problem, or null
 */
function problemOf(address: string, listed: readonly string[]): AddressProblem {
  if (address === '') return 'empty';
  if (!takesPageSearchWords(address)) return 'not_open';
  return listed.includes(address) ? 'listed' : null;
}

/**
 * Renders the field and Add.
 *
 * @returns the form
 */
export function AddPageAddress({
  listed,
  onAdd,
}: {
  listed: readonly string[];
  onAdd: (path: string) => void;
}) {
  const { t } = useTranslation('websiteAdmin');
  const [typed, setTyped] = useState('');
  const [problem, setProblem] = useState<AddressProblem>(null);

  /** Adds the page, or says what is wrong and puts the focus on the field. */
  const add = () => {
    let address = '';
    try {
      address = addressFromTyped(typed);
    } catch {
      // A link that isn't a real address.
      address = '/';
    }
    const found = problemOf(address, listed);
    setProblem(found);
    if (found !== null) {
      document.getElementById(FIELD_ID)?.focus();
      return;
    }
    onAdd(address);
    setTyped('');
  };

  return (
    <div className="flex flex-col gap-2">
      <TextInput
        id={FIELD_ID}
        label={t('pageSearch.addLabel')}
        hint={t('pageSearch.addHint')}
        value={typed}
        errorMessage={problem === null ? undefined : t(`pageSearch.addProblems.${problem}`)}
        onChange={(event) => setTyped(event.target.value)}
        onKeyDown={(event) => {
          if (event.key === 'Enter') add();
        }}
      />
      <div>
        <Button type="button" variant="secondary" onClick={add}>
          {t('pageSearch.add')}
        </Button>
      </div>
    </div>
  );
}
