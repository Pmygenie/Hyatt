/**
 * Phase F — Optimistic mutation hooks for the table state machine.
 *
 * Each mutation:
 *  - sends `If-Match` with the table's current `version`
 *  - on success: invalidates ['tables'] (and ['app_state'] when relevant)
 *  - on 409: shows toast "Table state changed — refreshing" + invalidates
 */
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import {
  assignTable,
  bulkUpdateCategories,
  clearTable,
  closeTable,
  createDynamicTable,
  reassignTable,
  reserveFromOccupied,
  reserveTable,
  resetApp,
  startBreakfast,
} from "@/api/mutations";

function handleError(error, queryClient) {
  const status = error?.response?.status;
  if (status === 409) {
    toast.error("Table state changed — refreshing");
    queryClient.invalidateQueries({ queryKey: ["tables"] });
    return;
  }
  const detail =
    error?.response?.data?.detail ||
    error?.response?.data?.message ||
    error?.message ||
    "Request failed";
  toast.error(typeof detail === "string" ? detail : "Request failed");
}

function invalidateAll(queryClient) {
  queryClient.invalidateQueries({ queryKey: ["tables"] });
}

// ── State machine mutators ────────────────────────────────────────────────

export function useReserveTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, payload, version }) => reserveTable(code, payload, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

export function useAssignTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, payload, version }) => assignTable(code, payload, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

export function useCloseTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, payload, version }) => closeTable(code, payload, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

export function useClearTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, version }) => clearTable(code, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

export function useReassignTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, payload, version }) => reassignTable(code, payload, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

export function useReserveFromOccupied() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ code, payload, version }) =>
      reserveFromOccupied(code, payload, version),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

// ── Dynamic table ─────────────────────────────────────────────────────────

export function useCreateDynamicTable() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ name }) => createDynamicTable(name),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

// ── Categories bulk ───────────────────────────────────────────────────────

export function useBulkUpdateCategories() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ codes, category, add }) => bulkUpdateCategories(codes, category, add),
    onSuccess: () => invalidateAll(qc),
    onError: (e) => handleError(e, qc),
  });
}

// ── App lifecycle ─────────────────────────────────────────────────────────

export function useStartBreakfast() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: () => startBreakfast(),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ["app_state"] });
      qc.invalidateQueries({ queryKey: ["tables"] });
    },
    onError: (e) => handleError(e, qc),
  });
}

export function useResetApp() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: () => resetApp(),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ["app_state"] });
      qc.invalidateQueries({ queryKey: ["tables"] });
    },
    onError: (e) => handleError(e, qc),
  });
}
