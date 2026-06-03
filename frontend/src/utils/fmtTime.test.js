import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { fmtTime, fmtClock, todayIso, daysAgoIso, displayDate } from '@/utils/fmtTime';

describe('fmtTime', () => {
  it('FT-01: 0 → "0s"', () => {
    expect(fmtTime(0)).toBe('0s');
  });

  it('FT-02: 59 → "59s"', () => {
    expect(fmtTime(59)).toBe('59s');
  });

  it('FT-03: 60 → "1m 0s"', () => {
    expect(fmtTime(60)).toBe('1m 0s');
  });

  it('FT-04: 3661 → "1h 1m 1s"', () => {
    expect(fmtTime(3661)).toBe('1h 1m 1s');
  });

  it('FT-05: null → "0s"', () => {
    expect(fmtTime(null)).toBe('0s');
  });

  it('FT-06: negative → "0s" (floor at 0)', () => {
    expect(fmtTime(-5)).toBe('0s');
  });
});

describe('fmtClock', () => {
  it('FT-11: ISO string → "H:MM AM/PM" format', () => {
    const result = fmtClock('2026-01-01T14:30:00Z');
    expect(result).toMatch(/\d{1,2}:\d{2}\s(AM|PM)/);
  });
});

describe('todayIso', () => {
  beforeEach(() => { vi.useFakeTimers(); });
  afterEach(() => { vi.useRealTimers(); });

  it('FT-07: returns YYYY-MM-DD format', () => {
    vi.setSystemTime(new Date('2026-01-15T12:00:00'));
    expect(todayIso()).toBe('2026-01-15');
  });
});

describe('daysAgoIso', () => {
  beforeEach(() => { vi.useFakeTimers(); });
  afterEach(() => { vi.useRealTimers(); });

  it('FT-08: 7 days ago', () => {
    vi.setSystemTime(new Date('2026-01-15T12:00:00'));
    expect(daysAgoIso(7)).toBe('2026-01-08');
  });
});

describe('displayDate', () => {
  it('FT-09: "2026-01-15" → "15/1/2026"', () => {
    expect(displayDate('2026-01-15')).toBe('15/1/2026');
  });

  it('FT-10: null → ""', () => {
    expect(displayDate(null)).toBe('');
  });
});
