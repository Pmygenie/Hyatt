import { describe, it, expect } from 'vitest';
import { formatRoomId, extractNumber } from '@/utils/formatRoomId';

describe('formatRoomId', () => {
  it('FMT-01: formats single digit "5" → "R#005"', () => {
    expect(formatRoomId('5')).toBe('R#005');
  });

  it('FMT-02: formats "12" → "R#012"', () => {
    expect(formatRoomId('12')).toBe('R#012');
  });

  it('FMT-03: formats "012" with leading zeros → "R#012"', () => {
    expect(formatRoomId('012')).toBe('R#012');
  });

  it('FMT-04: already formatted "R#012" → uppercased "R#012"', () => {
    expect(formatRoomId('R#012')).toBe('R#012');
  });

  it('FMT-05: non-numeric "wc-1" → "WC-1"', () => {
    expect(formatRoomId('wc-1')).toBe('WC-1');
  });

  it('FMT-06: empty string → ""', () => {
    expect(formatRoomId('')).toBe('');
  });

  it('FMT-07: null → ""', () => {
    expect(formatRoomId(null)).toBe('');
  });

  it('FMT-08: "0" → "R#000"', () => {
    expect(formatRoomId('0')).toBe('R#000');
  });
});

describe('extractNumber', () => {
  it('FMT-09: "R#005" → 5', () => {
    expect(extractNumber('R#005')).toBe(5);
  });

  it('FMT-10: "WC-1" → 1', () => {
    expect(extractNumber('WC-1')).toBe(1);
  });

  it('FMT-11: "RM12A" → 12', () => {
    expect(extractNumber('RM12A')).toBe(12);
  });

  it('FMT-12: null → 0', () => {
    expect(extractNumber(null)).toBe(0);
  });

  it('FMT-13: "abc" (no digits) → 0', () => {
    expect(extractNumber('abc')).toBe(0);
  });
});
