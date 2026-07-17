       IDENTIFICATION DIVISION.
       PROGRAM-ID. MKTRANS.
      *****************************************************************
      * TEST HARNESS UTILITY - NOT PART OF THE PRODUCTION SUITE.      *
      *                                                               *
      * READS A HUMAN-READABLE, PIPE-DELIMITED TRANSACTION FILE       *
      * (TRANTXT) AND WRITES THE FIXED 80-BYTE, RECORD-SEQUENTIAL     *
      * TRANSACTION FILE (TRANOUT) THAT INVMAIN CONSUMES ON TRANSIN.  *
      * QUANTITY IS BUILT INTO THE PRODUCTION S9(7)V99 FIELD SO THE   *
      * GENERATED RECORD MATCHES THE REAL INVTRAN LAYOUT EXACTLY.     *
      *                                                               *
      * INPUT LINE FORMAT (FIELDS DELIMITED BY '|'):                  *
      *   TYPE|PART|QTY|UOM|STOREROOM|BINLOC|HAZMAT|DATE|             *
      *   ENTEREDBY|WORKORDER                                         *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TXT-FILE ASSIGN TO TRANTXT
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-TXT-STATUS.
           SELECT OUT-FILE ASSIGN TO TRANOUT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-OUT-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  TXT-FILE.
       01  TXT-LINE                     PIC X(200).
       FD  OUT-FILE.
           COPY INVTRAN.

       WORKING-STORAGE SECTION.
       01  WS-STATUS.
           05  WS-TXT-STATUS            PIC XX.
           05  WS-OUT-STATUS            PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-TXT               VALUE 'Y'.
       01  WS-WRITTEN                   PIC 9(7) VALUE ZERO.
       01  WS-RAW-QTY                   PIC X(20).
       01  WS-FIELDS.
           05  F-TYPE                   PIC X.
           05  F-PART                   PIC X(15).
           05  F-QTY                    PIC X(20).
           05  F-UOM                    PIC X(3).
           05  F-STOREROOM              PIC X(4).
           05  F-BINLOC                 PIC X(8).
           05  F-HAZMAT                 PIC X(2).
           05  F-DATE                   PIC X(8).
           05  F-ENTEREDBY              PIC X(8).
           05  F-WORKORDER              PIC X(10).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT TXT-FILE
           IF WS-TXT-STATUS NOT = '00'
               DISPLAY 'MKTRANS: TRANTXT OPEN FAILED ' WS-TXT-STATUS
               MOVE 16 TO RETURN-CODE
               STOP RUN
           END-IF
           OPEN OUTPUT OUT-FILE
           PERFORM 1000-READ-TXT
           PERFORM 2000-BUILD-RECORD THRU 2000-EXIT
               UNTIL END-OF-TXT
           CLOSE TXT-FILE OUT-FILE
           DISPLAY 'MKTRANS WROTE=' WS-WRITTEN
           STOP RUN.

       1000-READ-TXT.
           READ TXT-FILE
               AT END SET END-OF-TXT TO TRUE
           END-READ.

       2000-BUILD-RECORD.
           IF TXT-LINE = SPACES
               PERFORM 1000-READ-TXT
               GO TO 2000-EXIT
           END-IF
           MOVE SPACES TO WS-FIELDS
           UNSTRING TXT-LINE DELIMITED BY '|'
               INTO F-TYPE F-PART F-QTY F-UOM F-STOREROOM
                    F-BINLOC F-HAZMAT F-DATE F-ENTEREDBY
                    F-WORKORDER
           END-UNSTRING
           INITIALIZE TRAN-RECORD
           MOVE F-TYPE               TO TR-TRAN-TYPE
           MOVE F-PART               TO TR-PART-NUMBER
      *    A LEADING '#' MEANS "STORE THESE RAW DIGITS VERBATIM" SO
      *    TESTS CAN INJECT NON-NUMERIC / MALFORMED QUANTITIES.
           IF F-QTY(1:1) = '#'
               MOVE SPACES TO WS-RAW-QTY
               MOVE F-QTY(2:19) TO WS-RAW-QTY
               MOVE WS-RAW-QTY(1:9) TO TR-QUANTITY(1:9)
           ELSE
               COMPUTE TR-QUANTITY = FUNCTION NUMVAL(F-QTY)
           END-IF
           MOVE F-UOM                TO TR-UOM
           MOVE F-STOREROOM          TO TR-STOREROOM
           MOVE F-BINLOC             TO TR-BIN-LOCATION
           MOVE F-HAZMAT             TO TR-HAZMAT-CLASS
           MOVE FUNCTION NUMVAL(F-DATE) TO TR-TRAN-DATE
           MOVE F-ENTEREDBY          TO TR-ENTERED-BY
           MOVE F-WORKORDER          TO TR-WORK-ORDER
           WRITE TRAN-RECORD
           ADD 1 TO WS-WRITTEN
           PERFORM 1000-READ-TXT.
       2000-EXIT.
           EXIT.
