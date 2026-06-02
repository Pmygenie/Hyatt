# 22 — Card Design Specification

> Defines the exact visual design for all three table card states
> (Available, Reserved, Occupied) with and without category color coding.
> Based on the Flutter reference screenshots approved by the customer.
>
> **Golden rule**: Badge, "+", text, "Waiting" bar, and "Clear" bar colors
> NEVER change regardless of category assignment.

---

## 1. Color Palette

### 1.1 Base colors (no category)

| Element | Color | Hex |
|---------|-------|-----|
| Card background | Light grey | `#F5F5F5` |
| Card border | Subtle grey | `#E0E0E0` |
| Code badge (pill) background | Medium-light grey | `#D0D0D0` |
| "+" icon circle background | Medium grey | `#BDBDBD` |
| "+" icon symbol | White | `#FFFFFF` |
| All card text | Dark grey | `#424242` |
| People icon | Dark grey | `#424242` |
| "Waiting" bar background | Black | `#000000` |
| "Waiting" bar text | White | `#FFFFFF` |
| "Clear" bar background | Medium grey | `#888888` |
| "Clear" bar text | White | `#FFFFFF` |

### 1.2 Category colors

| Category | Priority | Dot color | Card background (tint) | Card border (solid) |
|----------|----------|-----------|----------------------|---------------------|
| VIP | 1 (highest) | `#4CAF50` green | `#C8E6C9` light green | `#4CAF50` green |
| Email | 2 | `#FF9800` orange | `#FFE0B2` light orange | `#FF9800` orange |
| Complain | 3 (lowest) | `#FFEB3B` yellow | `#FFF9C4` light yellow | `#FFEB3B` yellow |

### 1.3 Selection color (pre-breakfast)

| Element | Color | Hex |
|---------|-------|-----|
| Selection border (overrides category) | Blue | `#2196F3` |
| Selection checkmark badge | Blue | `#2196F3` |

---

## 2. Category Color Rules

### 2.1 What changes with categories

Only **two things** change when a table has categories:
1. **Card background** → tinted by highest-priority category
2. **Card border** → solid color of highest-priority category

### 2.2 What NEVER changes

| Element | Always |
|---------|--------|
| Code badge (pill) | `#D0D0D0` background |
| "+" icon circle | `#BDBDBD` background, white "+" |
| All card text | `#424242` dark grey |
| People icon | `#424242` dark grey |
| "Waiting" bottom bar | `#000000` black bg, `#FFFFFF` white text |
| "Clear" bottom bar | `#888888` grey bg, `#FFFFFF` white text |

### 2.3 Priority rule

When a table has multiple categories, the **highest priority** wins
for card background and border:

```
VIP (green) > Email (orange) > Complain (yellow)
```

### 2.4 Decision matrix

| Categories | Card background | Card border | Dots |
|------------|----------------|-------------|------|
| None | `#F5F5F5` grey | `#E0E0E0` grey | None |
| VIP | `#C8E6C9` green | `#4CAF50` green | ● green |
| Email | `#FFE0B2` orange | `#FF9800` orange | ● orange |
| Complain | `#FFF9C4` yellow | `#FFEB3B` yellow | ● yellow |
| VIP + Email | `#C8E6C9` green | `#4CAF50` green | ● green ● orange |
| VIP + Complain | `#C8E6C9` green | `#4CAF50` green | ● green ● yellow |
| Email + Complain | `#FFE0B2` orange | `#FF9800` orange | ● orange ● yellow |
| VIP + Email + Complain | `#C8E6C9` green | `#4CAF50` green | ● green ● orange ● yellow |

### 2.5 Category dots

- **Position**: Vertical stack, right side of card, beside the code badge
- **Size**: Small circles ~8-10px diameter
- **Order**: Top to bottom in priority order (green, orange, yellow)
- **Rule**: Only dots for assigned categories are shown

### 2.6 Pre-breakfast selection

When a table is selected (pre-breakfast multi-select):
- Border → **blue `#2196F3`** (overrides category border)
- Background → keeps its category tint (or grey if no category)
- Blue checkmark badge appears at top-right corner

---

## 3. Card Layouts

### 3.1 Available Card

