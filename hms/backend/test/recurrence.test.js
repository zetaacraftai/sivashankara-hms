import { test } from 'node:test';
import assert from 'node:assert/strict';
import { nextOccurrence, snoozeUntil, dateMatches } from '../src/services/recurrence.js';

const IST = (s) => new Date(`${s}+05:30`);
const base = { tz: 'Asia/Kolkata', weekdays: 127, interval_days: 1, fired_count: 0, start_date: '2026-12-17' };

test('once fires at the given time then ends', () => {
  const r = { ...base, recurrence: 'once', times_of_day: ['09:00'] };
  assert.deepEqual(nextOccurrence(r, IST('2026-12-17T08:00:00')), IST('2026-12-17T09:00:00'));
  assert.equal(nextOccurrence(r, IST('2026-12-17T09:30:00')), null);
});

test('daily with two times', () => {
  const r = { ...base, recurrence: 'daily', times_of_day: ['08:00', '20:00'] };
  assert.deepEqual(nextOccurrence(r, IST('2026-12-17T10:00:00')), IST('2026-12-17T20:00:00'));
  assert.deepEqual(nextOccurrence(r, IST('2026-12-17T21:00:00')), IST('2026-12-18T08:00:00'));
});

test('weekly Mon/Wed/Fri', () => {
  const r = { ...base, recurrence: 'weekly', weekdays: 1 | 4 | 16, times_of_day: ['07:30'] };
  // 2026-12-17 is a Thursday → next is Friday 18th
  assert.deepEqual(nextOccurrence(r, IST('2026-12-17T08:00:00')), IST('2026-12-18T07:30:00'));
  assert.deepEqual(nextOccurrence(r, IST('2026-12-18T08:00:00')), IST('2026-12-21T07:30:00'));
});

test('alternate days (embryo / LN2 check)', () => {
  const r = { ...base, recurrence: 'every_n_days', interval_days: 2, times_of_day: ['10:00'] };
  assert.ok(dateMatches(r, '2026-12-19')); assert.ok(!dateMatches(r, '2026-12-18'));
  assert.deepEqual(nextOccurrence(r, IST('2026-12-17T11:00:00')), IST('2026-12-19T10:00:00'));
});

test('cycle: 2 days on, 1 day off', () => {
  const r = { ...base, recurrence: 'cycle', cycle_on_days: 2, cycle_off_days: 1, times_of_day: ['06:00'] };
  assert.deepEqual(['2026-12-17', '2026-12-18', '2026-12-19', '2026-12-20'].map(d => dateMatches(r, d)), [true, true, false, true]);
});

test('end date, max occurrences, pause-until', () => {
  const r = { ...base, recurrence: 'daily', times_of_day: ['09:00'], end_date: '2026-12-18' };
  assert.equal(nextOccurrence(r, IST('2026-12-18T10:00:00')), null);
  assert.equal(nextOccurrence({ ...r, end_date: null, max_occurrences: 3, fired_count: 3 }, IST('2026-12-17T01:00:00')), null);
  assert.deepEqual(nextOccurrence({ ...r, end_date: null, paused_until: '2026-12-25' }, IST('2026-12-17T01:00:00')), IST('2026-12-25T09:00:00'));
});

test('snooze presets', () => {
  const now = IST('2026-12-17T09:00:00');
  assert.deepEqual(snoozeUntil(15, now, now), IST('2026-12-17T09:15:00'));
  assert.deepEqual(snoozeUntil('tomorrow', IST('2026-12-17T08:45:00'), now), IST('2026-12-18T08:45:00'));
  assert.throws(() => snoozeUntil('2020-01-01T00:00:00Z', now, now));
});
