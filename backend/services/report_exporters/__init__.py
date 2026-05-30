"""Report exporters package — XLSX / CSV / PDF writers.

Phase I (CR-0015 / Δ-14). All writers receive the in-memory report
dict produced by `ReportsService` and stream bytes to a `BytesIO`.
"""
