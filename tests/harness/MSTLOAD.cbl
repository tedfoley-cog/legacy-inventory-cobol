       IDENTIFICATION DIVISION.
       PROGRAM-ID. MSTLOAD.
      *****************************************************************
      * MSTLOAD - TEST HARNESS ONLY (NOT PART OF THE APPLICATION)     *
      *                                                               *
      * LOADS THE INVENTORY MASTER (INDEXED, INVMAST COPYBOOK) FROM   *
      * A DISPLAY-FORMAT SEED FILE SO THE CHARACTERIZATION TESTS CAN  *
      * RUN INVMAIN/INVRPT AGAINST A KNOWN MASTER IN A POSIX          *
      * ENVIRONMENT. STANDS IN FOR THE TEST-LPAR MASTER COPY.         *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SEED-FILE ASSIGN TO SEEDIN
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-SEED-STATUS.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  SEED-FILE.
       01  SEED-RECORD.
           05  SD-PART-NUMBER           PIC X(15).
           05  SD-DESCRIPTION           PIC X(40).
           05  SD-UOM                   PIC X(3).
           05  SD-QTY-ON-HAND           PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
           05  SD-QTY-ON-ORDER          PIC S9(9)V99
                                        SIGN LEADING SEPARATE.
           05  SD-REORDER-POINT         PIC S9(7)V99
                                        SIGN LEADING SEPARATE.
           05  SD-UNIT-COST             PIC S9(7)V9999
                                        SIGN LEADING SEPARATE.
           05  SD-STOREROOM             PIC X(4).
           05  SD-BIN-LOCATION          PIC X(8).
           05  SD-HAZMAT-CLASS          PIC X(2).
           05  SD-SHELF-LIFE-DAYS       PIC 9(4).
           05  SD-LAST-ACTIVITY-DATE    PIC 9(8).
           05  SD-LAST-COUNT-DATE       PIC 9(8).
           05  SD-PLANNER-CODE          PIC X(4).
       FD  MASTER-FILE.
           COPY INVMAST.

       WORKING-STORAGE SECTION.
       01  WS-SEED-STATUS               PIC XX.
       01  WS-MAST-STATUS               PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-SEED              VALUE 'Y'.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT SEED-FILE
           OPEN OUTPUT MASTER-FILE
           PERFORM 1000-READ-SEED
           PERFORM 2000-LOAD-RECORD
               UNTIL END-OF-SEED
           CLOSE SEED-FILE MASTER-FILE
           STOP RUN.

       1000-READ-SEED.
           READ SEED-FILE
               AT END SET END-OF-SEED TO TRUE
           END-READ.

       2000-LOAD-RECORD.
           MOVE SPACES                  TO INVENTORY-MASTER-RECORD
           MOVE SD-PART-NUMBER          TO IM-PART-NUMBER
           MOVE SD-DESCRIPTION          TO IM-DESCRIPTION
           MOVE SD-UOM                  TO IM-UOM
           MOVE SD-QTY-ON-HAND          TO IM-QTY-ON-HAND
           MOVE SD-QTY-ON-ORDER         TO IM-QTY-ON-ORDER
           MOVE SD-REORDER-POINT        TO IM-REORDER-POINT
           MOVE SD-UNIT-COST            TO IM-UNIT-COST
           MOVE SD-STOREROOM            TO IM-STOREROOM
           MOVE SD-BIN-LOCATION         TO IM-BIN-LOCATION
           MOVE SD-HAZMAT-CLASS         TO IM-HAZMAT-CLASS
           MOVE SD-SHELF-LIFE-DAYS      TO IM-SHELF-LIFE-DAYS
           MOVE SD-LAST-ACTIVITY-DATE   TO IM-LAST-ACTIVITY-DATE
           MOVE SD-LAST-COUNT-DATE      TO IM-LAST-COUNT-DATE
           MOVE SD-PLANNER-CODE         TO IM-PLANNER-CODE
           WRITE INVENTORY-MASTER-RECORD
           IF WS-MAST-STATUS NOT = '00'
               DISPLAY 'MSTLOAD: WRITE FAILED ' WS-MAST-STATUS
                       ' PART=' SD-PART-NUMBER
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM 1000-READ-SEED.
