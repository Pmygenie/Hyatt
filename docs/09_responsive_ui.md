# 09 — Responsive UI Behavior

The Flutter app has a fairly elaborate responsive system driven by
`MediaQuery.of(context)`. This doc enumerates every breakpoint and the
target CSS/React equivalent so the migration looks **identical** at every
screen size.

## 1. Helper functions (Flutter)

`main.dart:498-593`:

```dart
double _getResponsiveFontSize(BuildContext, double base);
double _getResponsiveIconSize(BuildContext, double base);
double _getResponsivePadding(BuildContext, double base);
int    _getCrossAxisCount(BuildContext);    // for the grid
```

All four compute a `scaleFactor`:

- **Landscape:** `(screenWidth / 1920).clamp(0.5, 1.2)`
- **Portrait:**
  - `screenWidth ∈ [600, 900)` → 1.0
  - `screenWidth ∈ [900, 1200)` → 1.1
  - `screenWidth ≥ 1200` → 1.2
  - otherwise (mobile portrait) → `(screenWidth / 428).clamp(0.7, 1.0)`

Then clamp the result:
- fontSize → `[8, base*2]`
- iconSize → `[12, base*2]`
- padding → `[4, base*2]`

## 2. Grid columns (`_getCrossAxisCount`)

| Orientation | Width | crossAxisCount |
|-------------|-------|----------------|
| Landscape | < 600 | 4 |
|           | 600-900 | 6 |
|           | 900-1200 | 8 |
|           | 1200-1600 | 10 |
|           | 1600-2000 | 12 |
|           | ≥ 2000 | 14 |
| Portrait  | < 360 | 2 |
|           | 360-480 | 3 |
|           | 480-600 | 4 |
|           | 600-840 | 5 |
|           | 840-1200 | 6 |
|           | ≥ 1200 | 7 |

`childAspectRatio = isLandscape ? 1.0 : 0.85` (line 1731).

## 3. AppBar adaptive sizing

`main.dart:801-947`:

| Breakpoint | iconSize | iconButtonSize | padding | searchWidth |
|-----------|----------|----------------|---------|-------------|
| `< 380` (tiny) | 16 | 28 | 4 | 70 |
| `[380, 600)` (small) | 24 | 46 | 10 | 220 |
| `[600, 900)` (small tablet) | 22 | 42 | 8 | 180 |
| `≥ 900` (large) | 24 | 46 | 10 | 220 |

(Note the small-tablet bucket is slightly smaller than the largest mobile
bucket because tablets have more horizontal real estate already.)

## 4. Mobile-portrait specifics

Only on `!isLandscape && screenWidth < 600`:

- The mode tabs (`Not Arrived` / `Waiting` / `Seated`) render **below the
  AppBar** rather than inside it (`main.dart:618`).
- The search field shows as an **icon** that, when tapped, expands to a
  full-width search bar (`_buildMobileSearch`, line 1095-1191).
- When search is expanded, all other AppBar action buttons are **hidden**
  (line 878).
- Category checkboxes wrap into a `Wrap` instead of a horizontal `Row`
  (line 673-732).

## 5. Tab rendering

`_buildResponsiveTabs` (line 949-1002) reserves space for AppBar leading +
actions before laying out tabs:

- `reservedSpace = isTinyScreen ? 200 : (isSmallTablet ? 280 : 340)`
- `availableWidth = screenWidth - reservedSpace`
- Tabs are placed in a `SingleChildScrollView` with horizontal axis, so they
  scroll if they don't fit.
- Tab font sizes: `[10, 21, 25]` for tiny / small-tablet / large.

## 6. Dialog responsive sizing

`_TableDialogState._getDialogFontSize/_getDialogPadding` (line 3039-3049):

- `scaleFactor = (screenWidth / 428).clamp(0.8, 1.5)`
- Applied to all dialog font sizes & paddings.
- Dialog max width: `screenWidth * 0.9` (line 3062).

## 7. Filter chips

`_buildCategoryFilterChips` / `_buildCategoryFilterChipsForAppBar`
(line 1248-1524):

- On mobile (`< 600`), chips render below the tabs, larger (8-10px dots),
  with text labels.
- On tablet/desktop, chips render inside the AppBar to the right of tabs,
  smaller (8-10px dots), **without text labels** — only the colour dots.

## 8. Map to React/Tailwind

### 8.1 Breakpoints

Match Tailwind's defaults where possible; introduce custom widths where
necessary:

```js
// tailwind.config.js (proposed)
module.exports = {
  theme: {
    screens: {
      xs:  '380px',   // tiny phones
      sm:  '600px',
      md:  '840px',
      lg:  '900px',
      xl:  '1200px',
      '2xl':'1600px',
      '3xl':'2000px',
    },
    // ...
  }
}
```

### 8.2 Grid column count

```tsx
// TableGrid.tsx
function useCols() {
  const isLandscape = useMediaQuery('(orientation: landscape)');
  const w = useViewportWidth();
  if (isLandscape) {
    if (w < 600) return 4;
    if (w < 900) return 6;
    if (w < 1200) return 8;
    if (w < 1600) return 10;
    if (w < 2000) return 12;
    return 14;
  }
  if (w < 360)  return 2;
  if (w < 480)  return 3;
  if (w < 600)  return 4;
  if (w < 840)  return 5;
  if (w < 1200) return 6;
  return 7;
}

<div className="grid gap-2" style={{ gridTemplateColumns: `repeat(${cols}, minmax(0,1fr))` }}>
```

### 8.3 Font/icon/padding scaling

Implement the four helpers as a tiny TS module:

```ts
// /app/frontend/src/utils/responsive.ts
export function getScaleFactor(w: number, isLandscape: boolean): number {
  if (isLandscape) return clamp(w / 1920, 0.5, 1.2);
  if (w >= 1200) return 1.2;
  if (w >=  900) return 1.1;
  if (w >=  600) return 1.0;
  return clamp(w / 428, 0.7, 1.0);
}
export function rFont(base: number, w: number, l: boolean) {
  return clamp(base * getScaleFactor(w, l), 8, base * 2);
}
// ... rIcon, rPad
```

Use inline `style={{ fontSize: rFont(14, w, l) }}` on text-heavy responsive
components; use Tailwind classes (`text-xs sm:text-sm md:text-base`) for the
rest.

### 8.4 Mobile-portrait sentinel

```tsx
const isMobilePortrait = useMediaQuery('(max-width: 599.98px) and (orientation: portrait)');

return (
  <>
    <AppBar />
    {isMobilePortrait && breakfastStarted && <TabsRow />}
    <TableGrid />
  </>
);
```

### 8.5 Orientation lock awareness

The Flutter app supports both orientations — we mirror that. There is no
`Lock landscape` requirement, but the experience is **clearly designed for
landscape on tablets** (the AppBar fits everything; the grid is wide).

## 9. Visual parity table

For each visual element, the React equivalent must produce the same density
on these reference devices:

| Reference device | Width × Height | Expected cols | Expected card aspect |
|------------------|----------------|--------------|---------------------|
| iPhone SE (portrait) | 375 × 667 | 3 | 0.85 |
| iPhone 14 Pro (portrait) | 393 × 852 | 3 | 0.85 |
| iPad (portrait) | 810 × 1080 | 5 | 0.85 |
| iPad (landscape) | 1080 × 810 | 8 | 1.0 |
| Surface Pro (landscape) | 1368 × 912 | 10 | 1.0 |
| 1080p desktop | 1920 × 1080 | 12 | 1.0 |

The Playwright test suite (§19) will assert these counts at every reference
size.
