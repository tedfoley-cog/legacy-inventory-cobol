       IDENTIFICATION DIVISION.
       PROGRAM-ID. MSTDUMP.
      *****************************************************************
      * MSTDUMP - TEST HARNESS ONLY (NOT PART OF THE APPLICATION)     *
      *                                                               *
      * READS THE INVENTORY MASTER SEQUENTIALLY AND WRITES:           *
      *  - EXTOUT: THE RAW 200-BYTE RECORD IMAGE, EQUIVALENT TO THE   *
      *    IDCAMS REPRO FLAT FILE PRODUCED BY INVWKLY STEP010 (THE    *
      *    ERP VALUATION EXTRACT LAYOUT).                             *
      *  - DMPOUT: A DISPLAY-FORMAT DUMP OF EVERY FIELD SO THE TESTS  *
      *    CAN ASSERT POSTED MASTER STATE IN READABLE GOLDEN FILES.   *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.
           SELECT EXTRACT-FILE ASSIGN TO EXTOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT DUMP-FILE ASSIGN TO DMPOUT
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  MASTER-FILE.
           COPY INVMAST.
       FD  EXTRACT-FILE.
       01  EXTRACT-RECORD               PIC X(200).
       FD  DUMP-FILE.
       01  DUMP-RECORD.
           05  DP-PART-NUMBER           PIC X(15).
           05  DP-DESCRIPTION           PIC X(40).
           05  DP-UOM                   PIC X(3).
           05  DP-QTY-ON-HAND           PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
           05  DP-QTY-ON-ORDER          PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
           05  DP-REORDER-POINT         PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
           05  DP-UNIT-COST             PIC S9(7)V9999
                                        SIGN LEADING SEPARATE.
           05  DP-STOREROOM             PIC X(4).
           05  DP-BIN-LOCATION          PIC X(8).
           05  DP-HAZMAT-CLASS          PIC X(2).
           05  DP-SHELF-LIFE-DAYS       PIC 9(4).
           05  DP-LAST-ACTIVITY-DATE    PIC 9(8).
           05  DP-LAST-COUNT-DATE       PIC 9(8).
           05  DP-PLANNER-CODE          PIC X(4).

       WORKING-STORAGE SECTION.
       01  WS-MAST-STATUS               PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-MASTER            VALUE 'Y'.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT MASTER-FILE
           OPEN OUTPUT EXTRACT-FILE
           OPEN OUTPUT DUMP-FILE
           PERFORM 1000-READ-MASTER
           PERFORM 2000-DUMP-RECORD
               UNTIL END-OF-MASTER
           CLOSE MASTER-FILE EXTRACT-FILE DUMP-FILE
           STOP RUN.

       1000-READ-MASTER.
           READ MASTER-FILE
               AT END SET END-OF-MASTER TO TRUE
           END-READ.

       2000-DUMP-RECORD.
           MOVE INVENTORY-MASTER-RECORD TO EXTRACT-RECORD
           WRITE EXTRACT-RECORD
           MOVE IM-PART-NUMBER          TO DP-PART-NUMBER
           MOVE IM-DESCRIPTION          TO DP-DESCRIPTION
           MOVE IM-UOM                  TO DP-UOM
           MOVE IM-QTY-ON-HAND          TO DP-QTY-ON-HAND
           MOVE IM-QTY-ON-ORDER         TO DP-QTY-ON-ORDER
           MOVE IM-REORDER-POINT        TO DP-REORDER-POINT
           MOVE IM-UNIT-COST            TO DP-UNIT-COST
           MOVE IM-STOREROOM            TO DP-STOREROOM
           MOVE IM-BIN-LOCATION         TO DP-BIN-LOCATION
           MOVE IM-HAZMAT-CLASS         TO DP-HAZMAT-CLASS
           MOVE IM-SHELF-LIFE-DAYS      TO DP-SHELF-LIFE-DAYS
           MOVE IM-LAST-ACTIVITY-DATE   TO DP-LAST-ACTIVITY-DATE
           MOVE IM-LAST-COUNT-DATE      TO DP-LAST-COUNT-DATE
           MOVE IM-PLANNER-CODE         TO DP-PLANNER-CODE
           WRITE DUMP-RECORD
           PERFORM 1000-READ-MASTER.
