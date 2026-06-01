/**
 * Reports API client (CR-0015 / Δ-14).
 *
 * CR-0021 (Δ-20): `type` parameter threaded through fetchers and
 * `exportUrl`. Backend defaults to `"waiting"`; UI passes `"waiting"`
 * or `"all"` depending on the "Include occupied durations" toggle.
 */
import http from "@/api/client";

export async function fetchCurrentDate(from, to, type = "waiting") {
  const { data } = await http.get("/reports/current-date", {
    params: { from, to, type },
  });
  return data;
}

export async function fetchDayWise(from, to, type = "waiting") {
  const { data } = await http.get("/reports/day-wise", {
    params: { from, to, type },
  });
  return data;
}

export function exportUrl(tab, from, to, format, type = "waiting") {
  // Build the absolute URL for an export download.
  const base = process.env.REACT_APP_BACKEND_URL;
  const path = tab === "daywise" ? "day-wise" : "current-date";
  const params = new URLSearchParams({ from, to, format, type });
  return `${base}/api/reports/${path}/export?${params.toString()}`;
}
