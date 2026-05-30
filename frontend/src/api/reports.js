/**
 * Reports API client (CR-0015 / Δ-14).
 */
import http from "@/api/client";

export async function fetchCurrentDate(from, to) {
  const { data } = await http.get("/reports/current-date", {
    params: { from, to },
  });
  return data;
}

export async function fetchDayWise(from, to) {
  const { data } = await http.get("/reports/day-wise", {
    params: { from, to },
  });
  return data;
}

export function exportUrl(tab, from, to, format) {
  // Build the absolute URL for an export download.
  const base = process.env.REACT_APP_BACKEND_URL;
  const path = tab === "daywise" ? "day-wise" : "current-date";
  return `${base}/api/reports/${path}/export?from=${from}&to=${to}&format=${format}`;
}
