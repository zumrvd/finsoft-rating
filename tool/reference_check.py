#!/usr/bin/env python3
"""Independent Python reference oracle for FinSoft Rating M1 verification.

Reads JSON datasets from ``--input <path>`` or stdin and computes validation,
name normalization, Azerbaijani collation, exact integer minor-unit grouping
(using pandas groupby when installed, or pure Python stdlib dicts otherwise),
competition ranking, and reconciliation without using any floating-point
arithmetic on monetary values.
"""

from __future__ import annotations

import argparse
from functools import cmp_to_key
import json
import re
import sys
import unicodedata
from typing import Any

try:
    import pandas as _pd  # type: ignore[import-not-found]
except ImportError:
    _pd = None


MAX_EMPLOYEE_NAME_LENGTH = 100
MISSING_STATUS_COLUMN_TOKEN = "__missing_status__"
DEFAULT_PER_ROW_CEILING_MINOR = 10_000_000

_WHITESPACE_RUN = re.compile(r"\s+")

_UPPERCASE_TO_LOWERCASE: dict[int, int] = {
    0x018F: 0x0259,  # Ə -> ə
    0x00C7: 0x00E7,  # Ç -> ç
    0x015E: 0x015F,  # Ş -> ş
    0x011E: 0x011F,  # Ğ -> ğ
    0x00D6: 0x00F6,  # Ö -> ö
    0x00DC: 0x00FC,  # Ü -> ü
    0x00C0: 0x00E0,  # À -> à
    0x00C1: 0x00E1,  # Á -> á
    0x00C2: 0x00E2,  # Â -> â
    0x00C3: 0x00E3,  # Ã -> ã
    0x00C4: 0x00E4,  # Ä -> ä
    0x00C5: 0x00E5,  # Å -> å
    0x00C8: 0x00E8,  # È -> è
    0x00C9: 0x00E9,  # É -> é
    0x00CA: 0x00EA,  # Ê -> ê
    0x00CB: 0x00EB,  # Ë -> ë
    0x00CC: 0x00EC,  # Ì -> ì
    0x00CD: 0x00ED,  # Í -> í
    0x00CE: 0x00EE,  # Î -> î
    0x00CF: 0x00EF,  # Ï -> ï
    0x00D1: 0x00F1,  # Ñ -> ñ
    0x00D2: 0x00F2,  # Ò -> ò
    0x00D3: 0x00F3,  # Ó -> ó
    0x00D4: 0x00F4,  # Ô -> ô
    0x00D5: 0x00F5,  # Õ -> õ
    0x00D9: 0x00F9,  # Ù -> ù
    0x00DA: 0x00FA,  # Ú -> ú
    0x00DB: 0x00FB,  # Û -> û
    0x00DD: 0x00FD,  # Ý -> ý
    0x0106: 0x0107,  # Ć -> ć
    0x010C: 0x010D,  # Č -> č
    0x0143: 0x0144,  # Ń -> ń
    0x015A: 0x015B,  # Ś -> ś
    0x0160: 0x0161,  # Š -> š
    0x0178: 0x00FF,  # Ÿ -> ÿ
    0x0179: 0x017A,  # Ź -> ź
    0x017B: 0x017C,  # Ż -> ż
    0x017D: 0x017E,  # Ž -> ž
    0x0218: 0x0219,  # Ș -> ș
    0x021A: 0x021B,  # Ț -> ț
    0x1E08: 0x1E09,  # Ḉ -> ḉ
}

