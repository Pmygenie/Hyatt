/**
 * Public API surface — re-exports per-resource client modules.
 * Phase B: only health endpoints exist; tables/appState/reports land later.
 */
export { http, healthz, apiRoot } from "./client";
