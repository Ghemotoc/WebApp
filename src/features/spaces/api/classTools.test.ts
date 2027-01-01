/**
 * Tests for a teacher's class tools on the screen side (bundle CLASSES, part b; story S1-E8-11):
 * starting a class space, the lock call, archiving (part d), the waiting list and the lock date
 * helpers. Supabase is
 * a small fake here; the database rules are in supabase/tests/database/233-class-tools.test.sql.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import {
  archiveClassSpace,
  classToolErrorFrom,
  createClassSpace,
  fetchClassWaitingMembers,
  lockDateText,
  lockFieldsOf,
  lockMomentText,
  lockTimeOf,
  setClassLock,
} from './classTools';

/**
 * A fake client whose rpc() answers once with the given data or error.
 *
 * @param answer - what the database sends back
 * @returns the client and the rpc spy
 */
function fakeClient(answer: { data?: unknown; error?: { code?: string; hint?: string } }) {
  const rpc = vi.fn().mockResolvedValue({ data: answer.data ?? null, error: answer.error ?? null });
  return { client: { rpc } as unknown as AppSupabaseClient, rpc };
}

describe('classToolErrorFrom', () => {
  it('reads a date too far ahead from its hint', () => {
    expect(classToolErrorFrom({ hint: 'lock:date' }).failure).toBe('lock_date');
  });

  it('treats an open space like a missing class, so nothing is given away', () => {
    expect(classToolErrorFrom({ hint: 'space:not_class' }).failure).toBe('missing');
  });

  it('falls back to "couldn’t reach the server" for anything else', () => {
    expect(classToolErrorFrom({ hint: null }).failure).toBe('unreachable');
  });
});

describe('createClassSpace', () => {
  it('sends only the name, words and banner, and returns the new address', async () => {
    const { client, rpc } = fakeClient({ data: { slug: 'class-9b' } });
    const slug = await createClassSpace(client, {
      name: 'Class 9B',
      description: 'Our class',
      rules: '',
      posting: 'anyone',
      joining: 'open',
      readers: 'everybody',
      banner: 'plum',
      icon: 'chats-circle',
    });
    expect(slug).toBe('class-9b');
    expect(rpc).toHaveBeenCalledWith('create_class_space', {
      name: 'Class 9B',
      description: 'Our class',
      rules: '',
      banner: 'plum',
    });
  });
});

describe('setClassLock', () => {
  it('leaves the time out to unlock the class', async () => {
    const { client, rpc } = fakeClient({ data: { locks_at: null, is_locked: false } });
    const lock = await setClassLock(client, { slug: 'class-9b', locksAt: null });
    expect(rpc).toHaveBeenCalledWith('set_class_lock', { slug: 'class-9b' });
    expect(lock).toEqual({ locksAt: null, isLocked: false });
  });

  it('sends a new lock time and reads the answer', async () => {
    const at = '2027-07-01T00:00:00+03:00';
    const { client, rpc } = fakeClient({ data: { locks_at: at, is_locked: false } });
    await setClassLock(client, { slug: 'class-9b', locksAt: at });
    expect(rpc).toHaveBeenCalledWith('set_class_lock', { slug: 'class-9b', new_locks_at: at });
  });

  it('throws the failure when someone without the power tries', async () => {
    const { client } = fakeClient({ error: { hint: 'space:not_allowed' } });
    await expect(setClassLock(client, { slug: 'x', locksAt: null })).rejects.toMatchObject({
      failure: 'not_allowed',
    });
  });
});

describe('archiveClassSpace', () => {
  it('archives the class and reads that it is locked', async () => {
    const { client, rpc } = fakeClient({ data: { is_archived: true, is_locked: true } });
    const lock = await archiveClassSpace(client, 'class-9b');
    expect(rpc).toHaveBeenCalledWith('archive_class_space', { slug: 'class-9b' });
    expect(lock.isLocked).toBe(true);
  });

  it('throws "archived" when the class was archived already', async () => {
    const { client } = fakeClient({ error: { hint: 'space:archived' } });
    await expect(archiveClassSpace(client, 'class-9b')).rejects.toMatchObject({
      failure: 'archived',
    });
  });
});

describe('fetchClassWaitingMembers', () => {
  it('reads each waiting member with a reason, and an unknown reason as "account"', async () => {
    const { client } = fakeClient({
      data: [
        { handle: 'radu.c', display_name: 'Radu', reason: 'age_check' },
        { handle: 'ioana.v', display_name: 'Ioana', reason: 'parental_consent' },
        { handle: 'teo_ink', display_name: 'teo_ink', reason: 'something_new' },
      ],
    });
    const waiting = await fetchClassWaitingMembers(client, 'class-9b');
    expect(waiting.map((member) => member.reason)).toEqual([
      'age_check',
      'parental_consent',
      'account',
    ]);
    expect(waiting[0]).toEqual({ handle: 'radu.c', displayName: 'Radu', reason: 'age_check' });
  });
});

describe('the lock date helpers', () => {
  it('fills the form with the lock moment on the viewer’s own clock', () => {
    const lockAt = new Date(2027, 6, 1, 8, 30);
    expect(lockFieldsOf(lockAt.toISOString())).toEqual({ date: '2027-07-01', time: '08:30' });
  });

  it('starts an empty form at midnight when there is no lock date', () => {
    expect(lockFieldsOf(null)).toEqual({ date: '', time: '00:00' });
  });

  it('sends the moment the typed date and time mean on the viewer’s clock', () => {
    const expected = new Date(2027, 6, 1, 8, 30).toISOString();
    expect(lockTimeOf({ date: '2027-07-01', time: '08:30' })).toBe(expected);
  });

  it('sends no date when the date field is empty', () => {
    expect(lockTimeOf({ date: '', time: '00:00' })).toBeNull();
  });

  it('writes the lock moment as people read it, with the date and the time', () => {
    expect(lockMomentText('2027-06-30T21:00:00Z', 'en', 'Europe/Bucharest')).toBe(
      '1 July 2027 at 00:00',
    );
  });

  it('writes the date alone on Romania’s calendar for the staff list', () => {
    expect(lockDateText('2027-06-30T21:00:00Z', 'en-GB')).toBe('1 July 2027');
  });
});