```
┌──────────────────────────────┐
│  padding ~16px               │
│                              │
│      ┌────────────┐         │  Code badge: pill shape, border-radius ~20px
│      │   R#001    │   ●●●  │  Category dots (if any) beside badge
│      └────────────┘         │
│                              │
│         ╭──────╮            │  "+" icon: circle ~40-48px diameter
│         │  +   │            │
│         ╰──────╯            │
│                              │
└──────────────────────────────┘
  border-radius: ~12-16px
  shadow: rgba(0,0,0,0.08) blur 6-8px
```

### 3.2 Reserved (Waiting) Card

```
┌──────────────────────────────┐
│  👥 3           2:01 PM      │  Row 1: people icon + guest count (LEFT)
│  T5                          │         reservation_time (RIGHT)
│           OUT                │  Row 2: table_number (left, optional)
│                              │  Row 3: location_type centered (optional)
│      ┌────────────┐         │
│      │   R#008    │   ●●●  │  Row 4: code badge + category dots
│      └────────────┘         │
│       18 Min 29s             │  Row 5: waiting time (centered)
│  ┌──────────────────────┐   │
│  │      Waiting         │   │  Row 6: status bar — BLACK bg, white text
│  └──────────────────────┘   │         border-radius ~8-12px
└──────────────────────────────┘
```

### 3.3 Occupied (Seated) Card

```
┌──────────────────────────────┐
│  👥 3           0 Min        │  Row 1: people icon + guest count (LEFT)
│  T5                          │         elapsed_time "X Min" (RIGHT)
│           OUT                │  Row 2: table_number (left, optional)
│                              │  Row 3: location_type centered (optional)
│      ┌────────────┐         │
│      │   R#012    │   ●●●  │  Row 4: code badge + category dots
│      └────────────┘         │
│                              │
│  ┌──────────────────────┐   │
│  │       Clear          │   │  Row 5: action bar — GREY #888 bg, white text
│  └──────────────────────┘   │         border-radius ~8-12px
└──────────────────────────────┘
```

---

## 4. Card Dimensions and Spacing

| Property | Value |
|----------|-------|
| Card border-radius | ~12-16px |
| Card border width | 1px (no category) / 2px (with category or selected) |
| Card padding (internal) | ~16-20px all sides |
| Card shadow | `rgba(0,0,0,0.08)` offset 0 2px, blur 6-8px |
| Code badge border-radius | ~20px (pill shape) |
| Code badge horizontal padding | ~12-16px |
| Code badge vertical padding | ~6-8px |
| "+" icon diameter | ~40-48px |
| Category dot diameter | ~8-10px |
| Category dot vertical gap | ~4px between dots |
| "Waiting"/"Clear" bar border-radius | ~8-12px |
| "Waiting"/"Clear" bar width | ~90% of card width, centered |
| Status bar font size | ~18-22px, bold |
| Guest count font size | ~20-24px, bold |
| Reservation time font size | ~16-18px |
| Card aspect ratio | 1.0 (landscape) / 0.85 (portrait) |

---

## 5. Implementation Reference

```javascript
// utils/categories.js

const CATEGORY_COLORS = {
  vip:      { dot: '#4CAF50', bg: '#C8E6C9', border: '#4CAF50' },
  email:    { dot: '#FF9800', bg: '#FFE0B2', border: '#FF9800' },
  complain: { dot: '#FFEB3B', bg: '#FFF9C4', border: '#FFEB3B' },
};

const CATEGORY_PRIORITY = ['vip', 'email', 'complain'];

function getCardColors(categories) {
  if (!categories || categories.length === 0) {
    return { background: '#F5F5F5', border: '#E0E0E0' };
  }
  for (const cat of CATEGORY_PRIORITY) {
    if (categories.includes(cat)) {
      return { background: CATEGORY_COLORS[cat].bg, border: CATEGORY_COLORS[cat].border };
    }
  }
  return { background: '#F5F5F5', border: '#E0E0E0' };
}

function getCategoryDots(categories) {
  return CATEGORY_PRIORITY
    .filter(cat => categories.includes(cat))
    .map(cat => CATEGORY_COLORS[cat].dot);
}
```
