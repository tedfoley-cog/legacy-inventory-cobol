       IDENTIFICATION DIVISION.
       PROGRAM-ID. INVRPT.
      *****************************************************************
      * INVRPT - REORDER POINT EXCEPTION REPORT                       *
      *                                                               *
      * READS THE INVENTORY MASTER SEQUENTIALLY AND PRINTS EVERY      *
      * PART WHERE QTY ON HAND PLUS QTY ON ORDER HAS FALLEN BELOW     *
      * THE REORDER POINT. OUTPUT GOES TO SYSOUT AND IS PICKED UP     *
      * BY THE MATERIALS PLANNERS FROM THE SPOOL EACH MORNING.        *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT MASTER-FILE ASSIGN TO INVMAST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IM-PART-NUMBER
               FILE STATUS IS WS-MAST-STATUS.
           SELECT REPORT-FILE ASSIGN TO RPTOUT
               ORGANIZATION IS SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  MASTER-FILE.
           COPY INVMAST.
       FD  REPORT-FILE.
       01  REPORT-LINE                  PIC X(132).

       WORKING-STORAGE SECTION.
       01  WS-MAST-STATUS               PIC XX.
       01  WS-EOF-FLAG                  PIC X VALUE 'N'.
           88  END-OF-MASTER            VALUE 'Y'.
       01  WS-LINE-COUNT                PIC 9(3) VALUE 99.
       01  WS-PAGE-COUNT                PIC 9(5) VALUE ZERO.
       01  WS-AVAILABLE                 PIC S9(9)V99 COMP-3.

       01  WS-HEADER-1.
           05  FILLER                   PIC X(40)
               VALUE 'MERIDIAN AEROSTRUCTURES - MATERIALS'.
           05  FILLER                   PIC X(30)
               VALUE ' REORDER EXCEPTION REPORT'.
           05  FILLER                   PIC X(10) VALUE ' PAGE'.
           05  WS-HDR-PAGE              PIC ZZ,ZZ9.

       01  WS-DETAIL-LINE.
           05  WS-DTL-PART              PIC X(15).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  WS-DTL-DESC              PIC X(40).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  WS-DTL-ON-HAND           PIC ZZZ,ZZZ,ZZ9.99-.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  WS-DTL-ON-ORDER          PIC ZZZ,ZZZ,ZZ9.99-.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  WS-DTL-REORDER           PIC ZZZ,ZZZ,ZZ9.99-.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  WS-DTL-PLANNER           PIC X(4).

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT MASTER-FILE
           OPEN OUTPUT REPORT-FILE
           PERFORM 1000-READ-MASTER
           PERFORM 2000-CHECK-PART
               UNTIL END-OF-MASTER
           CLOSE MASTER-FILE REPORT-FILE
           STOP RUN.

       1000-READ-MASTER.
           READ MASTER-FILE
               AT END SET END-OF-MASTER TO TRUE
           END-READ.

       2000-CHECK-PART.
           COMPUTE WS-AVAILABLE =
               IM-QTY-ON-HAND + IM-QTY-ON-ORDER
           IF WS-AVAILABLE < IM-REORDER-POINT
               PERFORM 3000-PRINT-DETAIL
           END-IF
           PERFORM 1000-READ-MASTER.

       3000-PRINT-DETAIL.
           IF WS-LINE-COUNT > 55
               PERFORM 3100-PRINT-HEADER
           END-IF
           MOVE IM-PART-NUMBER    TO WS-DTL-PART
           MOVE IM-DESCRIPTION    TO WS-DTL-DESC
           MOVE IM-QTY-ON-HAND    TO WS-DTL-ON-HAND
           MOVE IM-QTY-ON-ORDER   TO WS-DTL-ON-ORDER
           MOVE IM-REORDER-POINT  TO WS-DTL-REORDER
           MOVE IM-PLANNER-CODE   TO WS-DTL-PLANNER
           WRITE REPORT-LINE FROM WS-DETAIL-LINE
           ADD 1 TO WS-LINE-COUNT.

       3100-PRINT-HEADER.
           ADD 1 TO WS-PAGE-COUNT
           MOVE WS-PAGE-COUNT TO WS-HDR-PAGE
           WRITE REPORT-LINE FROM WS-HEADER-1
               AFTER ADVANCING PAGE
           MOVE 1 TO WS-LINE-COUNT.
