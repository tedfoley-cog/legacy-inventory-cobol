      *****************************************************************
      * INVMAST - INVENTORY MASTER RECORD (200 BYTES, VSAM KSDS)      *
      * KEY: IM-PART-NUMBER                                           *
      *****************************************************************
       01  INVENTORY-MASTER-RECORD.
           05  IM-PART-NUMBER           PIC X(15).
           05  IM-DESCRIPTION           PIC X(40).
           05  IM-UOM                   PIC X(3).
           05  IM-QTY-ON-HAND           PIC S9(9)V99 COMP-3.
           05  IM-QTY-ON-ORDER          PIC S9(9)V99 COMP-3.
           05  IM-REORDER-POINT         PIC S9(7)V99 COMP-3.
           05  IM-UNIT-COST             PIC S9(7)V9999 COMP-3.
           05  IM-STOREROOM             PIC X(4).
           05  IM-BIN-LOCATION          PIC X(8).
           05  IM-HAZMAT-CLASS          PIC X(2).
           05  IM-SHELF-LIFE-DAYS       PIC 9(4).
           05  IM-LAST-ACTIVITY-DATE    PIC 9(8).
           05  IM-LAST-COUNT-DATE       PIC 9(8).
           05  IM-PLANNER-CODE          PIC X(4).
           05  FILLER                   PIC X(71).