_NON_ALPHABET_WEIGHT_OFFSET = 1000
_AZ_ALPHABET_WEIGHTS: dict[int, int] = {
    0x0041: 0, 0x0061: 0,    # A, a
    0x0042: 1, 0x0062: 1,    # B, b
    0x0043: 2, 0x0063: 2,    # C, c
    0x00C7: 3, 0x00E7: 3,    # Ç, ç
    0x0044: 4, 0x0064: 4,    # D, d
    0x0045: 5, 0x0065: 5,    # E, e
    0x018F: 6, 0x0259: 6,    # Ə, ə
    0x0046: 7, 0x0066: 7,    # F, f
    0x0047: 8, 0x0067: 8,    # G, g
    0x011E: 9, 0x011F: 9,    # Ğ, ğ
    0x0048: 10, 0x0068: 10,  # H, h
    0x0058: 11, 0x0078: 11,  # X, x
    0x0049: 12, 0x0131: 12,  # I, ı (dotless precedes dotted)
    0x0130: 13, 0x0069: 13,  # İ, i
    0x004A: 14, 0x006A: 14,  # J, j
    0x004B: 15, 0x006B: 15,  # K, k
    0x0051: 16, 0x0071: 16,  # Q, q
    0x004C: 17, 0x006C: 17,  # L, l
    0x004D: 18, 0x006D: 18,  # M, m
    0x004E: 19, 0x006E: 19,  # N, n
    0x004F: 20, 0x006F: 20,  # O, o
    0x00D6: 21, 0x00F6: 21,  # Ö, ö
    0x0050: 22, 0x0070: 22,  # P, p
    0x0052: 23, 0x0072: 23,  # R, r
    0x0053: 24, 0x0073: 24,  # S, s
    0x015E: 25, 0x015F: 25,  # Ş, ş
    0x0054: 26, 0x0074: 26,  # T, t
    0x0055: 27, 0x0075: 27,  # U, u
    0x00DC: 28, 0x00FC: 28,  # Ü, ü
    0x0056: 29, 0x0076: 29,  # V, v
    0x0059: 30, 0x0079: 30,  # Y, y
    0x005A: 31, 0x007A: 31,  # Z, z
}


def require_exact_int(value: Any, field_name: str) -> int:
    """Ensures monetary and index fields are exact Python ints, never floats."""
    if isinstance(value, bool) or not isinstance(value, int):
        raise ValueError(f"{field_name} must be an exact int, got {type(value).__name__}")
    return value


def strip_invisible_and_control(raw: str) -> str:
    if not raw:
        return ""
    out: list[str] = []
    for ch in raw:
        cp = ord(ch)
        if cp < 0x20 or cp == 0x7F or cp in (0x200B, 0x200C, 0x200D, 0xFEFF):
            continue
        if cp in (0x00A0, 0x202F):
            out.append(" ")
            continue
        out.append(ch)
    return "".join(out)


def to_nfc(raw: str) -> str:
    if not raw:
        return ""
    return unicodedata.normalize("NFC", raw)


def normalize_display_name(raw: str) -> str:
    stripped = strip_invisible_and_control(raw)
    nfc = to_nfc(stripped)
    return _WHITESPACE_RUN.sub(" ", nfc.strip())


def build_name_key(raw: str) -> str:
    normalized = normalize_display_name(raw)
    if not normalized:
        return ""

    out: list[str] = []
    previous_was_i = False
    for ch in normalized:
        cp = ord(ch)
        if cp in (0x0049, 0x0130, 0x0131, 0x0069):
            out.append("i")
            previous_was_i = True
            continue
        if cp == 0x0307 and previous_was_i:
            previous_was_i = False
            continue
        previous_was_i = False

        if 0x0041 <= cp <= 0x005A:
            out.append(chr(cp + 0x20))
            continue
        out.append(chr(_UPPERCASE_TO_LOWERCASE.get(cp, cp)))

    return to_nfc("".join(out))


def _utf16_units(text: str) -> tuple[int, ...]:
    raw_bytes = text.encode("utf-16-be")
    return tuple(
        (raw_bytes[i] << 8) | raw_bytes[i + 1]
        for i in range(0, len(raw_bytes), 2)
    )


