import { BarChart3 } from "lucide-react";
import useAppStore from "@/store/useAppStore";
import {
  StartBreakfastButton,
  ResetButton,
} from "@/components/controls/LifecycleButtons";

export default function AppBar() {
  const breakfastStarted = useAppStore((s) => s.appState?.breakfast_started);

  return (
    <header
      data-testid="app-bar"
      className="sticky top-0 z-50 flex items-center justify-between px-4 py-3"
      style={{ backgroundColor: "#FFFFFF", borderBottom: "1px solid #E0E0E0" }}
    >
      <div className="flex items-center gap-3">
        <div
          data-testid="app-logo"
          className="flex items-center justify-center rounded-lg"
          style={{ width: 36, height: 36, backgroundColor: "#424242" }}
        >
          <span className="text-white font-bold text-sm">MG</span>
        </div>
        <span className="text-base font-semibold" style={{ color: "#424242" }}>
          MyGenie Hostess
        </span>
      </div>

      <div className="flex items-center gap-2">
        {breakfastStarted ? <ResetButton /> : <StartBreakfastButton />}
        <button
          data-testid="report-btn"
          className="flex items-center justify-center rounded-lg p-2 hover:bg-gray-100 transition-colors"
          title="Reports"
        >
          <BarChart3 size={22} style={{ color: "#2196F3" }} />
        </button>
      </div>
    </header>
  );
}
