       IDENTIFICATION DIVISION.
       PROGRAM-ID. DUMPREJ.
      *****************************************************************
      * TEST HARNESS UTILITY - NOT PART OF THE PRODUCTION SUITE.      *
      *                                                               *
      * READS THE 120-BYTE REJECT FILE WRITTEN BY INVMAIN (REJIN)    *
      * AND EMITS A STABLE, HUMAN-READABLE DUMP (REJDUMP) OF THE      *
      * REJECTED TRANSACTION TYPE, PART NUMBER, AND REJECT REASON.    *
      * THE REJECT RECORD LAYOUT MIRRORS INVMAIN WS-REJECT-DETAIL:    *
      *   1-80  = ORIGINAL 80-BYTE TRANSACTION                        *
      *   81-90 = FILLER (SPACES)                                     *
      *   91-120= REJECT REASON                                       *
      *                                                               *
      * OUTPUT LINE FORMAT (FIELDS DELIMITED BY '|'):                 *
      *   TYPE|PART|REASON                                            *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT REJ-FILE ASSIGN TO REJIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-REJ-STATUS.
           SELECT DUMP-FILE ASSIGN TO REJDUMP
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  REJ-FILE.
       01  REJECT-RECORD.
           05  RJ-TRAN.
               10  RJ-TR-TYPE           PIC X.
               10  RJ-TR-PART           PIC X(15).
               10  FILLER               PIC X(64).
           05  FILLER                   PIC X(10).
           05  RJ-REASON                PIC X(30).
       FD  DUMP-FILE.
       01  DUMP-LINE                    PIC X(80).

       WORKING-STORAGE SECTION.
       01  WS-REJ-STATUS                PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-REJ               VALUE 'Y'.
       01  WS-DUMP.
           05  D-TYPE                   PIC X.
           05  FILLER                   PIC X VALUE '|'.
           05  D-PART                   PIC X(15).
           05  FILLER                   PIC X VALUE '|'.
           05  D-REASON                 PIC X(30).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT REJ-FILE
           IF WS-REJ-STATUS NOT = '00'
               DISPLAY 'DUMPREJ: REJIN OPEN FAILED ' WS-REJ-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT DUMP-FILE
           PERFORM 1000-READ-REJ
           PERFORM 2000-DUMP-RECORD UNTIL END-OF-REJ
           CLOSE REJ-FILE DUMP-FILE
           STOP RUN.

       1000-READ-REJ.
           READ REJ-FILE
               AT END SET END-OF-REJ TO TRUE
           END-READ.

       2000-DUMP-RECORD.
           MOVE SPACES TO WS-DUMP
           MOVE RJ-TR-TYPE TO D-TYPE
           MOVE RJ-TR-PART TO D-PART
           MOVE RJ-REASON  TO D-REASON
           MOVE WS-DUMP TO DUMP-LINE
           WRITE DUMP-LINE
           PERFORM 1000-READ-REJ.
