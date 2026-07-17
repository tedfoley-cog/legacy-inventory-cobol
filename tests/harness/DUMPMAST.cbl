       IDENTIFICATION DIVISION.
       PROGRAM-ID. DUMPMAST.
      *****************************************************************
      * TEST HARNESS UTILITY - NOT PART OF THE PRODUCTION SUITE.      *
      *                                                               *
      * READS THE INDEXED INVENTORY MASTER (INVMAST) SEQUENTIALLY     *
      * (BY KEY) AND WRITES A STABLE, HUMAN-READABLE DUMP (MASTDUMP)  *
      * OF THE FIELDS THE FUNCTIONAL TESTS ASSERT ON. THE OUTPUT IS   *
      * COMPARED AGAINST A GOLDEN FIXTURE.                            *
      *                                                               *
      * OUTPUT LINE FORMAT (FIELDS DELIMITED BY '|'):                 *
      *   PART|ONHAND|ONORDER|REORDER|LASTACT                         *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.
           SELECT DUMP-FILE ASSIGN TO MASTDUMP
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  MASTER-FILE.
           COPY INVMAST.
       FD  DUMP-FILE.
       01  DUMP-LINE                    PIC X(120).

       WORKING-STORAGE SECTION.
       01  WS-MAST-STATUS               PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-MASTER            VALUE 'Y'.
       01  WS-ONHAND-ED                 PIC -(11)9.99.
       01  WS-ONORDER-ED                PIC -(11)9.99.
       01  WS-REORDER-ED                PIC -(9)9.99.
       01  WS-DUMP.
           05  D-PART                   PIC X(15).
           05  FILLER                   PIC X VALUE '|'.
           05  D-ONHAND                 PIC X(15).
           05  FILLER                   PIC X VALUE '|'.
           05  D-ONORDER                PIC X(15).
           05  FILLER                   PIC X VALUE '|'.
           05  D-REORDER                PIC X(13).
           05  FILLER                   PIC X VALUE '|'.
           05  D-LASTACT                PIC 9(8).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT MASTER-FILE
           IF WS-MAST-STATUS NOT = '00'
               DISPLAY 'DUMPMAST: INVMAST OPEN FAILED ' WS-MAST-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT DUMP-FILE
           PERFORM 1000-READ-MASTER
           PERFORM 2000-DUMP-RECORD UNTIL END-OF-MASTER
           CLOSE MASTER-FILE DUMP-FILE
           STOP RUN.

       1000-READ-MASTER.
           READ MASTER-FILE NEXT
               AT END SET END-OF-MASTER TO TRUE
           END-READ.

       2000-DUMP-RECORD.
           MOVE SPACES TO WS-DUMP
           MOVE IM-PART-NUMBER TO D-PART
           MOVE IM-QTY-ON-HAND   TO WS-ONHAND-ED
           MOVE IM-QTY-ON-ORDER  TO WS-ONORDER-ED
           MOVE IM-REORDER-POINT TO WS-REORDER-ED
           MOVE WS-ONHAND-ED   TO D-ONHAND
           MOVE WS-ONORDER-ED  TO D-ONORDER
           MOVE WS-REORDER-ED  TO D-REORDER
           MOVE IM-LAST-ACTIVITY-DATE TO D-LASTACT
           MOVE WS-DUMP TO DUMP-LINE
           WRITE DUMP-LINE
           PERFORM 1000-READ-MASTER.
