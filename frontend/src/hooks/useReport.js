/**
 * useReport — TanStack Query hook for the two report tabs (CR-0015 / Δ-14).
 *
 * CR-0021 (Δ-20): `type` is now part of the query key so toggling the
 *   "Include occupied durations" switch refetches with the right filter
 *   instead of serving the stale opposite-filter cache.
 */
import { useQuery } from "@tanstack/react-query";
import { fetchCurrentDate, fetchDayWise } from "@/api/reports";

export function useReport(tab, from, to, type = "waiting") {
  return useQuery({
    queryKey: ["report", tab, from, to, type],
    queryFn: () =>
      tab === "daywise"
        ? fetchDayWise(from, to, type)
        : fetchCurrentDate(from, to, type),
    enabled: !!from && !!to,
    staleTime: 30_000,
  });
}
