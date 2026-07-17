       IDENTIFICATION DIVISION.
       PROGRAM-ID. EDITTEST.
      *****************************************************************
      * TEST HARNESS UTILITY - NOT PART OF THE PRODUCTION SUITE.      *
      *                                                               *
      * UNIT-STYLE DRIVER FOR INVEDIT. READS HUMAN-READABLE,          *
      * PIPE-DELIMITED TRANSACTION-STYLE LINES (EDITIN), BUILDS A     *
      * TRAN-RECORD FOR EACH, CALLS INVEDIT IN ISOLATION, AND WRITES  *
      * THE CASE LABEL AND RETURNED WS-EDIT-RESULT ('P' / 'F') TO     *
      * EDITOUT FOR COMPARISON AGAINST A GOLDEN FIXTURE.              *
      *                                                               *
      * INPUT LINE FORMAT (FIELDS DELIMITED BY '|'):                  *
      *   LABEL|TYPE|PART|QTY|UOM|STOREROOM|BINLOC|HAZMAT|DATE        *
      *   (QTY MAY BE PREFIXED WITH '#' TO INJECT RAW/NON-NUMERIC     *
      *    DIGITS, MATCHING THE MKTRANS CONVENTION.)                  *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT IN-FILE ASSIGN TO EDITIN
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-IN-STATUS.
           SELECT OUT-FILE ASSIGN TO EDITOUT
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  IN-FILE.
       01  IN-LINE                      PIC X(200).
       FD  OUT-FILE.
       01  OUT-LINE                     PIC X(60).

       WORKING-STORAGE SECTION.
       01  WS-IN-STATUS                 PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-IN                VALUE 'Y'.
       01  WS-EDIT-RESULT               PIC X.
       01  WS-RAW-QTY                   PIC X(20).
       01  WS-FIELDS.
           05  F-LABEL                  PIC X(30).
           05  F-TYPE                   PIC X.
           05  F-PART                   PIC X(15).
           05  F-QTY                    PIC X(20).
           05  F-UOM                    PIC X(3).
           05  F-STOREROOM              PIC X(4).
           05  F-BINLOC                 PIC X(8).
           05  F-HAZMAT                 PIC X(2).
           05  F-DATE                   PIC X(8).
       01  WS-OUT.
           05  O-LABEL                  PIC X(30).
           05  FILLER                   PIC X VALUE '|'.
           05  O-RESULT                 PIC X.

       COPY INVTRAN.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT IN-FILE
           IF WS-IN-STATUS NOT = '00'
               DISPLAY 'EDITTEST: EDITIN OPEN FAILED ' WS-IN-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT OUT-FILE
           PERFORM 1000-READ-IN
           PERFORM 2000-RUN-CASE THRU 2000-EXIT
               UNTIL END-OF-IN
           CLOSE IN-FILE OUT-FILE
           STOP RUN.

       1000-READ-IN.
           READ IN-FILE
               AT END SET END-OF-IN TO TRUE
           END-READ.

       2000-RUN-CASE.
           IF IN-LINE = SPACES OR IN-LINE(1:1) = '*'
               PERFORM 1000-READ-IN
               GO TO 2000-EXIT
           END-IF
           MOVE SPACES TO WS-FIELDS
           UNSTRING IN-LINE DELIMITED BY '|'
               INTO F-LABEL F-TYPE F-PART F-QTY F-UOM
                    F-STOREROOM F-BINLOC F-HAZMAT F-DATE
           END-UNSTRING
           INITIALIZE TRAN-RECORD
           MOVE F-TYPE      TO TR-TRAN-TYPE
           MOVE F-PART      TO TR-PART-NUMBER
           IF F-QTY(1:1) = '#'
               MOVE SPACES TO WS-RAW-QTY
               MOVE F-QTY(2:19) TO WS-RAW-QTY
               MOVE WS-RAW-QTY(1:9) TO TR-QUANTITY
           ELSE
               COMPUTE TR-QUANTITY = FUNCTION NUMVAL(F-QTY)
           END-IF
           MOVE F-UOM       TO TR-UOM
           MOVE F-STOREROOM TO TR-STOREROOM
           MOVE F-BINLOC    TO TR-BIN-LOCATION
           MOVE F-HAZMAT    TO TR-HAZMAT-CLASS
           MOVE FUNCTION NUMVAL(F-DATE) TO TR-TRAN-DATE
           MOVE 'X' TO WS-EDIT-RESULT
           CALL 'INVEDIT' USING TRAN-RECORD, WS-EDIT-RESULT
           MOVE SPACES TO WS-OUT
           MOVE F-LABEL TO O-LABEL
           MOVE WS-EDIT-RESULT TO O-RESULT
           MOVE WS-OUT TO OUT-LINE
           WRITE OUT-LINE
           PERFORM 1000-READ-IN.
       2000-EXIT.
           EXIT.
