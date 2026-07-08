       IDENTIFICATION DIVISION.
       PROGRAM-ID. INVEDIT.
      *****************************************************************
      * INVEDIT - TRANSACTION FIELD EDITS                             *
      *                                                               *
      * CALLED BY INVMAIN FOR EACH TRANSACTION. RETURNS 'P' OR 'F'    *
      * IN THE RESULT FIELD.                                          *
      *                                                               *
      * EDITS:                                                        *
      *  - TRAN TYPE MUST BE R, I, OR A                               *
      *  - PART NUMBER MUST NOT BE SPACES                             *
      *  - QUANTITY MUST BE NUMERIC AND NON-ZERO (EXCEPT TYPE A)      *
      *  - HAZMAT CLASS, IF PRESENT, MUST BE ON THE APPROVED TABLE    *
      *  - DATE MUST BE A VALID YYYYMMDD                              *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-HAZMAT-TABLE.
           05  FILLER                   PIC X(2) VALUE '  '.
           05  FILLER                   PIC X(2) VALUE '1A'.
           05  FILLER                   PIC X(2) VALUE '1B'.
           05  FILLER                   PIC X(2) VALUE '2C'.
           05  FILLER                   PIC X(2) VALUE '3F'.
           05  FILLER                   PIC X(2) VALUE '8C'.
       01  WS-HAZMAT-ENTRIES REDEFINES WS-HAZMAT-TABLE.
           05  WS-HAZMAT-CLASS          PIC X(2) OCCURS 6 TIMES
                                        INDEXED BY HZ-IDX.
       01  WS-DATE-WORK.
           05  WS-YEAR                  PIC 9(4).
           05  WS-MONTH                 PIC 9(2).
           05  WS-DAY                   PIC 9(2).

       LINKAGE SECTION.
       COPY INVTRAN.
       01  LS-EDIT-RESULT               PIC X.

       PROCEDURE DIVISION USING TRAN-RECORD, LS-EDIT-RESULT.
       0000-MAIN.
           MOVE 'P' TO LS-EDIT-RESULT
           PERFORM 1000-EDIT-TRAN-TYPE
           PERFORM 2000-EDIT-PART-NUMBER
           PERFORM 3000-EDIT-QUANTITY
           PERFORM 4000-EDIT-HAZMAT
           PERFORM 5000-EDIT-DATE
           GOBACK.

       1000-EDIT-TRAN-TYPE.
           IF TR-TRAN-TYPE NOT = 'R' AND 'I' AND 'A'
               MOVE 'F' TO LS-EDIT-RESULT
           END-IF.

       2000-EDIT-PART-NUMBER.
           IF TR-PART-NUMBER = SPACES
               MOVE 'F' TO LS-EDIT-RESULT
           END-IF.

       3000-EDIT-QUANTITY.
           IF TR-QUANTITY NOT NUMERIC
               MOVE 'F' TO LS-EDIT-RESULT
           ELSE
               IF TR-QUANTITY = ZERO AND TR-TRAN-TYPE NOT = 'A'
                   MOVE 'F' TO LS-EDIT-RESULT
               END-IF
           END-IF.

       4000-EDIT-HAZMAT.
           SET HZ-IDX TO 1
           SEARCH WS-HAZMAT-CLASS
               AT END MOVE 'F' TO LS-EDIT-RESULT
               WHEN WS-HAZMAT-CLASS (HZ-IDX) = TR-HAZMAT-CLASS
                   CONTINUE
           END-SEARCH.

       5000-EDIT-DATE.
           MOVE TR-TRAN-DATE TO WS-DATE-WORK
           IF WS-MONTH < 01 OR WS-MONTH > 12
               MOVE 'F' TO LS-EDIT-RESULT
           END-IF
           IF WS-DAY < 01 OR WS-DAY > 31
               MOVE 'F' TO LS-EDIT-RESULT
           END-IF.
