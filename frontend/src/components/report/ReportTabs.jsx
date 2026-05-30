/**
 * ReportTabs — green bar with white-bg / orange-text active pill (C-27, CR-0015).
 */
export default function ReportTabs({ value, onChange }) {
  const TABS = [
    { id: "current", label: "Current Date Report" },
    { id: "daywise", label: "Day Wise Report" },
  ];
  return (
    <div
      data-testid="report-tabs"
      className="flex items-stretch w-full"
      style={{ backgroundColor: "#22C55E" }}
    >
      {TABS.map((t) => {
        const active = value === t.id;
        return (
          <button
            key={t.id}
            data-testid={`report-tab-${t.id}`}
            onClick={() => onChange(t.id)}
            className="flex-1 px-4 py-3 text-sm font-semibold transition-colors"
            style={{
              backgroundColor: active ? "#FFFFFF" : "transparent",
              color: active ? "#F97316" : "#FFFFFF",
              margin: active ? "8px 8px" : "0",
              borderRadius: active ? "8px" : "0",
              boxShadow: active ? "0 1px 3px rgba(0,0,0,0.1)" : "none",
            }}
          >
            {t.label}
          </button>
        );
      })}
    </div>
  );
}
