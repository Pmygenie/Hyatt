/**
 * Responsive helpers — port of Flutter `_getResponsiveFontSize/IconSize/Padding`
 * and `_getCrossAxisCount` (see /app/docs/09_responsive_ui.md).
 *
 * Phase B: signatures + scale-factor; full implementations are exercised
 * in Phase E when the grid lands.
 */

export function clamp(n, lo, hi) {
  return Math.min(Math.max(n, lo), hi);
}

/**
 * Compute the responsive scale factor used by every other helper.
 * Mirrors Flutter's logic verbatim.
 */
export function getScaleFactor(screenWidth, isLandscape) {
  if (isLandscape) return clamp(screenWidth / 1920, 0.5, 1.2);
  if (screenWidth >= 1200) return 1.2;
  if (screenWidth >= 900) return 1.1;
  if (screenWidth >= 600) return 1.0;
  return clamp(screenWidth / 428, 0.7, 1.0);
}

/** Responsive font size — clamps to [8, base*2]. */
export function rFont(base, screenWidth, isLandscape) {
  return clamp(base * getScaleFactor(screenWidth, isLandscape), 8, base * 2);
}

/** Responsive icon size — clamps to [12, base*2]. */
export function rIcon(base, screenWidth, isLandscape) {
  return clamp(base * getScaleFactor(screenWidth, isLandscape), 12, base * 2);
}

/** Responsive padding — clamps to [4, base*2]. */
export function rPad(base, screenWidth, isLandscape) {
  return clamp(base * getScaleFactor(screenWidth, isLandscape), 4, base * 2);
}

/**
 * Grid column count.
 * See /app/docs/09_responsive_ui.md §2 for the breakpoint table.
 */
export function getCrossAxisCount(screenWidth, isLandscape) {
  if (isLandscape) {
    if (screenWidth < 600) return 4;
    if (screenWidth < 900) return 6;
    if (screenWidth < 1200) return 8;
    if (screenWidth < 1600) return 10;
    if (screenWidth < 2000) return 12;
    return 14;
  }
  if (screenWidth < 360) return 2;
  if (screenWidth < 480) return 3;
  if (screenWidth < 600) return 4;
  if (screenWidth < 840) return 5;
  if (screenWidth < 1200) return 6;
  return 7;
}
