# MATL Inventory — Automated Test Scaffold

A lightweight, self-contained test harness for the COBOL inventory batch suite
(`INVMAIN`, `INVEDIT`, `INVRPT`). It is built on **GnuCOBOL** (`cobc`), the same
toolchain the CI syntax check already uses, so it runs on the stock
Ubuntu + GnuCOBOL environment with no extra dependencies.

The suite has two kinds of tests:

- **Functional tests for `INVMAIN`** — compile the production driver, feed it a
  seeded master file and a known transaction file, then compare the resulting
  master and reject output against golden fixtures.
- **A unit-style test for `INVEDIT`** — call the field-edit module in isolation
  with passing and failing transactions and assert on the returned
  `WS-EDIT-RESULT` (`P` / `F`).

## Running the tests

```bash
# From the repository root:
./tests/run_tests.sh
```

The runner compiles everything into a temp directory, runs every scenario, and
prints a `PASS`/`FAIL` line per check. It exits non-zero if any check fails, so
it works directly as a CI gate (see `.github/workflows/ci.yml`, job
`functional-tests`).

Requirements: `cobc` (GnuCOBOL) on the `PATH`. Install locally with
`sudo apt-get install gnucobol`.

## Layout

```
tests/
  run_tests.sh            # the runner (compile → drive → diff → report)
  harness/                # small COBOL utilities used only by the tests
    SEEDMAST.cbl          # readable seed file      -> indexed master (INVMAST)
    MKTRANS.cbl           # readable transactions   -> fixed 80-byte TRANSIN file
    DUMPMAST.cbl          # indexed master          -> readable dump (for diffing)
    DUMPREJ.cbl           # 120-byte reject file    -> readable dump (for diffing)
    EDITTEST.cbl          # unit driver: builds a TRAN-RECORD and CALLs INVEDIT
  fixtures/
    invmain/<scenario>/
      seed.txt            # input: master records, pipe-delimited (see below)
      transactions.txt    # input: transactions, pipe-delimited (see below)
      expected_master.dump    # golden: master state after posting
      expected_rejects.dump   # golden: rejected transactions (empty if none)
    invedit/
      cases.txt           # input: labelled edit cases
      expected.out        # golden: LABEL|RESULT per case
```

## Why the helper programs?

`INVMAIN` reads its master as a **VSAM-style INDEXED** file and several fields
are **packed decimal (`COMP-3`)**, so the on-disk records are binary and not
practical to hand-author or diff. The harness therefore keeps every fixture in
plain, pipe-delimited text and uses tiny COBOL utilities (which `COPY` the real
production copybooks) to convert to/from the binary formats the production
programs actually use. This guarantees the fixtures exercise the true record
layouts in `copybooks/INVMAST.cpy` and `copybooks/INVTRAN.cpy`.

The production programs themselves are **not modified** by the tests.

## Fixture / golden-file conventions

All fixture inputs are UTF-8 text with one record per line and fields separated
by `|`. Trailing spaces inside a field are significant (e.g. a 15-character part
number `BACS310-08-041 ` includes its trailing space). Blank lines are ignored.

### `invmain` seed file (`seed.txt`)

```
PART|DESC|UOM|ONHAND|ONORDER|REORDER|UNITCOST|STOREROOM|BINLOC|HAZMAT|SHELFLIFE|LASTACT|LASTCNT|PLANNER
```

Numeric fields are written as ordinary decimals (e.g. `100.00`, `340.50`).

### `invmain` transaction file (`transactions.txt`)

```
TYPE|PART|QTY|UOM|STOREROOM|BINLOC|HAZMAT|DATE|ENTEREDBY|WORKORDER
```

`TYPE` is `R` (receipt/add), `I` (issue/subtract), or `A` (absolute set).
`QTY` is a decimal; prefixing it with `#` stores the following characters
verbatim into the quantity field, which is how tests inject a non-numeric /
malformed quantity (e.g. `#ABCDEFGHI`).

### `invmain` golden dumps

`expected_master.dump` lists every master record after the run, ordered by key:

```
PART|ONHAND|ONORDER|REORDER|LASTACT
```

`expected_rejects.dump` lists each rejected transaction (empty file when there
are none):

```
TYPE|PART|REASON
```

### `invedit` cases (`cases.txt`) and golden (`expected.out`)

```
LABEL|TYPE|PART|QTY|UOM|STOREROOM|BINLOC|HAZMAT|DATE      # cases.txt
LABEL|RESULT                                              # expected.out (P or F)
```

Lines starting with `*` in `cases.txt` are comments. `QTY` accepts the same `#`
raw-injection convention as the transaction file.

## Adding a new test case

**New `INVMAIN` scenario**

1. `mkdir tests/fixtures/invmain/<name>`.
2. Add `seed.txt` and `transactions.txt`.
3. Generate the golden output and eyeball it:
   ```bash
   UPDATE_GOLDEN=1 ./tests/run_tests.sh
   git diff tests/fixtures/invmain/<name>
   ```
4. Commit the fixtures **and** the generated `expected_*.dump` files.

**New `INVEDIT` case**

1. Add a `LABEL|...` line to `tests/fixtures/invedit/cases.txt`.
2. Regenerate the golden with `UPDATE_GOLDEN=1 ./tests/run_tests.sh` and review
   `tests/fixtures/invedit/expected.out`.
3. Commit both files.

> `UPDATE_GOLDEN=1` rewrites the golden files from the *current* program
> behavior — only use it when you have verified the new output is correct, and
> always review the diff before committing.

## Scenarios currently covered

| Scenario | Exercises |
|---|---|
| `invmain/receipt` | Type `R` adds quantity to on-hand |
| `invmain/issue` | Type `I` subtracts quantity from on-hand |
| `invmain/absolute` | Type `A` sets on-hand to the transaction quantity |
| `invmain/unknown_type` | Unknown transaction type is rejected (fails field edits) |
| `invmain/part_not_on_master` | Valid transaction for a part absent from the master is rejected |
| `invmain/mixed` | Multiple transactions in one run (applies + both reject reasons) |
| `invedit/field-edits` | Type, part, quantity, hazmat-class, and date edits (pass + fail) |

### Note on reject reasons

`INVEDIT` validates the transaction type before `INVMAIN` ever posts it, so an
unknown type is rejected with reason `FAILED FIELD EDITS`. The
`UNKNOWN TRAN TYPE` reason in `INVMAIN`'s `4100-POST-QUANTITY` is therefore only
reachable if `INVEDIT`'s type edit is changed; the `unknown_type` fixture
documents the behavior as it stands today.
