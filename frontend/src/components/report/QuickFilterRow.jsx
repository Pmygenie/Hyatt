/**
 * QuickFilterRow — Today | Week | ⬇ Download (CR-0015).
 */
import DownloadMenu from "@/components/report/DownloadMenu";
import { todayIso, daysAgoIso } from "@/utils/fmtTime";

export default function QuickFilterRow({ tab, from, to, onRangeChange }) {
  return (
    <div
      data-testid="quick-filter-row"
      className="mx-4 mt-3 mb-2 bg-white rounded-md border flex items-center justify-around py-2.5 divide-x"
      style={{ borderColor: "#E5E7EB" }}
    >
      <button
        data-testid="quick-today"
        onClick={() => {
          const t = todayIso();
          onRangeChange(t, t);
        }}
        className="flex-1 text-sm font-medium"
        style={{ color: "#2563EB" }}
      >
        Today
      </button>
      <button
        data-testid="quick-week"
        onClick={() => onRangeChange(daysAgoIso(6), todayIso())}
        className="flex-1 text-sm font-medium"
        style={{ color: "#2563EB" }}
      >
        Week
      </button>
      <div className="flex-1 flex justify-center">
        <DownloadMenu tab={tab} from={from} to={to} />
      </div>
    </div>
  );
}
