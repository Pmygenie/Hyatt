/**
 * DateRangeCard — calendar icon + From / To date inputs (CR-0015).
 */
import { Calendar } from "lucide-react";

export default function DateRangeCard({ from, to, onFromChange, onToChange }) {
  return (
    <div
      data-testid="date-range-card"
      className="mx-4 mt-4 bg-white rounded-md shadow-sm border flex items-center gap-3 px-4 py-3"
      style={{ borderColor: "#E5E7EB" }}
    >
      <Calendar size={22} style={{ color: "#22C55E" }} />
      <div className="flex flex-wrap items-center gap-3 flex-1">
        <label className="text-sm font-medium text-gray-700">From:</label>
        <input
          data-testid="date-from"
          type="date"
          value={from}
          onChange={(e) => onFromChange(e.target.value)}
          max={to || undefined}
          className="border rounded-md px-3 py-1.5 text-sm bg-gray-50"
          style={{ borderColor: "#E5E7EB", color: "#111827" }}
        />
        <label className="text-sm font-medium text-gray-700 ml-2">To:</label>
        <input
          data-testid="date-to"
          type="date"
          value={to}
          onChange={(e) => onToChange(e.target.value)}
          min={from || undefined}
          className="border rounded-md px-3 py-1.5 text-sm bg-gray-50"
          style={{ borderColor: "#E5E7EB", color: "#111827" }}
        />
      </div>
    </div>
  );
}
