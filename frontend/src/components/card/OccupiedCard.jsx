import { Users } from "lucide-react";
import { formatElapsedMin } from "@/utils/time";

export default function OccupiedCard({ table, onClearClick }) {
  const guestCount = (table.adult || 0) + (table.children || 0);
  const elapsedDisplay = formatElapsedMin(table.occupied_time);
  const locationLabel = table.location_type === "indoor" ? "IN" : table.location_type === "outdoor" ? "OUT" : null;

  return (
    <div
      data-testid={`occupied-card-${table.code}`}
      className="flex flex-col h-full px-3 py-3"
    >
      {/* Header row */}
      <div className="flex items-start justify-between">
        <div className="flex items-center gap-1">
          <Users size={16} style={{ color: "#424242" }} />
          <span className="text-base font-bold" style={{ color: "#424242" }}>
            {guestCount}
          </span>
        </div>
        <span className="text-xs" style={{ color: "#424242" }}>
          {elapsedDisplay || "0 Min"}
        </span>
      </div>

      {/* Table number */}
      {table.table_number && (
        <div className="mt-0.5">
          <span className="text-xs" style={{ color: "#424242" }}>{table.table_number}</span>
        </div>
      )}

      {/* Location */}
      {locationLabel && (
        <div className="text-center mt-1">
          <span className="text-xs font-medium" style={{ color: "#424242" }}>{locationLabel}</span>
        </div>
      )}

      {/* Code badge - centered */}
      <div className="flex items-center justify-center gap-2 my-auto">
        <div
          data-testid={`code-badge-${table.code}`}
          className="px-4 py-1.5 rounded-full"
          style={{ backgroundColor: "#D0D0D0" }}
        >
          <span className="text-sm font-bold" style={{ color: "#424242" }}>
            {table.code}
          </span>
        </div>
      </div>

      {/* Clear bar */}
      <div
        data-testid={`clear-bar-${table.code}`}
        role={onClearClick ? "button" : undefined}
        tabIndex={onClearClick ? 0 : undefined}
        onClick={onClearClick}
        onKeyDown={(e) => {
          if (onClearClick && (e.key === "Enter" || e.key === " ")) {
            e.preventDefault();
            onClearClick(e);
          }
        }}
        className={`mt-auto flex items-center justify-center rounded-lg py-1.5 ${onClearClick ? "cursor-pointer hover:opacity-90" : ""}`}
        style={{ backgroundColor: "#888888" }}
      >
        <span className="text-sm font-bold text-white">Clear</span>
      </div>
    </div>
  );
}
