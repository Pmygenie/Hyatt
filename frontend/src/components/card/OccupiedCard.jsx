import { Users, MessageSquare } from "lucide-react";
import { formatElapsedMin } from "@/utils/time";

export default function OccupiedCard({ table, onClearClick }) {
  const guestCount = (table.adult || 0) + (table.children || 0);
  const elapsedDisplay = formatElapsedMin(table.occupied_time);
  const locationLabel =
    table.location_type === "indoor"
      ? "IN"
      : table.location_type === "outdoor"
      ? "OUT"
      : null;
  const hasComment = !!table.comments?.trim();

  return (
    <div
      data-testid={`occupied-card-${table.code}`}
      className="flex flex-col h-full px-3 py-2 overflow-hidden"
    >
      {/* Row 1: people count + elapsed time */}
      <div className="flex items-start justify-between min-w-0">
        <div className="flex items-center gap-1 min-w-0">
          <Users size={14} style={{ color: "#424242" }} />
          <span
            className="text-sm font-bold truncate"
            style={{ color: "#424242" }}
          >
            {guestCount}
          </span>
        </div>
        <span
          className="text-[10px] truncate ml-1"
          style={{ color: "#424242" }}
        >
          {elapsedDisplay || "0 Min"}
        </span>
      </div>

      {/* Row 2: table_number (left) + comment icon (right) — CR-0011 Q-B */}
      <div className="flex items-center justify-between min-w-0 mt-0.5 min-h-[14px]">
        <span
          className="text-[10px] truncate"
          style={{ color: "#424242" }}
        >
          {table.table_number || ""}
        </span>
        {hasComment && (
          <MessageSquare
            data-testid={`comment-icon-${table.code}`}
            size={12}
            style={{ color: "#6B7280" }}
          />
        )}
      </div>

      {/* Location (compact) */}
      {locationLabel && (
        <div className="text-center mt-0.5">
          <span
            className="text-[10px] font-medium"
            style={{ color: "#424242" }}
          >
            {locationLabel}
          </span>
        </div>
      )}

      {/* Code badge — centered */}
      <div className="flex items-center justify-center my-auto min-h-0">
        <div
          data-testid={`code-badge-${table.code}`}
          className="px-3 py-1 rounded-full max-w-full"
          style={{ backgroundColor: "#D0D0D0" }}
        >
          <span
            className="text-xs font-bold truncate block"
            style={{ color: "#424242" }}
          >
            {table.code}
          </span>
        </div>
      </div>

      {/* Clear bar pinned to bottom */}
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
        className={`mt-auto flex items-center justify-center rounded-lg py-1 ${
          onClearClick ? "cursor-pointer hover:opacity-90" : ""
        }`}
        style={{ backgroundColor: "#888888" }}
      >
        <span className="text-xs font-bold text-white">Clear</span>
      </div>
    </div>
  );
}
