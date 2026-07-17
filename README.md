# Materials Inventory Batch (MATL)

Mainframe batch suite that maintains the plant materials inventory master:
daily transaction posting from the storeroom terminals, reorder-point
exception reporting, and the weekly valuation extract for the ERP interface.

Original development 1998. Runs on z/OS 2.3, Enterprise COBOL for z/OS 4.2,
scheduled through CA-7.

## Components

| Member | Type | Purpose |
|---|---|---|
| `INVMAIN` | COBOL | Daily transaction posting driver |
| `INVEDIT` | COBOL | Field edits (called by INVMAIN) |
| `INVRPT`  | COBOL | Reorder-point exception report |
| `INVDAILY`| JCL   | Nightly job: sort, post, report |
| `INVWKLY` | JCL   | Weekly valuation extract + FTP to ERP |

## Datasets

| Dataset | Description |
|---|---|
| `MATL.INV.MASTER.VSAM` | Inventory master (VSAM KSDS, key = part number) |
| `MATL.INV.TRANS.DAILY` | Daily storeroom transaction file |
| `MATL.INV.REJECTS` | GDG of rejected transactions for rework |
| `MATL.INV.EXTRACT.WEEKLY` | Weekly valuation flat file |

## Operational notes

- INVDAILY must complete before the 05:00 ERP nightly batch; the materials
  control desk reworks rejects from the previous night each morning.
- The weekly extract is pushed by plain FTP to `dc1-ftp01`, where the ERP
  integration picks it up from `/exports/`.
- Changes are still verified on the mainframe by running the jobs against a
  copy of the master in the TEST LPAR. In addition, an automated GnuCOBOL
  test scaffold now runs in CI: it drives `INVMAIN` and `INVEDIT` with seeded
  fixtures and compares output against golden files. See
  [`tests/README.md`](tests/README.md), or run it locally with
  `./tests/run_tests.sh`.
