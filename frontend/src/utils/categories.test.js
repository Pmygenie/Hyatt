import { describe, it, expect } from 'vitest';
import { getCardColors, getCategoryDots, CATEGORY_PRIORITY } from '@/utils/categories';

describe('getCardColors', () => {
  it('CAT-U-01: ["vip"] → green', () => {
    const c = getCardColors(['vip']);
    expect(c.background).toBe('#C8E6C9');
    expect(c.border).toBe('#4CAF50');
  });

  it('CAT-U-02: ["email"] → orange', () => {
    const c = getCardColors(['email']);
    expect(c.background).toBe('#FFE0B2');
    expect(c.border).toBe('#FF9800');
  });

  it('CAT-U-03: ["complain"] → yellow', () => {
    const c = getCardColors(['complain']);
    expect(c.background).toBe('#FFF9C4');
    expect(c.border).toBe('#FFEB3B');
  });

  it('CAT-U-04: ["email","vip"] → VIP wins (priority)', () => {
    const c = getCardColors(['email', 'vip']);
    expect(c.background).toBe('#C8E6C9');
    expect(c.border).toBe('#4CAF50');
  });

  it('CAT-U-05: [] → no-category default grey', () => {
    const c = getCardColors([]);
    expect(c.background).toBe('#F5F5F5');
    expect(c.border).toBe('#E0E0E0');
  });

  it('CAT-U-06: null → no-category default grey', () => {
    const c = getCardColors(null);
    expect(c.background).toBe('#F5F5F5');
    expect(c.border).toBe('#E0E0E0');
  });
});

describe('getCategoryDots', () => {
  it('CAT-U-07: ["vip","complain"] → 2 dots in priority order', () => {
    const dots = getCategoryDots(['vip', 'complain']);
    expect(dots).toHaveLength(2);
    expect(dots[0].category).toBe('vip');
    expect(dots[0].color).toBe('#4CAF50');
    expect(dots[1].category).toBe('complain');
    expect(dots[1].color).toBe('#FFEB3B');
  });

  it('CAT-U-08: [] → empty array', () => {
    expect(getCategoryDots([])).toEqual([]);
  });
});

describe('CATEGORY_PRIORITY', () => {
  it('priority order is vip > email > complain', () => {
    expect(CATEGORY_PRIORITY).toEqual(['vip', 'email', 'complain']);
  });
});
