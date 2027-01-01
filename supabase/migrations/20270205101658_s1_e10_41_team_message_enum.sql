/*
 * S1-E10-41: the kind of notification that says "You have a message from the team". It stands in a
 * file of its own, because PostgreSQL can't use a new value in the transaction that adds it.
 */
alter type public.notification_kind add value if not exists 'team_message';
