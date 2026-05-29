import { Users } from "lucide-react";
import { formatWaiting } from "@/utils/time";

export default function ReservedCard({ table }) {
  const guestCount = (table.adult || 0) + (table.children || 0);
  const waitingDisplay = formatWaiting(table.waiting_start_time);
  const locationLabel = table.location_type === "indoor" ? "IN" : table.location_type === "outdoor" ? "OUT" : null;

  return (
    <div
      data-testid={`reserved-card-${table.code}`}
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
          {table.reservation_time || ""}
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

      {/* Code badge - centered, with space for dots */}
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

      {/* Waiting time */}
      {waitingDisplay && (
        <div className="text-center mt-1">
          <span className="text-sm font-medium" style={{ color: "#424242" }}>
            {waitingDisplay}
          </span>
        </div>
      )}

      {/* Waiting bar */}
      <div
        data-testid={`waiting-bar-${table.code}`}
        className="mt-auto flex items-center justify-center rounded-lg py-1.5"
        style={{ backgroundColor: "#000000" }}
      >
        <span className="text-sm font-bold text-white">Waiting</span>
      </div>
    </div>
  );
}
