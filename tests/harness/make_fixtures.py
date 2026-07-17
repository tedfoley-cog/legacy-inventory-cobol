#!/usr/bin/env python3
"""Generate fixed-width test fixtures for the MATL characterization tests.

Test harness only -- builds the byte-exact inputs the batch programs expect
on z/OS (FB datasets) so they can run unmodified under GnuCOBOL:

  * master_seed.txt      -- display-format seed for MSTLOAD (INVMAST layout)
  * edit_cases.dat       -- 80-byte records driving every INVEDIT rule (EDTDRV)
  * posting_extra.dat    -- 80-byte records driving INVMAIN reject paths
  * sample_fixed.dat     -- data/sample_transactions.dat re-packed into the
                            INVTRAN copybook layout: the storeroom export
                            carries the quantity with an explicit decimal
                            point (TR-QUANTITY is PIC S9(7)V99, implied
                            decimal) and drops the pad byte of a blank
                            hazmat class, so each field is parsed and
                            re-emitted at its copybook offset; records are
                            padded to fixed 80-byte images (as SORT/FB
                            would present them) and sorted by part number
                            like STEP010.
"""

import re
import sys
from pathlib import Path


def tran(ttype="R", part="", qty="000000000", uom="EA ", storeroom="S1  ",
         bin_loc="", hazmat="  ", date="20260115", entered="OPER0001",
         workorder=""):
    rec = (ttype + part.ljust(15) + qty + uom + storeroom +
           bin_loc.ljust(8) + hazmat + date + entered.ljust(8) +
           workorder.ljust(10)).ljust(80)
    assert len(rec) == 80, rec
    return rec


def seed(part, desc, uom, on_hand, on_order, reorder, cost, storeroom,
         bin_loc, hazmat, shelf, activity, count, planner):
    def signed(val, digits, decimals):
        sign = "+" if val >= 0 else "-"
        scaled = round(abs(val) * 10 ** decimals)
        return sign + str(scaled).rjust(digits, "0")

    rec = (part.ljust(15) + desc.ljust(40) + uom.ljust(3) +
           signed(on_hand, 11, 2) + signed(on_order, 11, 2) +
           signed(reorder, 9, 2) + signed(cost, 11, 4) +
           storeroom.ljust(4) + bin_loc.ljust(8) + hazmat.ljust(2) +
           shelf + activity + count + planner.ljust(4))
    assert len(rec) == 142, (len(rec), rec)
    return rec


MASTER_SEED = [
    seed("BACS310-08-041", "RIVET SOLID 100 DEG FLUSH HEAD", "EA",
         500.00, 0.00, 200.00, 1.25, "S1", "A-14-03", "", "0000",
         "20260101", "20251215", "P001"),
    seed("HYD5606-SEAL-K", "HYDRAULIC SEAL KIT MIL-PRF-5606", "KT",
         10.00, 5.00, 20.00, 84.50, "S2", "C-08-22", "", "0365",
         "20260101", "20251215", "P003"),
    seed("TIF6AL4V-SHT02", "TITANIUM SHEET 6AL-4V .050 IN", "LB",
         120.00, 0.00, 500.00, 31.7750, "S3", "H-02-11", "3F", "0000",
         "20260101", "20251215", "P002"),
    seed("ZINC-CHROM-PRM", "ZINC CHROMATE PRIMER 1 GAL", "GL",
         50.00, 100.00, 75.00, 62.10, "S2", "D-01-05", "1B", "0180",
         "20260101", "20251215", "P001"),
]

EDIT_CASES = [
    # valid transactions for each type
    tran("R", "BACS310-08-041", "000015000"),
    tran("I", "BACS310-08-041", "000001200"),
    tran("A", "BACS310-08-041", "000013800"),
    # type A with zero quantity is allowed (physical count of zero)
    tran("A", "BACS310-08-041", "000000000"),
    # invalid tran type
    tran("X", "BACS310-08-041", "000000100"),
    # blank part number
    tran("R", "", "000000100"),
    # non-numeric quantity
    tran("R", "BACS310-08-041", "00000ABC0"),
    # zero quantity on non-adjustment
    tran("R", "BACS310-08-041", "000000000"),
    tran("I", "BACS310-08-041", "000000000"),
    # every approved hazmat class
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="1A"),
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="1B"),
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="2C"),
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="3F"),
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="8C"),
    # hazmat class not on the approved table
    tran("R", "TIF6AL4V-SHT02", "000010000", hazmat="ZZ"),
    # date range edits (month 1-12, day 1-31)
    tran("R", "BACS310-08-041", "000000100", date="20260015"),
    tran("R", "BACS310-08-041", "000000100", date="20261315"),
    tran("R", "BACS310-08-041", "000000100", date="20260100"),
    tran("R", "BACS310-08-041", "000000100", date="20260132"),
]

POSTING_EXTRA = [
    # receipt then issue then adjustment-overwrite on the same part
    tran("R", "BACS310-08-041", "000015000", workorder="WO-2026-11"),
    tran("I", "BACS310-08-041", "000001200", workorder="WO-2026-14"),
    tran("A", "BACS310-08-041", "000013800", date="20260116"),
    # adjustment to zero passes edits and overwrites on-hand
    tran("A", "HYD5606-SEAL-K", "000000000", uom="KT ", storeroom="S2  ",
         bin_loc="C-08-22", date="20260116"),
    # part that passes edits but is not on the master -> reject
    tran("R", "NOTONMASTER-001", "000000100"),
    # edit failures routed to the reject file by INVMAIN
    tran("X", "BACS310-08-041", "000000100"),
    tran("R", "BACS310-08-041", "000000000"),
    tran("R", "BACS310-08-041", "000000100", date="20261332"),
]


SAMPLE_LAYOUT = re.compile(
    r"^(?P<type>.)(?P<part>.{15})(?P<qty>\d{7}\.\d{2})(?P<uom>.{3})"
    r"(?P<storeroom>.{4})(?P<bin>.{8})(?P<hazmat>.{0,2}?)"
    r"(?P<date>\d{8})(?P<entered>.{0,8})(?P<workorder>.*)$")


def convert_sample(sample_path):
    """Re-pack data/sample_transactions.dat into INVTRAN copybook images."""
    out = []
    for line in Path(sample_path).read_text().splitlines():
        m = SAMPLE_LAYOUT.match(line)
        assert m, line
        out.append(tran(
            m["type"], m["part"].rstrip(), m["qty"].replace(".", ""),
            m["uom"], m["storeroom"], m["bin"].rstrip(),
            m["hazmat"].strip().ljust(2), m["date"],
            m["entered"], m["workorder"].rstrip()))
    # STEP010 sorts by part number (SORT FIELDS=(2,15,CH,A))
    out.sort(key=lambda r: r[1:16])
    return out


def main():
    outdir = Path(sys.argv[1])
    sample = sys.argv[2]
    outdir.mkdir(parents=True, exist_ok=True)
    (outdir / "master_seed.txt").write_text(
        "\n".join(MASTER_SEED) + "\n")
    # record-sequential inputs: fixed 80-byte images, no newlines
    (outdir / "edit_cases.dat").write_text("\n".join(EDIT_CASES) + "\n")
    (outdir / "posting_extra.dat").write_bytes(
        "".join(POSTING_EXTRA).encode("ascii"))
    (outdir / "sample_fixed.dat").write_bytes(
        "".join(convert_sample(sample)).encode("ascii"))


if __name__ == "__main__":
    main()
