/**
 * Phase H — Status mode tabs (All / Not Arrived / Waiting / Seated).
 *
 * Client-only state (C-22). Single active tab; null = "All" (no tab
 * highlighted in the toggled-on style — the "All" pill is the visible
 * representation of the null state).
 *
 * Responsive: at <md the row is horizontally scrollable so all 4 pills
 * stay reachable even on narrow screens.
 */
import useAppStore from "@/store/useAppStore";

const MODES = [
  { id: null, label: "All" },
  { id: "Not Arrived", label: "Not Arrived" },
  { id: "Waiting", label: "Waiting" },
  { id: "Seated", label: "Seated" },
];

export default function ModeTabs() {
  const selectedMode = useAppStore((s) => s.selectedMode);
  const setSelectedMode = useAppStore((s) => s.setSelectedMode);

  return (
    <div
      data-testid="mode-tabs"
      className="flex items-center gap-1 overflow-x-auto no-scrollbar"
    >
      {MODES.map((m) => {
        const active = selectedMode === m.id;
        const testId = `mode-tab-${(m.id ?? "all")
          .toString()
          .toLowerCase()
          .replace(/\s+/g, "-")}`;
        return (
          <button
            key={String(m.id)}
            data-testid={testId}
            onClick={() => setSelectedMode(m.id)}
            className={`whitespace-nowrap rounded-full px-3 py-1 text-xs font-medium transition-colors ${
              active
                ? "text-white"
                : "text-[#424242] hover:bg-gray-100"
            }`}
            style={{
              backgroundColor: active ? "#424242" : "transparent",
              border: active ? "1px solid #424242" : "1px solid #E0E0E0",
            }}
          >
            {m.label}
          </button>
        );
      })}
    </div>
  );
}
