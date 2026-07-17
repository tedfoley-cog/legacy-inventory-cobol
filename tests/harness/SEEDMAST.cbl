       IDENTIFICATION DIVISION.
       PROGRAM-ID. SEEDMAST.
      *****************************************************************
      * TEST HARNESS UTILITY - NOT PART OF THE PRODUCTION SUITE.      *
      *                                                               *
      * READS A HUMAN-READABLE, PIPE-DELIMITED SEED FILE (SEEDIN)     *
      * AND LOADS IT INTO A FRESH INDEXED INVENTORY MASTER (INVMAST)  *
      * USING THE PRODUCTION INVMAST COPYBOOK. THIS LETS THE          *
      * FUNCTIONAL TESTS EXPRESS MASTER RECORDS IN PLAIN TEXT INSTEAD *
      * OF HAND-CRAFTING PACKED-DECIMAL (COMP-3) BYTES.               *
      *                                                               *
      * SEED LINE FORMAT (FIELDS DELIMITED BY '|'):                   *
      *   PART|DESC|UOM|ONHAND|ONORDER|REORDER|UNITCOST|STOREROOM|    *
      *   BINLOC|HAZMAT|SHELFLIFE|LASTACT|LASTCNT|PLANNER             *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SEED-FILE ASSIGN TO SEEDIN
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-SEED-STATUS.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  SEED-FILE.
       01  SEED-LINE                    PIC X(300).
       FD  MASTER-FILE.
           COPY INVMAST.

       WORKING-STORAGE SECTION.
       01  WS-STATUS.
           05  WS-SEED-STATUS           PIC XX.
           05  WS-MAST-STATUS           PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-SEED              VALUE 'Y'.
       01  WS-WRITTEN                   PIC 9(7) VALUE ZERO.
       01  WS-FIELDS.
           05  F-PART                   PIC X(15).
           05  F-DESC                   PIC X(40).
           05  F-UOM                    PIC X(3).
           05  F-ONHAND                 PIC X(20).
           05  F-ONORDER                PIC X(20).
           05  F-REORDER                PIC X(20).
           05  F-UNITCOST               PIC X(20).
           05  F-STOREROOM              PIC X(4).
           05  F-BINLOC                 PIC X(8).
           05  F-HAZMAT                 PIC X(2).
           05  F-SHELFLIFE              PIC X(4).
           05  F-LASTACT                PIC X(8).
           05  F-LASTCNT                PIC X(8).
           05  F-PLANNER                PIC X(4).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT SEED-FILE
           IF WS-SEED-STATUS NOT = '00'
               DISPLAY 'SEEDMAST: SEEDIN OPEN FAILED ' WS-SEED-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT MASTER-FILE
           IF WS-MAST-STATUS NOT = '00'
               DISPLAY 'SEEDMAST: INVMAST OPEN FAILED ' WS-MAST-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM 1000-READ-SEED
           PERFORM 2000-LOAD-RECORD THRU 2000-EXIT
               UNTIL END-OF-SEED
           CLOSE SEED-FILE MASTER-FILE
           DISPLAY 'SEEDMAST WROTE=' WS-WRITTEN
           STOP RUN.

       1000-READ-SEED.
           READ SEED-FILE
               AT END SET END-OF-SEED TO TRUE
           END-READ.

       2000-LOAD-RECORD.
           IF SEED-LINE = SPACES
               PERFORM 1000-READ-SEED
               GO TO 2000-EXIT
           END-IF
           MOVE SPACES TO WS-FIELDS
           UNSTRING SEED-LINE DELIMITED BY '|'
               INTO F-PART F-DESC F-UOM F-ONHAND F-ONORDER
                    F-REORDER F-UNITCOST F-STOREROOM F-BINLOC
                    F-HAZMAT F-SHELFLIFE F-LASTACT F-LASTCNT
                    F-PLANNER
           END-UNSTRING
           INITIALIZE INVENTORY-MASTER-RECORD
           MOVE F-PART                TO IM-PART-NUMBER
           MOVE F-DESC                TO IM-DESCRIPTION
           MOVE F-UOM                 TO IM-UOM
           COMPUTE IM-QTY-ON-HAND   = FUNCTION NUMVAL(F-ONHAND)
           COMPUTE IM-QTY-ON-ORDER  = FUNCTION NUMVAL(F-ONORDER)
           COMPUTE IM-REORDER-POINT = FUNCTION NUMVAL(F-REORDER)
           COMPUTE IM-UNIT-COST     = FUNCTION NUMVAL(F-UNITCOST)
           MOVE F-STOREROOM           TO IM-STOREROOM
           MOVE F-BINLOC              TO IM-BIN-LOCATION
           MOVE F-HAZMAT              TO IM-HAZMAT-CLASS
           MOVE FUNCTION NUMVAL(F-SHELFLIFE) TO IM-SHELF-LIFE-DAYS
           MOVE FUNCTION NUMVAL(F-LASTACT)   TO IM-LAST-ACTIVITY-DATE
           MOVE FUNCTION NUMVAL(F-LASTCNT)   TO IM-LAST-COUNT-DATE
           MOVE F-PLANNER             TO IM-PLANNER-CODE
           WRITE INVENTORY-MASTER-RECORD
           IF WS-MAST-STATUS NOT = '00'
               DISPLAY 'SEEDMAST: WRITE FAILED ' WS-MAST-STATUS
                       ' KEY=' IM-PART-NUMBER
               MOVE 16 TO RETURN-CODE
           ELSE
               ADD 1 TO WS-WRITTEN
           END-IF
           PERFORM 1000-READ-SEED.
       2000-EXIT.
           EXIT.
