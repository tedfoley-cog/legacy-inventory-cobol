       IDENTIFICATION DIVISION.
       PROGRAM-ID. INVMAIN.
      *****************************************************************
      * INVMAIN - MATERIALS INVENTORY DAILY UPDATE DRIVER             *
      *                                                               *
      * READS THE DAILY RECEIPT/ISSUE TRANSACTION FILE PRODUCED BY    *
      * THE STOREROOM TERMINALS AND APPLIES EACH TRANSACTION TO THE   *
      * INVENTORY MASTER. REJECTS ARE WRITTEN FOR THE MATERIALS       *
      * CONTROL DESK TO REWORK THE NEXT MORNING.                      *
      *                                                               *
      * SCHEDULED BY JCL MEMBER INVDAILY, RUNS AFTER THE 23:00        *
      * STOREROOM CUTOFF.                                             *
      *                                                               *
      * MAINTENANCE LOG                                               *
      *  1998-04  ORIGINAL                                            *
      *  2004-07  ADDED HAZMAT CLASS EDIT                             *
      *  2011-02  UOM CONVERSION FOR METRIC DRAWINGS                  *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRANS-FILE ASSIGN TO TRANSIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-TRANS-STATUS.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-REJ-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  TRANS-FILE.
           COPY INVTRAN.
       FD  MASTER-FILE.
           COPY INVMAST.
       FD  REJECT-FILE.
       01  REJECT-RECORD                PIC X(120).

       WORKING-STORAGE SECTION.
       01  WS-FILE-STATUS.
           05  WS-TRANS-STATUS          PIC XX.
           05  WS-MAST-STATUS           PIC XX.
           05  WS-REJ-STATUS            PIC XX.
       01  WS-COUNTERS.
           05  WS-READ-COUNT            PIC 9(7) VALUE ZERO.
           05  WS-APPLIED-COUNT         PIC 9(7) VALUE ZERO.
           05  WS-REJECT-COUNT          PIC 9(7) VALUE ZERO.
       01  WS-FLAGS.
           05  WS-EOF-FLAG              PIC X VALUE 'N'.
               88  END-OF-TRANS         VALUE 'Y'.
           05  WS-EDIT-RESULT           PIC X.
               88  EDIT-PASSED          VALUE 'P'.
               88  EDIT-FAILED          VALUE 'F'.
       01  WS-REJECT-DETAIL.
           05  WS-REJ-TRAN              PIC X(80).
           05  FILLER                   PIC X(10) VALUE SPACES.
           05  WS-REJ-REASON            PIC X(30).

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-OPEN-FILES
           PERFORM 2000-PROCESS-TRANS
               UNTIL END-OF-TRANS
           PERFORM 9000-CLOSE-FILES
           DISPLAY 'INVMAIN READ='    WS-READ-COUNT
                   ' APPLIED='        WS-APPLIED-COUNT
                   ' REJECTED='       WS-REJECT-COUNT
           STOP RUN.

       1000-OPEN-FILES.
           OPEN INPUT TRANS-FILE
           OPEN I-O   MASTER-FILE
           OPEN OUTPUT REJECT-FILE
           IF WS-TRANS-STATUS NOT = '00'
               DISPLAY 'INVMAIN: TRANSIN OPEN FAILED ' WS-TRANS-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM 2100-READ-TRANS.

       2000-PROCESS-TRANS.
           PERFORM 3000-EDIT-TRANS
           IF EDIT-PASSED
               PERFORM 4000-APPLY-TRANS
           ELSE
               PERFORM 5000-WRITE-REJECT
           END-IF
           PERFORM 2100-READ-TRANS.

       2100-READ-TRANS.
           READ TRANS-FILE
               AT END SET END-OF-TRANS TO TRUE
               NOT AT END ADD 1 TO WS-READ-COUNT
           END-READ.

       3000-EDIT-TRANS.
           SET EDIT-PASSED TO TRUE
           CALL 'INVEDIT' USING TRAN-RECORD, WS-EDIT-RESULT
           IF WS-EDIT-RESULT = 'F'
               MOVE 'FAILED FIELD EDITS' TO WS-REJ-REASON
           END-IF.

       4000-APPLY-TRANS.
           MOVE TR-PART-NUMBER TO IM-PART-NUMBER
           READ MASTER-FILE
               INVALID KEY
                   SET EDIT-FAILED TO TRUE
                   MOVE 'PART NOT ON MASTER' TO WS-REJ-REASON
                   PERFORM 5000-WRITE-REJECT
               NOT INVALID KEY
                   PERFORM 4100-POST-QUANTITY
           END-READ.

       4100-POST-QUANTITY.
           EVALUATE TR-TRAN-TYPE
               WHEN 'R'
                   ADD TR-QUANTITY TO IM-QTY-ON-HAND
               WHEN 'I'
                   SUBTRACT TR-QUANTITY FROM IM-QTY-ON-HAND
               WHEN 'A'
                   MOVE TR-QUANTITY TO IM-QTY-ON-HAND
               WHEN OTHER
                   SET EDIT-FAILED TO TRUE
                   MOVE 'UNKNOWN TRAN TYPE' TO WS-REJ-REASON
                   PERFORM 5000-WRITE-REJECT
           END-EVALUATE
           IF EDIT-PASSED
               MOVE TR-TRAN-DATE TO IM-LAST-ACTIVITY-DATE
               REWRITE INVENTORY-MASTER-RECORD
               ADD 1 TO WS-APPLIED-COUNT
           END-IF.

       5000-WRITE-REJECT.
           MOVE TRAN-RECORD TO WS-REJ-TRAN
           MOVE WS-REJECT-DETAIL TO REJECT-RECORD
           WRITE REJECT-RECORD
           ADD 1 TO WS-REJECT-COUNT.

       9000-CLOSE-FILES.
           CLOSE TRANS-FILE MASTER-FILE REJECT-FILE.
