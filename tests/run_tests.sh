#!/usr/bin/env bash
#
# run_tests.sh - Functional + unit test runner for the MATL inventory suite.
#
# Compiles the production COBOL programs and the test-harness helpers with
# GnuCOBOL (the same toolchain used by CI), then drives each program with
# seeded input, captures its output, and compares it against golden fixtures.
#
# Usage:
#   tests/run_tests.sh              # run all tests, non-zero exit on failure
#   UPDATE_GOLDEN=1 tests/run_tests.sh   # (re)generate expected_* / expected.out
#
# Requires: cobc (GnuCOBOL). See tests/README.md for details.

set -euo pipefail

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SRC_DIR="${REPO_ROOT}/src"
COPY_DIR="${REPO_ROOT}/copybooks"
HARNESS_DIR="${SCRIPT_DIR}/harness"
FIXTURES_DIR="${SCRIPT_DIR}/fixtures"

BUILD_DIR="$(mktemp -d)"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${BUILD_DIR}" "${WORK_DIR}"' EXIT

COBC="${COBC:-cobc}"
COBFLAGS=(-std=ibm -I "${COPY_DIR}")
UPDATE_GOLDEN="${UPDATE_GOLDEN:-0}"

PASS=0
FAIL=0
FAILED_TESTS=()

red()   { printf '\033[31m%s\033[0m' "$1"; }
green() { printf '\033[32m%s\033[0m' "$1"; }

if ! command -v "${COBC}" >/dev/null 2>&1; then
  echo "ERROR: GnuCOBOL compiler '${COBC}' not found on PATH." >&2
  exit 2
fi

echo "== Compiling production programs and harness helpers =="
# Production driver with INVEDIT statically linked in.
"${COBC}" -x "${COBFLAGS[@]}" -o "${BUILD_DIR}/invmain" \
    "${SRC_DIR}/INVMAIN.cbl" "${SRC_DIR}/INVEDIT.cbl"
# INVEDIT as a callable module for the unit-style test.
"${COBC}" -m "${COBFLAGS[@]}" -o "${BUILD_DIR}/INVEDIT.so" \
    "${SRC_DIR}/INVEDIT.cbl"
# Harness helpers.
for h in SEEDMAST MKTRANS DUMPMAST DUMPREJ EDITTEST; do
  "${COBC}" -x "${COBFLAGS[@]}" -o "${BUILD_DIR}/$(echo "$h" | tr '[:upper:]' '[:lower:]')" \
      "${HARNESS_DIR}/${h}.cbl"
done
export COB_LIBRARY_PATH="${BUILD_DIR}"

# ---------------------------------------------------------------------------
# report_result <name> <expected_file> <actual_file>
# ---------------------------------------------------------------------------
report_result() {
  local name="$1" expected="$2" actual="$3"
  local safe="${name//\//_}"
  if [[ "${UPDATE_GOLDEN}" == "1" ]]; then
    cp "${actual}" "${expected}"
    echo "  [update] ${name} -> $(basename "${expected}")"
    return 0
  fi
  if [[ ! -f "${expected}" ]]; then
    echo "  [$(red FAIL)] ${name}: missing golden file ${expected}"
    FAIL=$((FAIL + 1)); FAILED_TESTS+=("${name}"); return 0
  fi
  if diff -u "${expected}" "${actual}" > "${WORK_DIR}/${safe}.diff" 2>&1; then
    echo "  [$(green PASS)] ${name}"
    PASS=$((PASS + 1))
  else
    echo "  [$(red FAIL)] ${name}"
    sed 's/^/      /' "${WORK_DIR}/${safe}.diff"
    FAIL=$((FAIL + 1)); FAILED_TESTS+=("${name}")
  fi
}

# ---------------------------------------------------------------------------
# INVMAIN functional scenarios
# ---------------------------------------------------------------------------
echo
echo "== INVMAIN functional scenarios =="
for scenario_dir in "${FIXTURES_DIR}"/invmain/*/; do
  scenario="$(basename "${scenario_dir}")"
  master="${WORK_DIR}/${scenario}.master"
  trans="${WORK_DIR}/${scenario}.trans"
  rejects="${WORK_DIR}/${scenario}.rejects"
  master_dump="${WORK_DIR}/${scenario}.master.dump"
  rejects_dump="${WORK_DIR}/${scenario}.rejects.dump"

  rm -f "${master}" "${rejects}"
  # Seed a fresh indexed master from the readable seed file.
  SEEDIN="${scenario_dir}/seed.txt" INVMAST="${master}" "${BUILD_DIR}/seedmast" >/dev/null
  # Build the fixed 80-byte transaction file INVMAIN consumes.
  TRANTXT="${scenario_dir}/transactions.txt" TRANOUT="${trans}" "${BUILD_DIR}/mktrans" >/dev/null
  # Run the production driver.
  TRANSIN="${trans}" INVMAST="${master}" REJECTS="${rejects}" "${BUILD_DIR}/invmain" >/dev/null
  # Dump results into stable, readable form.
  INVMAST="${master}" MASTDUMP="${master_dump}" "${BUILD_DIR}/dumpmast"
  : > "${rejects_dump}"
  if [[ -s "${rejects}" ]]; then
    REJIN="${rejects}" REJDUMP="${rejects_dump}" "${BUILD_DIR}/dumprej"
  fi

  report_result "invmain/${scenario}/master"  "${scenario_dir}/expected_master.dump"  "${master_dump}"
  report_result "invmain/${scenario}/rejects" "${scenario_dir}/expected_rejects.dump" "${rejects_dump}"
done

# ---------------------------------------------------------------------------
# INVEDIT unit-style test
# ---------------------------------------------------------------------------
echo
echo "== INVEDIT unit tests =="
edit_actual="${WORK_DIR}/invedit.out"
EDITIN="${FIXTURES_DIR}/invedit/cases.txt" EDITOUT="${edit_actual}" "${BUILD_DIR}/edittest"
report_result "invedit/field-edits" "${FIXTURES_DIR}/invedit/expected.out" "${edit_actual}"

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo
if [[ "${UPDATE_GOLDEN}" == "1" ]]; then
  echo "Golden files updated. Review the diff and commit."
  exit 0
fi
echo "== Summary: ${PASS} passed, ${FAIL} failed =="
if (( FAIL > 0 )); then
  printf 'Failed: %s\n' "${FAILED_TESTS[*]}"
  exit 1
fi
