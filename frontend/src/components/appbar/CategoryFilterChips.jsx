/**
 * Phase H (Δ-13) — Category filter chips.
 *
 * CR-0014a polish (Δ-13a):
 *  - Optimistic store update via `useToggleCategoryFilter.onMutate`
 *    makes the click feel instant — no `disabled` / `opacity-60` fade.
 *  - Unified pill geometry: `rounded-full px-3 py-1 text-xs`.
 *
 * OR semantics within the active set (doc 06 §4.1). Only rendered
 * when `breakfast_started === true`.
 */
import useAppStore from "@/store/useAppStore";
import { useToggleCategoryFilter } from "@/hooks/useTableMutations";
import { CATEGORY_COLORS, CATEGORY_PRIORITY } from "@/utils/categories";

const LABELS = { vip: "VIP", email: "Email", complain: "Complain" };

export default function CategoryFilterChips() {
  const breakfastStarted = useAppStore((s) => s.appState?.breakfast_started);
  const activeFilters = useAppStore(
    (s) => s.appState?.active_category_filters || []
  );
  const toggle = useToggleCategoryFilter();

  if (!breakfastStarted) return null;

  return (
    <div
      data-testid="category-filter-chips"
      className="flex items-center gap-1.5 flex-wrap"
    >
      {CATEGORY_PRIORITY.map((cat) => {
        const active = activeFilters.includes(cat);
        const colors = CATEGORY_COLORS[cat];
        return (
          <button
            key={cat}
            data-testid={`category-filter-chip-${cat}`}
            data-active={active ? "true" : "false"}
            onClick={() => toggle.mutate({ category: cat, active: !active })}
            className="inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-xs font-medium"
            style={{
              backgroundColor: active ? colors.bg : "#FFFFFF",
              border: `1px solid ${active ? colors.border : "#E0E0E0"}`,
              color: "#424242",
            }}
          >
            <span
              className="inline-block rounded-full"
              style={{ width: 8, height: 8, backgroundColor: colors.dot }}
            />
            {LABELS[cat]}
          </button>
        );
      })}
    </div>
  );
}
