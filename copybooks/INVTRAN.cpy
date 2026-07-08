      *****************************************************************
      * INVTRAN - STOREROOM TRANSACTION RECORD (80 BYTES)             *
      * PRODUCED BY THE STOREROOM 3270 DATA ENTRY APPLICATION.        *
      *****************************************************************
       01  TRAN-RECORD.
           05  TR-TRAN-TYPE             PIC X.
      *        R = RECEIPT  I = ISSUE  A = ADJUSTMENT
           05  TR-PART-NUMBER           PIC X(15).
           05  TR-QUANTITY              PIC S9(7)V99.
           05  TR-UOM                   PIC X(3).
           05  TR-STOREROOM             PIC X(4).
           05  TR-BIN-LOCATION          PIC X(8).
           05  TR-HAZMAT-CLASS          PIC X(2).
           05  TR-TRAN-DATE             PIC 9(8).
      *        YYYYMMDD
           05  TR-ENTERED-BY            PIC X(8).
           05  TR-WORK-ORDER            PIC X(10).
           05  FILLER                   PIC X(12).
