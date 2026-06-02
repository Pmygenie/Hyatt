import { describe, it, expect } from 'vitest';
import { bucketBySection, SECTIONS } from '@/utils/sections';

describe('bucketBySection', () => {
  it('SEC-01: table with section=0 goes to sections[0]', () => {
    const tables = [{ code: 'R#001', section: 0 }];
    const result = bucketBySection(tables);
    expect(result.sections[0]).toHaveLength(1);
    expect(result.dynamic).toHaveLength(0);
  });

  it('SEC-02: table with section=null (dynamic) goes to dynamic', () => {
    const tables = [{ code: 'WC-1', section: null }];
    const result = bucketBySection(tables);
    expect(result.dynamic).toHaveLength(1);
    expect(result.sections[0]).toHaveLength(0);
  });

  it('SEC-03: mix of 5 sections + dynamics distributes correctly', () => {
    const tables = [
      { code: 'R#001', section: 0 },
      { code: 'R#104', section: 1 },
      { code: 'R#203', section: 2 },
      { code: 'R#301', section: 3 },
      { code: 'R#403', section: 4 },
      { code: 'WC-1', section: null },
      { code: 'WC-2', section: undefined },
    ];
    const result = bucketBySection(tables);
    expect(result.sections[0]).toHaveLength(1);
    expect(result.sections[1]).toHaveLength(1);
    expect(result.sections[2]).toHaveLength(1);
    expect(result.sections[3]).toHaveLength(1);
    expect(result.sections[4]).toHaveLength(1);
    expect(result.dynamic).toHaveLength(2);
  });
});

describe('SECTIONS constant', () => {
  it('has 5 sections with correct ranges', () => {
    expect(SECTIONS).toHaveLength(5);
    expect(SECTIONS[0]).toEqual({ id: 0, min: 1, max: 25 });
    expect(SECTIONS[4]).toEqual({ id: 4, min: 403, max: 439 });
  });
});
