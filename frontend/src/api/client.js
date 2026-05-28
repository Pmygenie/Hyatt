/**
 * REST client.
 *
 * Phase B: only the base axios instance is wired. Per-resource clients
 * (tables, app_state, reports) land in Phase D/E.
 */
import axios from "axios";

const baseURL = `${process.env.REACT_APP_BACKEND_URL}/api`;

export const http = axios.create({
  baseURL,
  headers: { "Content-Type": "application/json" },
  timeout: 15_000,
});

/** Phase B: trivial healthcheck used by the home page sanity render. */
export async function healthz() {
  const { data } = await http.get("/healthz");
  return data;
}

/** Phase B: API discovery root. */
export async function apiRoot() {
  const { data } = await http.get("/");
  return data;
}
