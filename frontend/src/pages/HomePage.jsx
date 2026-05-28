/**
 * Home page placeholder.
 *
 * Phase B: minimal "system online" view that hits /api/healthz so we can
 * verify the React → FastAPI → Mongo loop end-to-end without any business
 * logic.
 *
 * Read-only grid + dialogs land in Phase E/F.
 */
import { useEffect, useState } from "react";

import { apiRoot, healthz } from "@/api";
import { useAppStore } from "@/store/useAppStore";

export default function HomePage() {
  const backendStatus = useAppStore((s) => s.backendStatus);
  const setBackendStatus = useAppStore((s) => s.setBackendStatus);
  const [meta, setMeta] = useState(null);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const [h, root] = await Promise.all([healthz(), apiRoot()]);
        if (cancelled) return;
        setBackendStatus(h?.status === "ok" ? "ok" : "down");
        setMeta(root);
      } catch (e) {
        if (!cancelled) setBackendStatus("down");
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [setBackendStatus]);

  const statusColor =
    backendStatus === "ok"
      ? "text-emerald-600"
      : backendStatus === "down"
      ? "text-rose-600"
      : "text-slate-500";

  return (
    <div
      data-testid="home-phase-b-skeleton"
      className="min-h-screen bg-slate-50 text-slate-900 flex flex-col items-center justify-center px-6 py-10"
    >
      <div className="max-w-xl w-full bg-white shadow-sm rounded-xl border border-slate-200 p-8">
        <p className="text-xs uppercase tracking-widest text-slate-400">
          MyGenie Hostess
        </p>
        <h1 className="text-2xl font-semibold mt-1">
          Migration scaffold ready — Phase B
        </h1>
        <p className="mt-3 text-slate-600 text-sm leading-relaxed">
          The React shell, FastAPI server and MongoDB are wired together.
          Business endpoints (tables, app state, reports) land in Phases
          C&nbsp;–&nbsp;I. See <code>/app/docs/</code> for the full plan.
        </p>

        <div
          className="mt-6 grid grid-cols-2 gap-3 text-sm"
          data-testid="health-grid"
        >
          <div className="rounded-lg border border-slate-200 p-3">
            <div className="text-xs text-slate-500">Backend</div>
            <div
              className={`font-medium ${statusColor}`}
              data-testid="backend-status"
            >
              {backendStatus}
            </div>
          </div>
          <div className="rounded-lg border border-slate-200 p-3">
            <div className="text-xs text-slate-500">Version</div>
            <div className="font-medium" data-testid="backend-version">
              {meta?.version ?? "—"}
            </div>
          </div>
        </div>

        <p className="mt-6 text-xs text-slate-400">
          Read{" "}
          <code className="text-slate-500">
            /app/docs/PHASE_1_SUMMARY.md
          </code>{" "}
          for the migration roadmap.
        </p>
      </div>
    </div>
  );
}
