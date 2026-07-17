       IDENTIFICATION DIVISION.
       PROGRAM-ID. EDTDRV.
      *****************************************************************
      * EDTDRV - TEST HARNESS ONLY (NOT PART OF THE APPLICATION)      *
      *                                                               *
      * DRIVES INVEDIT DIRECTLY: READS 80-BYTE TRANSACTION RECORDS,   *
      * CALLS INVEDIT FOR EACH, AND WRITES 'P' OR 'F' NEXT TO THE     *
      * RECORD IMAGE SO EVERY EDIT RULE CAN BE ASSERTED IN A GOLDEN   *
      * FILE WITHOUT GOING THROUGH INVMAIN.                           *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CASE-FILE ASSIGN TO EDTIN
               ORGANIZATION IS LINE SEQUENTIAL.
           SELECT RESULT-FILE ASSIGN TO EDTOUT
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  CASE-FILE.
       01  CASE-RECORD                  PIC X(80).
       FD  RESULT-FILE.
       01  RESULT-RECORD.
           05  RR-RESULT                PIC X.
           05  FILLER                   PIC X VALUE SPACE.
           05  RR-TRAN-IMAGE            PIC X(80).

       WORKING-STORAGE SECTION.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-CASES             VALUE 'Y'.
       01  WS-EDIT-RESULT               PIC X.
       COPY INVTRAN.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT CASE-FILE
           OPEN OUTPUT RESULT-FILE
           PERFORM 1000-READ-CASE
           PERFORM 2000-RUN-EDIT
               UNTIL END-OF-CASES
           CLOSE CASE-FILE RESULT-FILE
           STOP RUN.

       1000-READ-CASE.
           READ CASE-FILE
               AT END SET END-OF-CASES TO TRUE
           END-READ.

       2000-RUN-EDIT.
           MOVE CASE-RECORD TO TRAN-RECORD
           MOVE SPACE TO WS-EDIT-RESULT
           CALL 'INVEDIT' USING TRAN-RECORD, WS-EDIT-RESULT
           MOVE SPACES TO RESULT-RECORD
           MOVE WS-EDIT-RESULT TO RR-RESULT
           MOVE CASE-RECORD TO RR-TRAN-IMAGE
           WRITE RESULT-RECORD
           PERFORM 1000-READ-CASE.
