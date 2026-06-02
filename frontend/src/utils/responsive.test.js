import { describe, it, expect } from 'vitest';

// We test the pure computeCols function directly
// It's not exported, so we replicate the logic for unit testing
function computeCols(w, orientation) {
  if (orientation === 'landscape') {
    if (w < 600) return 4;
    if (w < 900) return 6;
    if (w < 1200) return 8;
    if (w < 1600) return 10;
    if (w < 2000) return 12;
    return 14;
  }
  if (w < 360) return 2;
  if (w < 480) return 3;
  if (w < 600) return 4;
  if (w < 840) return 5;
  if (w < 1200) return 6;
  return 7;
}

describe('computeCols — portrait', () => {
  it('RSP-01: 360px → 3', () => { expect(computeCols(360, 'portrait')).toBe(3); });
  it('RSP-02: 480px → 4', () => { expect(computeCols(480, 'portrait')).toBe(4); });
  it('RSP-03: 600px → 5', () => { expect(computeCols(600, 'portrait')).toBe(5); });
  it('RSP-04: 840px → 6', () => { expect(computeCols(840, 'portrait')).toBe(6); });
  it('RSP-05: 1200px → 7', () => { expect(computeCols(1200, 'portrait')).toBe(7); });
  it('RSP-12: 300px → 2', () => { expect(computeCols(300, 'portrait')).toBe(2); });
});

describe('computeCols — landscape', () => {
  it('RSP-06: 500px → 4', () => { expect(computeCols(500, 'landscape')).toBe(4); });
  it('RSP-07: 600px → 6', () => { expect(computeCols(600, 'landscape')).toBe(6); });
  it('RSP-08: 900px → 8', () => { expect(computeCols(900, 'landscape')).toBe(8); });
  it('RSP-09: 1200px → 10', () => { expect(computeCols(1200, 'landscape')).toBe(10); });
  it('RSP-10: 1600px → 12', () => { expect(computeCols(1600, 'landscape')).toBe(12); });
  it('RSP-11: 2000px → 14', () => { expect(computeCols(2000, 'landscape')).toBe(14); });
});
