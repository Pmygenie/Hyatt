import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { formatElapsedMin, formatWaiting, formatClockTime, formatReservationTime } from '@/utils/time';

describe('formatElapsedMin', () => {
  beforeEach(() => { vi.useFakeTimers(); });
  afterEach(() => { vi.useRealTimers(); });

  it('TM-01: 5 min ago → "5 Min"', () => {
    const now = new Date('2026-01-01T10:05:00Z').getTime();
    vi.setSystemTime(now);
    expect(formatElapsedMin('2026-01-01T10:00:00Z')).toBe('5 Min');
  });

  it('TM-02: 0 min ago → "0 Min"', () => {
    const now = new Date('2026-01-01T10:00:30Z').getTime();
    vi.setSystemTime(now);
    expect(formatElapsedMin('2026-01-01T10:00:00Z')).toBe('0 Min');
  });

  it('TM-03: null → null', () => {
    expect(formatElapsedMin(null)).toBe(null);
  });

  it('TM-04: future timestamp → "0 Min" (CR-0013a floor)', () => {
    const now = new Date('2026-01-01T09:59:00Z').getTime();
    vi.setSystemTime(now);
    expect(formatElapsedMin('2026-01-01T10:00:00Z')).toBe('0 Min');
  });
});

describe('formatWaiting', () => {
  beforeEach(() => { vi.useFakeTimers(); });
  afterEach(() => { vi.useRealTimers(); });

  it('TM-05: 45s ago → "45s"', () => {
    const now = new Date('2026-01-01T10:00:45Z').getTime();
    vi.setSystemTime(now);
    expect(formatWaiting('2026-01-01T10:00:00Z')).toBe('45s');
  });

  it('TM-06: 90s ago → "1 Min 30s"', () => {
    const now = new Date('2026-01-01T10:01:30Z').getTime();
    vi.setSystemTime(now);
    expect(formatWaiting('2026-01-01T10:00:00Z')).toBe('1 Min 30s');
  });

  it('TM-07: 0s ago → "0s"', () => {
    const now = new Date('2026-01-01T10:00:00Z').getTime();
    vi.setSystemTime(now);
    expect(formatWaiting('2026-01-01T10:00:00Z')).toBe('0s');
  });

  it('TM-08: null → null', () => {
    expect(formatWaiting(null)).toBe(null);
  });

  it('TM-09: future timestamp → "0s" (CR-0013a floor)', () => {
    const now = new Date('2026-01-01T09:59:00Z').getTime();
    vi.setSystemTime(now);
    expect(formatWaiting('2026-01-01T10:00:00Z')).toBe('0s');
  });
});

describe('formatClockTime', () => {
  it('TM-10: ISO with Z → local clock string', () => {
    const result = formatClockTime('2026-01-01T14:17:00Z');
    expect(result).not.toBeNull();
    // Should be a time string like "H:MM AM/PM"
    expect(result).toMatch(/\d{1,2}:\d{2}\s(AM|PM)/);
  });

  it('TM-11: null → null', () => {
    expect(formatClockTime(null)).toBe(null);
  });

  it('TM-12: naive ISO (no Z) → still parses (defensive Z-append)', () => {
    const result = formatClockTime('2026-01-01T08:00:00');
    expect(result).not.toBeNull();
    expect(result).toMatch(/\d{1,2}:\d{2}\s(AM|PM)/);
  });
});

describe('formatReservationTime', () => {
  it('TM-15: delegates to formatClockTime', () => {
    const result = formatReservationTime('2026-01-01T14:17:00Z');
    expect(result).toMatch(/\d{1,2}:\d{2}\s(AM|PM)/);
  });
});