def azerbaijani_compare(a: str, b: str) -> int:
    norm_a = normalize_display_name(a)
    norm_b = normalize_display_name(b)

    min_len = min(len(norm_a), len(norm_b))
    for i in range(min_len):
        w_a = _AZ_ALPHABET_WEIGHTS.get(ord(norm_a[i]), _NON_ALPHABET_WEIGHT_OFFSET + ord(norm_a[i]))
        w_b = _AZ_ALPHABET_WEIGHTS.get(ord(norm_b[i]), _NON_ALPHABET_WEIGHT_OFFSET + ord(norm_b[i]))
        if w_a != w_b:
            return -1 if w_a < w_b else 1

    if len(norm_a) != len(norm_b):
        return -1 if len(norm_a) < len(norm_b) else 1

    units_a = _utf16_units(norm_a)
    units_b = _utf16_units(norm_b)
    if units_a < units_b:
        return -1
    if units_a > units_b:
        return 1
    return 0


def _is_confirmed_with_reason(resolutions: dict[str, dict[str, Any]], issue_id: str) -> bool:
    res = resolutions.get(issue_id)
    if res is None:
        return False
    return bool(res.get("confirmed")) and bool(str(res.get("reason", "")).strip())


def _is_exclusion_resolution(res: dict[str, Any] | None) -> bool:
    if res is None:
        return False
    return (
        bool(res.get("excludeRow"))
        and bool(res.get("confirmed"))
        and bool(str(res.get("reason", "")).strip())
    )


def _issue(code: str, severity: str, issue_id: str) -> dict[str, Any]:
    return {"id": issue_id, "code": code, "severity": severity}


