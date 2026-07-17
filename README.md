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
- The weekly extract is pushed by FTP to the ERP landing server, where the
  ERP integration picks it up from `/exports/`. The transfer target is set
  per environment via the `FTPHOST` symbol (INCLUDE member `MATLENV` in the
  site PROCLIB); credentials come from the RACF-protected NETRC dataset
  `MATL.SECURE.NETRC` — they are never coded in JCL.
- A characterization-test baseline runs in CI under GnuCOBOL: see
  `tests/run_tests.sh`. It locks current INVMAIN/INVEDIT/INVRPT behavior
  (posting, edits, rejects, reorder report, and the 200-byte ERP extract
  layout) with golden files. Mainframe changes are still verified by
  running the jobs against a copy of the master in the TEST LPAR.
