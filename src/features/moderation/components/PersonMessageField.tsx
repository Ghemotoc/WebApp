/**
 * PersonMessageField: "Message to the person" on a safeguarding case that ends with "No action"
 * (story S1-E10-41): a kind message, which is no warning and no strike.
 *
 * "Add the ready message" writes the agreed words in the person's language, with the emergency
 * number and a helpline of their country for their age; staff can change every word. It shows only
 * when somebody reported that the person may hurt themselves: in other safeguarding cases the
 * person can be the adult who wrote to a child, and "you did nothing wrong" would be the wrong
 * words (SAFETY, 1 January 2027). The button goes once the field holds something, so it never
 * writes over what somebody typed.
 * Who shows it: DecisionForm. What it calls: useReadyMessage.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Textarea } from '@/components/ui/Textarea';

import { useReadyMessage } from '../hooks/useReadyMessage';

/** Who the message goes to. */
export interface MessagePerson {
  caseId: string;
  /** True only when the account says 18 or over. */
  isAdult: boolean;
  /** Whether a report on the case says that the person may hurt themselves. */
  mayHurtThemselves: boolean;
}

/** What the field needs. */
export interface PersonMessageFieldProps {
  person: MessagePerson;
  message: string;
  onChange: (message: string) => void;
}

/**
 * Renders the field and the button.
 *
 * @returns the field
 */
export function PersonMessageField({ person, message, onChange }: PersonMessageFieldProps) {
  const { t } = useTranslation('moderation');
  const ready = useReadyMessage(person.caseId, person.isAdult);
  return (
    <div className="flex flex-col gap-3">
      <Textarea
        id="decision-person-message"
        label={t('case.form.personMessage')}
        hint={t('case.form.personMessageHint')}
        lang={ready.language ?? undefined}
        rows={10}
        maxLength={4000}
        value={message}
        onChange={(event) => onChange(event.target.value)}
      />
      {person.mayHurtThemselves && ready.text !== null && message === '' && (
        <div>
          <Button variant="secondary" onClick={() => onChange(ready.text ?? '')}>
            {t('case.form.addReadyMessage')}
          </Button>
        </div>
      )}
    </div>
  );
}
