/**
 * Phase H — Category filter chips.
 *
 * Toggle membership of `active_category_filters` in app_state.
 * OR semantics within the active set (doc 06 §4.1). Only rendered
 * when `breakfast_started === true` — pre-breakfast the chips are
 * hidden because they don't apply yet.
 *
 * Persistence: `active_category_filters` lives in app_state on the
 * backend (already since Phase D). Toggling sends a PATCH /app/state.
 *
 * Mutation: optimistic via `useToggleCategoryFilter`. Server is
 * the source of truth; rollback on error.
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
            onClick={() => toggle.mutate({ category: cat, active: !active })}
            disabled={toggle.isPending}
            className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium transition-colors ${
              toggle.isPending ? "opacity-60" : ""
            }`}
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
