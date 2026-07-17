#!/usr/bin/env bash
#
# MATL characterization-test baseline (MATL-01).
#
# Compiles INVMAIN/INVEDIT/INVRPT unmodified with GnuCOBOL and runs
# golden-file tests against them. File assignment is adapted for POSIX
# via GnuCOBOL's DD_* environment-variable mapping (the equivalent of
# the JCL DD statements) -- no program logic is changed.
#
#   ./tests/run_tests.sh            run the tests
#   UPDATE_GOLDEN=1 ./tests/run_tests.sh   regenerate golden files
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TESTS="$ROOT/tests"
WORK="$TESTS/work"
GOLDEN="$TESTS/golden"
COBC_FLAGS=(-std=ibm -I "$ROOT/copybooks")

rm -rf "$WORK"
mkdir -p "$WORK/bin" "$WORK/fixtures" "$WORK/out"

echo "== compile (GnuCOBOL, -std=ibm, programs unmodified)"
cobc -x "${COBC_FLAGS[@]}" -o "$WORK/bin/invmain" \
    "$ROOT/src/INVMAIN.cbl" "$ROOT/src/INVEDIT.cbl"
cobc -x "${COBC_FLAGS[@]}" -o "$WORK/bin/invrpt" "$ROOT/src/INVRPT.cbl"
cobc -x "${COBC_FLAGS[@]}" -o "$WORK/bin/edtdrv" \
    "$TESTS/harness/EDTDRV.cbl" "$ROOT/src/INVEDIT.cbl"
cobc -x "${COBC_FLAGS[@]}" -o "$WORK/bin/mstload" "$TESTS/harness/MSTLOAD.cbl"
cobc -x "${COBC_FLAGS[@]}" -o "$WORK/bin/mstdump" "$TESTS/harness/MSTDUMP.cbl"

echo "== generate fixtures"
python3 "$TESTS/harness/make_fixtures.py" "$WORK/fixtures" \
    "$ROOT/data/sample_transactions.dat"

seed_master() {
    rm -f "$WORK/out/master.dat"
    DD_SEEDIN="$WORK/fixtures/master_seed.txt" \
    DD_INVMAST="$WORK/out/master.dat" \
        "$WORK/bin/mstload"
}

dump_master() {  # $1 = output prefix
    DD_INVMAST="$WORK/out/master.dat" \
    DD_EXTOUT="$WORK/out/$1.extract" \
    DD_DMPOUT="$WORK/out/$1.dump" \
        "$WORK/bin/mstdump"
}

FAILURES=0
check() {  # $1 = test name, $2 = actual file
    local name="$1" actual="$2" golden="$GOLDEN/$1.golden"
    if [ "${UPDATE_GOLDEN:-0}" = "1" ]; then
        cp "$actual" "$golden"
        echo "UPDATED  $name"
    elif diff -u "$golden" "$actual" > "$WORK/out/$name.diff" 2>&1; then
        echo "PASS     $name"
    else
        echo "FAIL     $name (see diff below)"
        cat "$WORK/out/$name.diff"
        FAILURES=$((FAILURES + 1))
    fi
}

echo "== T1: INVEDIT edit rules (tran type, part, quantity, hazmat, date)"
DD_EDTIN="$WORK/fixtures/edit_cases.dat" \
DD_EDTOUT="$WORK/out/edit_results.txt" \
    "$WORK/bin/edtdrv"
check edit_results "$WORK/out/edit_results.txt"

echo "== T2: INVMAIN posting semantics with data/sample_transactions.dat"
seed_master
DD_TRANSIN="$WORK/fixtures/sample_fixed.dat" \
DD_INVMAST="$WORK/out/master.dat" \
DD_REJECTS="$WORK/out/sample.rejects" \
    "$WORK/bin/invmain" > "$WORK/out/sample.counts"
dump_master sample
check sample_counts "$WORK/out/sample.counts"
check sample_rejects "$WORK/out/sample.rejects"
check sample_master_after "$WORK/out/sample.dump"

echo "== T3: INVRPT reorder selection (on-hand + on-order < reorder point)"
DD_INVMAST="$WORK/out/master.dat" \
DD_RPTOUT="$WORK/out/report.txt" \
    "$WORK/bin/invrpt"
check report "$WORK/out/report.txt"

echo "== T4: INVMAIN reject paths (not-on-master, edit failures, A-to-zero)"
seed_master
DD_TRANSIN="$WORK/fixtures/posting_extra.dat" \
DD_INVMAST="$WORK/out/master.dat" \
DD_REJECTS="$WORK/out/extra.rejects" \
    "$WORK/bin/invmain" > "$WORK/out/extra.counts"
dump_master extra
check extra_counts "$WORK/out/extra.counts"
check extra_rejects "$WORK/out/extra.rejects"
check extra_master_after "$WORK/out/extra.dump"

echo "== T5: weekly ERP extract layout (200-byte INVMAST image)"
size=$(stat -c%s "$WORK/out/extra.extract")
if [ $((size % 200)) -ne 0 ] || [ "$size" -eq 0 ]; then
    echo "FAIL     extract_layout (size $size not a multiple of 200)"
    FAILURES=$((FAILURES + 1))
else
    echo "PASS     extract_layout (record length 200, $((size / 200)) records)"
fi
od -A x -t x1z -v "$WORK/out/extra.extract" > "$WORK/out/extract.hex"
check extract_hex "$WORK/out/extract.hex"

echo
if [ "$FAILURES" -ne 0 ]; then
    echo "$FAILURES test(s) FAILED"
    exit 1
fi
echo "All characterization tests passed."