def _confirmable_issue(
    code: str,
    issue_id: str,
    resolutions: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    return {
        "id": issue_id,
        "code": code,
        "severity": "needsConfirmation",
        "isResolved": _is_confirmed_with_reason(resolutions, issue_id),
    }


def _aggregate_approved_sales(
    approved_sales: list[dict[str, Any]],
) -> dict[str, tuple[int, int]]:
    """Sums integer minor units per employeeId using pandas if installed, else dict."""
    if not approved_sales:
        return {}

    if _pd is not None:
        df = _pd.DataFrame(
            {
                "employeeId": [sale["employeeId"] for sale in approved_sales],
                "amountMinor": [
                    require_exact_int(sale["amountMinor"], "amountMinor")
                    for sale in approved_sales
                ],
            }
        )
        grouped = df.groupby("employeeId", sort=False)["amountMinor"].agg(["sum", "count"])
        result: dict[str, tuple[int, int]] = {}
        for emp_id, row in grouped.iterrows():
            result[str(emp_id)] = (int(row["sum"]), int(row["count"]))
        return result

    aggregates: dict[str, tuple[int, int]] = {}
    for sale in approved_sales:
        emp_id = str(sale["employeeId"])
        amount = require_exact_int(sale["amountMinor"], "amountMinor")
        prev_total, prev_count = aggregates.get(emp_id, (0, 0))
        aggregates[emp_id] = (prev_total + amount, prev_count + 1)
    return aggregates


def _check_ranking_invariants(
    ranked_rows: list[dict[str, Any]],
    employees: list[dict[str, Any]],
    approved_sales: list[dict[str, Any]],
    allow_zero_sale_active: bool,
) -> bool:
    if ranked_rows:
        if ranked_rows[0]["rank"] != 1:
            return False
        for i in range(1, len(ranked_rows)):
            prev = ranked_rows[i - 1]
            curr = ranked_rows[i]
            if curr["totalMinor"] > prev["totalMinor"]:
                return False
            if curr["totalMinor"] == prev["totalMinor"]:
                if curr["rank"] != prev["rank"]:
                    return False
            else:
                if curr["rank"] != i + 1:
                    return False

    seen_ids: set[str] = set()
    for row in ranked_rows:
        emp_id = row["employeeId"]
        if emp_id in seen_ids:
            return False
        seen_ids.add(emp_id)
        if not row["isActive"] and row["approvedRowCount"] <= 0:
            return False
        if not allow_zero_sale_active and row["isActive"] and row["approvedRowCount"] <= 0:
            return False

    if allow_zero_sale_active:
        for emp in employees:
            if emp["isActive"] and emp["id"] not in seen_ids:
                return False
    else:
        active_ids = {emp["id"] for emp in employees if emp["isActive"]}
        for sale in approved_sales:
            if sale["employeeId"] in active_ids and sale["employeeId"] not in seen_ids:
                return False

    return True


def evaluate_dataset(dataset: dict[str, Any]) -> dict[str, Any]:
    dataset_id = str(dataset["datasetId"])
    roster_raw = dataset["roster"]
    settings_raw = dataset["settings"]
    day_raw = dataset["dayInput"]

    # Normalize roster employees and aliases identically to domain constructors.
    employees: list[dict[str, Any]] = []
    employees_by_id: dict[str, dict[str, Any]] = {}
    employees_by_external_id: dict[str, list[dict[str, Any]]] = {}
    active_direct_name_count: dict[str, int] = {}
    active_by_name_key: dict[str, dict[str, dict[str, Any]]] = {}
    inactive_by_name_key: dict[str, dict[str, dict[str, Any]]] = {}

    issues: list[dict[str, Any]] = []

    for emp_raw in roster_raw.get("employees", []):
        emp_id = str(emp_raw["id"])
        full_name = normalize_display_name(str(emp_raw["fullName"]))
        ext_id = emp_raw.get("externalId")
        is_active = bool(emp_raw["isActive"])
        emp = {
            "id": emp_id,
            "fullName": full_name,
            "externalId": ext_id,
            "isActive": is_active,
            "nameKey": build_name_key(full_name),
        }
        employees.append(emp)
        employees_by_id[emp_id] = emp

        trimmed_ext = ext_id.strip() if isinstance(ext_id, str) else None
        if trimmed_ext:
            employees_by_external_id.setdefault(trimmed_ext, []).append(emp)

        key = emp["nameKey"]
        if is_active:
            active_direct_name_count[key] = active_direct_name_count.get(key, 0) + 1
            active_by_name_key.setdefault(key, {})[emp_id] = emp
        else:
            inactive_by_name_key.setdefault(key, {})[emp_id] = emp

    alias_targets_by_key: dict[str, set[str]] = {}
    for alias_raw in roster_raw.get("aliases", []):
        alias_name = normalize_display_name(str(alias_raw["aliasName"]))
        target_id = str(alias_raw["employeeId"])
        key = build_name_key(alias_name)
        alias_targets_by_key.setdefault(key, set()).add(target_id)
        target = employees_by_id.get(target_id)
        if target is not None:
            if target["isActive"]:
                active_by_name_key.setdefault(key, {})[target_id] = target
            else:
                inactive_by_name_key.setdefault(key, {})[target_id] = target

    ambiguous_keys: set[str] = set()
    for key, count in active_direct_name_count.items():
        if count > 1:
            ambiguous_keys.add(key)
    for key, target_ids in alias_targets_by_key.items():
        if len(target_ids) > 1:
            ambiguous_keys.add(key)

    for key in sorted(ambiguous_keys):
        issues.append(
            _issue(
                "ambiguousEmployeeMatch",
                "blocking",
                f"ambiguousEmployeeMatch:roster:{key}",
            )
        )

    approved_statuses = {
        str(token).strip().lower()
        for token in settings_raw.get("approvedStatuses", ["approved"])
    }
    per_row_ceiling_minor = require_exact_int(
        settings_raw.get("perRowCeilingMinor", DEFAULT_PER_ROW_CEILING_MINOR),
        "perRowCeilingMinor",
    )
    flag_zero_amounts = bool(settings_raw.get("flagZeroAmounts", True))
    allow_zero_sale_active = bool(settings_raw.get("allowZeroSaleActiveEmployees", True))
    resolutions: dict[str, dict[str, Any]] = {
        str(k): dict(v) for k, v in settings_raw.get("resolutions", {}).items()
    }

    flags = day_raw.get("structuralFlags", {})
    if (
        flags.get("hiddenSheets")
        or flags.get("hiddenRows")
        or flags.get("hiddenColumns")
    ):
        issues.append(
            _confirmable_issue(
                "hiddenStructure",
                "hiddenStructure:global",
                resolutions,
            )
        )
    if flags.get("activeFilters") or flags.get("mergedCellsInData"):
        issues.append(
            _confirmable_issue(
                "activeFilterOrMergedCells",
                "activeFilterOrMergedCells:global",
                resolutions,
            )
        )
    missing_status_column = bool(flags.get("missingStatusColumn", False))
    if missing_status_column:
        issues.append(
            _confirmable_issue(
                "missingStatusColumn",
                "missingStatusColumn:global",
                resolutions,
            )
        )

    raw_rows = list(day_raw.get("rows", []))
    blank_count = 0
    total_row_count = 0
    rejected_count = 0
    file_reported_total: int | None = None
    data_rows: list[dict[str, Any]] = []

    for row in raw_rows:
        row_index = require_exact_int(row["rowIndex"], "rowIndex")
        kind = row["kind"]
        has_uncached = bool(row.get("hasUncachedFormula", False))
        amount_raw = row.get("amountMinor")
        amount_minor = (
            require_exact_int(amount_raw, "amountMinor")
            if amount_raw is not None
            else None
        )

        if kind == "blank":
            blank_count += 1
        elif kind == "totalOrSubtotal":
            total_row_count += 1
            if has_uncached:
                issues.append(
                    _issue("uncachedFormula", "blocking", f"uncachedFormula:row:{row_index}")
                )
            elif amount_minor is None:
                issues.append(
                    _issue("unparseableAmount", "blocking", f"unparseableAmount:row:{row_index}")
                )
            elif file_reported_total is None:
                file_reported_total = amount_minor
            elif amount_minor != file_reported_total:
                issues.append(
                    _issue("totalRowMismatch", "blocking", f"totalRowMismatch:row:{row_index}")
                )
        elif kind == "invalidStructure":
            rejected_count += 1
            if has_uncached:
                issues.append(
                    _issue("uncachedFormula", "blocking", f"uncachedFormula:row:{row_index}")
                )
            elif row.get("parseFailureCode") is not None:
                issues.append(
                    _issue("unparseableAmount", "blocking", f"unparseableAmount:row:{row_index}")
                )
            else:
                issues.append(
                    _issue("invalidRowStructure", "blocking", f"invalidRowStructure:row:{row_index}")
                )
        elif kind == "data":
            data_rows.append(row)
        else:
            raise ValueError(f"Unknown row kind: {kind}")

    if not data_rows:
        issues.append(
            _confirmable_issue("emptyDataFile", "emptyDataFile:global", resolutions)
        )

    valid_date_rows: list[dict[str, Any]] = []
    distinct_dates: set[str] = set()
    for row in data_rows:
        row_index = require_exact_int(row["rowIndex"], "rowIndex")
        row_date = row.get("date")
        if row_date is None:
            rejected_count += 1
            if bool(row.get("hasUncachedFormula", False)) and row.get("rawDateText") is None:
                issues.append(
                    _issue("uncachedFormula", "blocking", f"uncachedFormula:row:{row_index}")
                )
            else:
                issues.append(
                    _issue("unparseableDate", "blocking", f"unparseableDate:row:{row_index}")
                )
            continue
        distinct_dates.add(str(row_date))
        valid_date_rows.append(row)

    selected_date = day_raw.get("selectedDate")
    effective_date: str | None
    if selected_date is not None:
        effective_date = str(selected_date)
    elif len(distinct_dates) == 1:
        effective_date = next(iter(distinct_dates))
    elif len(distinct_dates) > 1:
        effective_date = None
        issues.append(
            _issue("multipleDatesPresent", "blocking", "multipleDatesPresent:global")
        )
        rejected_count += len(valid_date_rows)
    else:
        effective_date = None
        if not data_rows:
            issues.append(
                _issue("missingDateSelection", "blocking", "missingDateSelection:global")
            )

    excluded_date_count = 0
    date_matched_rows: list[dict[str, Any]] = []
    if effective_date is not None:
        for row in valid_date_rows:
            if str(row["date"]) != effective_date:
                excluded_date_count += 1
            else:
                date_matched_rows.append(row)

    excluded_status_count = 0
    status_exclusion_counts: dict[str, int] = {}
    status_approved_rows: list[tuple[dict[str, Any], str]] = []

    for row in date_matched_rows:
        if missing_status_column:
            status_approved_rows.append((row, MISSING_STATUS_COLUMN_TOKEN))
            continue
        status_label = str(row.get("status") or "").strip().lower()
        if status_label not in approved_statuses:
            excluded_status_count += 1
            status_exclusion_counts[status_label] = (
                status_exclusion_counts.get(status_label, 0) + 1
            )
            continue
        status_approved_rows.append((row, status_label))

    approved_count = 0
    user_excluded_count = 0
    user_excluded_amount = 0
    approved_sales: list[dict[str, Any]] = []
    seen_sale_ids: dict[str, int] = {}
    seen_duplicate_keys: dict[tuple[str, str, str, int], int] = {}

    for row, normalized_status in status_approved_rows:
        row_index = require_exact_int(row["rowIndex"], "rowIndex")
        if bool(row.get("hasUncachedFormula", False)):
            rejected_count += 1
            issues.append(
                _issue("uncachedFormula", "blocking", f"uncachedFormula:row:{row_index}")
            )
            continue

        amount_raw = row.get("amountMinor")
        if amount_raw is None:
            rejected_count += 1
            issues.append(
                _issue("unparseableAmount", "blocking", f"unparseableAmount:row:{row_index}")
            )
            continue
        amount_minor = require_exact_int(amount_raw, "amountMinor")

        # Employee resolution.
        resolved: dict[str, Any] | None = None
        ext_raw = row.get("employeeExternalId")
        trimmed_ext = ext_raw.strip() if isinstance(ext_raw, str) else ""
        if trimmed_ext:
            matches = employees_by_external_id.get(trimmed_ext, [])
            if len(matches) > 1:
                rejected_count += 1
                issues.append(
                    _issue(
                        "ambiguousEmployeeMatch",
                        "blocking",
                        f"ambiguousEmployeeMatch:row:{row_index}",
                    )
                )
                continue
            if len(matches) == 1:
                resolved = matches[0]
        else:
            normalized_name = normalize_display_name(str(row.get("employeeName") or ""))
            if not normalized_name:
                rejected_count += 1
                issues.append(
                    _issue(
                        "missingEmployeeName",
                        "blocking",
                        f"missingEmployeeName:row:{row_index}",
                    )
                )
                continue
            if len(normalized_name) > MAX_EMPLOYEE_NAME_LENGTH:
                rejected_count += 1
                issues.append(
                    _issue(
                        "employeeNameTooLong",
                        "blocking",
                        f"employeeNameTooLong:row:{row_index}",
                    )
                )
                continue

            name_key = build_name_key(normalized_name)
            active_matches = list(active_by_name_key.get(name_key, {}).values())
            if len(active_matches) > 1:
                rejected_count += 1
                issues.append(
                    _issue(
                        "ambiguousEmployeeMatch",
                        "blocking",
                        f"ambiguousEmployeeMatch:row:{row_index}",
                    )
                )
                continue
            if len(active_matches) == 1:
                resolved = active_matches[0]
            else:
                inactive_matches = list(inactive_by_name_key.get(name_key, {}).values())
                if len(inactive_matches) > 1:
                    rejected_count += 1
                    issues.append(
                        _issue(
                            "ambiguousEmployeeMatch",
                            "blocking",
                            f"ambiguousEmployeeMatch:row:{row_index}",
                        )
                    )
                    continue
                if len(inactive_matches) == 1:
                    resolved = inactive_matches[0]

        if resolved is None:
            unresolved_issue_id = f"unresolvedEmployee:row:{row_index}"
            res = resolutions.get(unresolved_issue_id)
            if _is_exclusion_resolution(res):
                user_excluded_count += 1
                user_excluded_amount += amount_minor
                continue
            if (
                res is not None
                and bool(res.get("confirmed"))
                and res.get("mappedEmployeeId") is not None
            ):
                mapped = employees_by_id.get(str(res["mappedEmployeeId"]))
                if mapped is not None:
                    resolved = mapped
            if resolved is None:
                rejected_count += 1
                issues.append(
                    _issue("unresolvedEmployee", "blocking", unresolved_issue_id)
                )
                continue

        excluded_by_confirmation_flag = False
        if not resolved["isActive"]:
            issue_id = f"inactiveEmployeeWithSales:row:{row_index}"
            issues.append(
                _confirmable_issue("inactiveEmployeeWithSales", issue_id, resolutions)
            )
            if _is_exclusion_resolution(resolutions.get(issue_id)):
                excluded_by_confirmation_flag = True

        if amount_minor < 0:
            issue_id = f"negativeAmount:row:{row_index}"
            issues.append(
                _confirmable_issue("negativeAmount", issue_id, resolutions)
            )
            if not excluded_by_confirmation_flag and _is_exclusion_resolution(
                resolutions.get(issue_id)
            ):
                excluded_by_confirmation_flag = True
        elif amount_minor == 0 and flag_zero_amounts:
            issue_id = f"zeroAmount:row:{row_index}"
            issues.append(_confirmable_issue("zeroAmount", issue_id, resolutions))
            if not excluded_by_confirmation_flag and _is_exclusion_resolution(
                resolutions.get(issue_id)
            ):
                excluded_by_confirmation_flag = True

        if amount_minor > per_row_ceiling_minor:
            issue_id = f"overRowCeiling:row:{row_index}"
            issues.append(
                _confirmable_issue("overRowCeiling", issue_id, resolutions)
            )
            if not excluded_by_confirmation_flag and _is_exclusion_resolution(
                resolutions.get(issue_id)
            ):
                excluded_by_confirmation_flag = True

        sale_id_raw = row.get("saleId")
        trimmed_sale_id = sale_id_raw.strip() if isinstance(sale_id_raw, str) else ""
        canonical_sale_id = trimmed_sale_id if trimmed_sale_id else None
        if canonical_sale_id is not None:
            if canonical_sale_id in seen_sale_ids:
                rejected_count += 1
                issues.append(
                    _issue(
                        "repeatedSaleId",
                        "blocking",
                        f"repeatedSaleId:row:{row_index}",
                    )
                )
                continue
            seen_sale_ids[canonical_sale_id] = row_index

        if excluded_by_confirmation_flag:
            user_excluded_count += 1
            user_excluded_amount += amount_minor
            continue

        assert effective_date is not None
        dup_key = (resolved["id"], effective_date, normalized_status, amount_minor)
        if dup_key in seen_duplicate_keys:
            issue_id = f"possibleDuplicateRow:row:{row_index}"
            issues.append(
                _confirmable_issue("possibleDuplicateRow", issue_id, resolutions)
            )
            if _is_exclusion_resolution(resolutions.get(issue_id)):
                user_excluded_count += 1
                user_excluded_amount += amount_minor
                continue
        else:
            seen_duplicate_keys[dup_key] = row_index

        approved_count += 1
        approved_sales.append(
            {
                "employeeId": resolved["id"],
                "amountMinor": amount_minor,
            }
        )

    row_accounting = {
        "rowsRead": len(raw_rows),
        "approvedCount": approved_count,
        "excludedStatusCount": excluded_status_count,
        "excludedDateCount": excluded_date_count,
        "blankCount": blank_count,
        "rejectedCount": rejected_count,
        "userExcludedCount": user_excluded_count,
        "totalRowCount": total_row_count,
    }

    has_blocking_validation = any(i["severity"] == "blocking" for i in issues)
    if has_blocking_validation:
        ranked_rows: list[dict[str, Any]] = []
        grand_total_minor = 0
        can_export = False
    else:
        aggregates = _aggregate_approved_sales(approved_sales)
        if allow_zero_sale_active:
            for emp in employees:
                if emp["isActive"] and emp["id"] not in aggregates:
                    aggregates[emp["id"]] = (0, 0)

        entry_list: list[tuple[dict[str, Any], int, int]] = [
            (employees_by_id[emp_id], total_minor, count)
            for emp_id, (total_minor, count) in aggregates.items()
        ]

        def _compare_entries(
            a: tuple[dict[str, Any], int, int],
            b: tuple[dict[str, Any], int, int],
        ) -> int:
            if a[1] != b[1]:
                return -1 if a[1] > b[1] else 1
            name_cmp = azerbaijani_compare(a[0]["fullName"], b[0]["fullName"])
            if name_cmp != 0:
                return name_cmp
            units_a = _utf16_units(a[0]["id"])
            units_b = _utf16_units(b[0]["id"])
            if units_a < units_b:
                return -1
            if units_a > units_b:
                return 1
            return 0

        entry_list.sort(key=cmp_to_key(_compare_entries))

        ranked_rows = []
        current_rank = 1
        for idx, (emp, total_minor, count) in enumerate(entry_list):
            if idx > 0 and total_minor != entry_list[idx - 1][1]:
                current_rank = idx + 1
            ranked_rows.append(
                {
                    "rank": current_rank,
                    "employeeId": emp["id"],
                    "displayName": emp["fullName"],
                    "totalMinor": total_minor,
                    "approvedRowCount": count,
                    "isActive": emp["isActive"],
                }
            )

        approved_input_sum = (
            sum(sale["amountMinor"] for sale in approved_sales) + user_excluded_amount
        )
        ranking_total_sum = sum(row["totalMinor"] for row in ranked_rows)
        grand_total_minor = ranking_total_sum

        row_balanced = row_accounting["rowsRead"] == (
            row_accounting["approvedCount"]
            + row_accounting["excludedStatusCount"]
            + row_accounting["excludedDateCount"]
            + row_accounting["blankCount"]
            + row_accounting["rejectedCount"]
            + row_accounting["userExcludedCount"]
            + row_accounting["totalRowCount"]
        )
        money_balanced = approved_input_sum == (ranking_total_sum + user_excluded_amount)
        file_total_matched = (
            True
            if file_reported_total is None
            else (file_reported_total == approved_input_sum)
        )
        if not file_total_matched:
            issues.append(
                _issue("totalRowMismatch", "blocking", "totalRowMismatch:reconcile")
            )
        invariants_passed = _check_ranking_invariants(
            ranked_rows,
            employees,
            approved_sales,
            allow_zero_sale_active,
        )

        has_unconfirmed = any(
            i["severity"] == "needsConfirmation" and not i.get("isResolved", False)
            for i in issues
        )
        has_blocking = any(i["severity"] == "blocking" for i in issues)
        can_export = (
            effective_date is not None
            and row_balanced
            and money_balanced
            and file_total_matched
            and invariants_passed
            and not has_blocking
            and not has_unconfirmed
        )

    blocking_issue_codes = [
        i["code"] for i in issues if i["severity"] == "blocking"
    ]

    return {
        "datasetId": dataset_id,
        "canExport": can_export,
        "grandTotalMinor": grand_total_minor,
        "rowAccounting": row_accounting,
        "statusExclusionCounts": status_exclusion_counts,
        "blockingIssueCodes": blocking_issue_codes,
        "rankedRows": ranked_rows,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Independent Python reference oracle for FinSoft Rating."
    )
    parser.add_argument(
        "--input",
        help="Path to UTF-8 JSON file containing {datasets: [...]}. Defaults to stdin.",
    )
    args = parser.parse_args(argv)

    if args.input:
        with open(args.input, "r", encoding="utf-8-sig") as fh:
            payload = json.load(fh)
    else:
        raw_stdin = sys.stdin.buffer.read().decode("utf-8-sig")
        payload = json.loads(raw_stdin)

    datasets = payload.get("datasets", [])
    results = [evaluate_dataset(ds) for ds in datasets]
    sys.stdout.write(json.dumps(results, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
