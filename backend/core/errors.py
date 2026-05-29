"""Domain error codes used in JSON error envelopes (see docs/15_api_blueprint.md §4)."""
from __future__ import annotations


class ErrorCode:
    validation_error = "validation_error"
    not_found = "not_found"
    stale_or_invalid_state = "stale_or_invalid_state"
    code_conflict = "code_conflict"
    bad_request = "bad_request"
    internal = "internal"
