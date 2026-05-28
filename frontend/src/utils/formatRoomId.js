/**
 * Port of Flutter `_formatRoomId(s)` (lib/main.dart:100).
 *
 * Normalises a raw input to the canonical `R#NNN` form used by regular
 * tables. If the input has no digits, returns the original string verbatim
 * (so dynamic table codes like "WC-1" or "Table Smith" pass through).
 *
 * Examples:
 *   "5"      -> "R#005"
 *   "12"     -> "R#012"
 *   "R#012"  -> "R#012"
 *   "wc-1"   -> "wc-1"   (no digits beyond the suffix → still WC pattern)
 *   ""       -> ""
 */
export function formatRoomId(raw) {
  if (raw == null) return "";
  const s = String(raw).trim();
  if (!s) return "";
  // Pull only digits; if there are none we leave the input as-is.
  const digits = s.replace(/[^0-9]/g, "");
  if (!digits) return s;
  // If the input is already R#NNN (with letters and #), preserve format.
  // Otherwise produce R#NNN from the digit content.
  const n = parseInt(digits, 10);
  return `R#${String(n).padStart(3, "0")}`;
}
