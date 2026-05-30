/**
 * DayWiseTable — 6-column compact table with sticky Date column on mobile.
 *
 * CR-0015 / C-27. Cell value colours: Avg green, Max red, Min purple — same
 * hues as Summary cards on Current Date tab for semantic consistency.
 */
import { fmtTime, displayDate } from "@/utils/fmtTime";

export default function DayWiseTable({ days }) {
  if (!days || days.length === 0) return null;
  return (
    <div
      data-testid="day-wise-table-wrap"
      className="mx-4 mt-3 bg-white rounded-md shadow-sm border overflow-x-auto"
      style={{ borderColor: "#E5E7EB" }}
    >
      <table data-testid="day-wise-table" className="w-full text-sm border-collapse">
        <thead>
          <tr style={{ backgroundColor: "#F3F4F6" }}>
            <th
              className="text-left py-3 px-4 font-semibold sticky left-0"
              style={{ color: "#111827", backgroundColor: "#F3F4F6" }}
            >
              Date
            </th>
            <th className="text-left py-3 px-4 font-semibold" style={{ color: "#111827" }}>
              Rooms
            </th>
            <th className="text-left py-3 px-4 font-semibold" style={{ color: "#111827" }}>
              Sessions
            </th>
            <th className="text-left py-3 px-4 font-semibold" style={{ color: "#111827" }}>
              Avg Time
            </th>
            <th className="text-left py-3 px-4 font-semibold" style={{ color: "#111827" }}>
              Max Time
            </th>
            <th className="text-left py-3 px-4 font-semibold" style={{ color: "#111827" }}>
              Min Time
            </th>
          </tr>
        </thead>
        <tbody>
          {days.map((d, i) => (
            <tr
              key={d.date}
              data-testid={`day-row-${d.date}`}
              style={{
                borderTop: i === 0 ? "none" : "1px solid #E5E7EB",
              }}
            >
              <td
                className="py-3 px-4 sticky left-0 bg-white font-medium"
                style={{ color: "#111827" }}
              >
                {displayDate(d.date)}
              </td>
              <td className="py-3 px-4" style={{ color: "#111827" }}>
                {d.rooms}
              </td>
              <td className="py-3 px-4" style={{ color: "#111827" }}>
                {d.sessions}
              </td>
              <td className="py-3 px-4 font-bold" style={{ color: "#16A34A" }}>
                {fmtTime(d.avg_seconds)}
              </td>
              <td className="py-3 px-4 font-bold" style={{ color: "#DC2626" }}>
                {fmtTime(d.max_seconds)}
              </td>
              <td className="py-3 px-4 font-bold" style={{ color: "#7C3AED" }}>
                {fmtTime(d.min_seconds)}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
