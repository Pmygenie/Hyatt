/**
 * Section ranges for regular tables — mirror /app/docs/06_search_filtering.md §6.
 * Hard-coded to match the Flutter app exactly (lib/main.dart:1773-1783).
 */
export const SECTIONS = [
  { index: 0, label: "Section 1", min: 1, max: 25 }, // R#001 – R#025
  { index: 1, label: "Section 2", min: 104, max: 138 }, // R#104 – R#138
  { index: 2, label: "Section 3", min: 203, max: 241 }, // R#203 – R#241
  { index: 3, label: "Section 4", min: 301, max: 341 }, // R#301 – R#341
  { index: 4, label: "Section 5", min: 403, max: 439 }, // R#403 – R#439
];

/** Given a regular table code like "R#012", return its section index, or null. */
export function sectionFor(code) {
  const digits = String(code).replace(/[^0-9]/g, "");
  if (!digits) return null;
  const n = parseInt(digits, 10);
  const found = SECTIONS.find((s) => n >= s.min && n <= s.max);
  return found ? found.index : null;
}
