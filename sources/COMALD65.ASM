;*****************************************************************
;
;  KGN COMAL for DOS65, "Structured COMAL version 2.1"
;
;  Reconstructed from the DOS65 program file COMALDOS65.BIN: an
;  8 byte file header, then $2000-$4DFF.
;
;  The same interpreter as the Elektor Junior version (see
;  COMAL.ASM for the description of the structures) with:
;   - console, printer and disk files through DOS65
;     (INPUT#, PRINT#, OPEN, CLOSE, CREATE, DEL, LOAD, SAVE,
;     CHAIN, DOS), DOS65 error messages
;   - INVERSE [OFF], CLS, AUTO, ONERR OFF, RESUME ["label"],
;     WAIT n (a delay), ":" between statements, IN$
;   - CASE dispatches correctly and CONT gives CAN'T CONTINUE
;  The code is at the same addresses as in the Junior version,
;  except for the changed routines; the new code is at $4800.
;
;  Labels: names from Microsoft's M6502.MAC source where the code
;  is the same, the names of the Junior version (COMAL.ASM) for
;  the COMAL code, otherwise new; AUTFL, CLOALL and IOBUF are the
;  names in the remains of the original source text at $4D61.
;  Line comments without a mark come from M6502.MAC (identical
;  code); comments marked (*) are new, as are all block comments,
;  table comments and equates.
;  The DOS65 entry points are named after what COMAL does with
;  them; names with a "?" in the comment are guesses.
;  Lines marked "unused" are never executed.
;
;  Build:  tasm -65 -b COMALD65.ASM COMALD65.BIN
;  (ptasm takes the same options); the binary includes the
;  8 byte header and is identical to the DOS65 file.
;
;*****************************************************************
;
; DOS65 entry points
;
DOSRET  .EQU    $C003           ;BACK TO DOS (DOS WITHOUT A COMMAND)
DOSCMD  .EQU    $C006           ;EXECUTE THE DOS COMMAND AT (A HIGH, Y LOW)
CLSALL  .EQU    $C00F           ;CLOSE ALL FILES
BSCODE  .EQU    $C015           ;BYTE: BACKSPACE CODE OF THE TERMINAL
KEYIN   .EQU    $C020           ;GET A KEY, NO ECHO
CONOUT  .EQU    $C023           ;PRINT A ON THE SCREEN
DOSC2F  .EQU    $C02F           ;? (END OF AUTO)
DOSC32  .EQU    $C032           ;? (AUTO: AFTER THE LINE NUMBER IS IN BUF)
PRTERR  .EQU    $C038           ;PRINT THE DOS ERROR MESSAGE FOR A
UPCASE  .EQU    $C041           ;? CONVERT A TO UPPER CASE (CRUNCH)
DOSC47  .EQU    $C047           ;? CONVERT DOS ERROR A FOR ONERR
DOSC65  .EQU    $C065           ;? AFTER CREATE, A = $C0
PRTOUT  .EQU    $CA09           ;PRINT A ON THE PRINTER
BRKTST  .EQU    $CA1E           ;BREAK TEST
SETBRK  .EQU    $CA2D           ;SET THE BREAK VECTOR TO (A HIGH, Y LOW)
VIDATT  .EQU    $CA45           ;VIDEO ATTRIBUTE: A = 5 INVERSE, 4 NORMAL
FGETC   .EQU    $D003           ;READ A BYTE FROM FILE X
FPUTC   .EQU    $D00C           ;WRITE A TO FILE X
FREAD   .EQU    $D01E           ;READ A BLOCK FROM FILE X, PARAMETERS AT (A HIGH, Y LOW)
FWRITE  .EQU    $D027           ;WRITE A BLOCK TO FILE X, PARAMETERS AT (A HIGH, Y LOW)
FSEEK   .EQU    $D030           ;POSITION FILE X, PARAMETERS AT (A HIGH, Y LOW)
FCREAT  .EQU    $D039           ;CREATE THE FILE NAMED AT (A HIGH, Y LOW), MODE X
FOPEN   .EQU    $D042           ;OPEN THE FILE NAMED AT (A HIGH, Y LOW), MODE X; A = HANDLE
FCLOSE  .EQU    $D04B           ;CLOSE FILE X
FDEL    .EQU    $D054           ;DELETE FILE X
;
; DOS65 file I/O of COMAL
;
FILTAB  .EQU    $0300           ;4 BYTES PER CHANNEL 1-9: HANDLE, RECORD LENGTH HI, LO
SEEKPB  .EQU    $0324           ;FSEEK PARAMETERS: MODE, POSITION (3 BYTES, HI FIRST)
RECNUM  .EQU    $0328           ;RECORD NUMBER
RECCNT  .EQU    $032A           ;COUNTER FOR THE MULTIPLICATION
IOBUF   .EQU    $9000           ;RECORD BUFFER
MEMTOP  .EQU    $A000           ;END OF COMAL'S MEMORY
EOFCH   .EQU    $1C             ;END OF FILE CHARACTER
RECEND  .EQU    $1E             ;FILLS THE REST OF A RECORD
CONCH   .EQU    $0A             ;CHANNEL NUMBER OF THE CONSOLE
PRTCH   .EQU    $0B             ;CHANNEL NUMBER OF THE PRINTER
;
; Page one and two
;
STACK   .EQU    $0100           ;6502 STACK, COMAL STRUCTURE FRAMES
FBUFFR  .EQU    $0100           ;BUFFER FOR "FOUT"
BUF     .EQU    $0200           ;INPUT LINE BUFFER
;
; Page zero: Microsoft names (M6502.MAC), Applesoft II names for
; the Applesoft additions, new names for the COMAL cells
;
START   .EQU    $00             ;JMP READY (JMP INIT BEFORE THE COLD START)
RDYJSR  .EQU    $03             ;JMP STROUT
ADRAYI  .EQU    $06             ;ADDRESS OF AYINT (NOT SET)
ADRGAY  .EQU    $08             ;ADDRESS OF GIVAYF (NOT SET)
USRPOK  .EQU    $0A             ;JMP FCERR, CHANGED BY THE USER FOR USR
CHARAC  .EQU    $0D             ;A DELIMITING CHARACTER
INTEGR  .EQU    CHARAC          ;A ONE-BYTE INTEGER FROM "QINT"
ENDCHR  .EQU    $0E             ;THE OTHER DELIMITING CHARACTER
COUNT   .EQU    $0F             ;A GENERAL COUNTER
DIMFLG  .EQU    $10             ;IN GETTING A POINTER TO A VARIABLE
VALTYP  .EQU    $11             ;THE TYPE INDICATOR: FF STRING, 00 NUMERIC
INTFLG  .EQU    $12             ;TELLS IF INTEGER
DORES   .EQU    $13             ;WHETHER CAN OR CAN'T CRUNCH RES'D WORDS
GARBFL  .EQU    DORES           ;WHETHER TO DO GARBAGE COLLECTION
SUBFLG  .EQU    $14             ;FLAG WHETHER SUB'D VARIABLE ALLOWED
INPFLG  .EQU    $15             ;FLAGS WHETHER WE ARE DOING "INPUT"
TANSGN  .EQU    $16             ;USED IN DETERMINING SIGN OF TANGENT
DOMASK  .EQU    TANSGN          ;MASK IN USE BY RELATION OPERATIONS
AUTFL   .EQU    $20             ;AUTO: 81 START, 80 ON, 0 OFF
AUTLIN  .EQU    $21             ;AUTO: LINE NUMBER
AUTSTP  .EQU    $23             ;AUTO: STEP
IOCHN   .EQU    $25             ;CURRENT CHANNEL: CONCH, PRTCH OR A FILE HANDLE
IOBUFP  .EQU    $26             ;START OF IOBUF (FREAD/FWRITE PARAMETERS)
RECLEN  .EQU    $28             ;RECORD LENGTH OF THE CHANNEL (0: SEQUENTIAL)
IOMODE  .EQU    $2A             ;0 NONE, 1 PRINT#, 2 INPUT#
IOPTR   .EQU    $2B             ;POINTER IN IOBUF
BSCHR   .EQU    $2D             ;BACKSPACE CODE
PARPTR  .EQU    $19             ;TEXT POINTER IN THE PROC LINE (PARAMETERS)
LASTCH  .EQU    $1B             ;LAST CHARACTER PRINTED
TRMPOS  .EQU    $1C             ;POSITION OF TERMINAL CARRIAGE
OPNTOK  .EQU    $1D             ;SKPBLK: TOKEN THAT OPENS A NESTED BLOCK
CLSTOK  .EQU    $1E             ;SKPBLK: TOKEN THAT CLOSES A NESTED BLOCK
RENSTP  .EQU    $3A             ;RENUMBER STEP
RENLIN  .EQU    $3C             ;RENUMBER LINE NUMBER
BRKFLG  .EQU    $45             ;80: BREAK KEY SEEN
LINNUM  .EQU    $50             ;LOCATION TO STORE LINE NUMBER
POKER   .EQU    LINNUM          ;SET UP LOCATION USED BY POKE
TEMPPT  .EQU    $52             ;POINTER AT FIRST FREE TEMP DESCRIPTOR
LASTPT  .EQU    $53             ;POINTER TO LAST-USED STRING TEMPORARY
TEMPST  .EQU    $55             ;STORAGE FOR NUMTMP TEMP DESCRIPTORS
INDEX1  .EQU    $5E             ;INDEXES
INDEX   .EQU    INDEX1
INDEX2  .EQU    $60
RESHO   .EQU    $62             ;RESULT OF MULTIPLIER AND DIVIDER
RESMOH  .EQU    $63
RESMO   .EQU    $64
ADDEND  .EQU    RESMO           ;TEMPORARY USED BY "UMULT"
RESLO   .EQU    $65
TXTTAB  .EQU    $67             ;POINTER TO BEGINNING OF TEXT
VARTAB  .EQU    $69             ;POINTER TO START OF SIMPLE VARIABLE SPACE
ARYTAB  .EQU    $6B             ;POINTER TO BEGINNING OF ARRAY TABLE
STREND  .EQU    $6D             ;END OF STORAGE IN USE
FRETOP  .EQU    $6F             ;TOP OF STRING FREE SPACE
FRESPC  .EQU    $71             ;POINTER TO NEW STRING
MEMSIZ  .EQU    $73             ;HIGHEST LOCATION IN MEMORY
CURLIN  .EQU    $75             ;CURRENT LINE #
OLDLIN  .EQU    $77             ;OLD LINE NUMBER (SETUP BY STOP OR END)
OLDTXT  .EQU    $79             ;OLD TEXT POINTER
DATLIN  .EQU    $7B             ;DATA LINE # -- REMEMBER FOR ERRORS
DATPTR  .EQU    $7D             ;POINTER TO DATA
INPPTR  .EQU    $7F             ;THIS REMEMBERS WHERE INPUT IS COMING FROM
VARNAM  .EQU    $81             ;VARIABLE'S NAME IS STORED HERE
VARPNT  .EQU    $83             ;POINTER TO VARIABLE IN MEMORY
FDECPT  .EQU    VARPNT          ;POINTER INTO POWER OF TENS OF "FOUT"
FORPNT  .EQU    $85             ;A VARIABLE'S POINTER FOR "FOR" LOOPS AND "LET"
LSTPNT  .EQU    FORPNT          ;PNTR TO LIST STRING
ANDMSK  .EQU    FORPNT          ;THE MASK USED BY WAIT FOR ANDING
EORMSK  .EQU    FORPNT+1        ;THE MASK FOR EORING IN WAIT
OPPTR   .EQU    $87             ;POINTER TO CURRENT OP'S ENTRY IN "OPTAB"
VARTXT  .EQU    OPPTR           ;POINTER INTO LIST OF VARIABLES
OPMASK  .EQU    $89             ;MASK CREATED BY CURRENT OPERATOR
DEFPNT  .EQU    $8A             ;POINTER USED IN FUNCTION DEFINITION
GRBPNT  .EQU    DEFPNT          ;ANOTHER USED IN GARBAGE COLLECTION
TEMPF3  .EQU    DEFPNT          ;A THIRD FAC TEMPORARY (5 BYTES)
DSCPNT  .EQU    $8C             ;POINTER TO A STRING DESCRIPTOR
FOUR6   .EQU    $8F             ;VARIABLE CONSTANT USED BY GARB COLLECT
JMPER   .EQU    $90             ;JMP OPCODE
SIZE    .EQU    $91
OLDOV   .EQU    $92             ;THE OLD OVERFLOW
TEMPF1  .EQU    $93             ;A FAC TEMPORARY (5 BYTES)
HIGHDS  .EQU    $94             ;DESINATION OF HIGHEST ELEMENT IN BLT
ARYPNT  .EQU    HIGHDS          ;A POINTER USED IN ARRAY BUILDING
HIGHTR  .EQU    $96             ;SOURCE OF HIGHEST ELEMENT TO MOVE
TEMPF2  .EQU    $98             ;A FAC TEMPORARY (5 BYTES)
LOWDS   .EQU    $99             ;LOCATION OF LAST BYTE TRANSFERRED INTO
DECCNT  .EQU    LOWDS           ;NUMBER OF PLACES BEFORE DECIMAL POINT
TENEXP  .EQU    LOWDS+1         ;HAS A DPT BEEN INPUT?
LOWTR   .EQU    $9B             ;LAST THING TO MOVE IN BLT
GRBTOP  .EQU    LOWTR           ;A POINTER USED IN GARBAGE COLLECTION
DPTFLG  .EQU    LOWTR           ;BASE TEN EXPONENT
EXPSGN  .EQU    LOWTR+1         ;SIGN OF BASE TEN EXPONENT
FACEXP  .EQU    $9D             ;FLOATING ACCUMULATOR (FAC): EXPONENT
FAC     .EQU    FACEXP
DSCTMP  .EQU    FACEXP          ;THIS IS WHERE TEMP DESCS ARE BUILT
FACHO   .EQU    $9E             ;MOST SIGNIFICANT BYTE OF MANTISSA
FACMOH  .EQU    $9F             ;ONE MORE
FACMO   .EQU    $A0             ;MIDDLE ORDER OF MANTISSA
INDICE  .EQU    FACMO           ;INDICE IS SET UP HERE BY "QINT"
FACLO   .EQU    $A1             ;LEAST SIG BYTE OF MANTISSA
FACSGN  .EQU    $A2             ;SIGN OF FAC (0 OR -1) WHEN UNPACKED
SGNFLG  .EQU    $A3             ;SIGN OF FAC IS PRESERVED HERE BY "FIN"
DEGREE  .EQU    SGNFLG          ;A COUNT USED BY POLYNOMIALS
BITS    .EQU    $A4             ;SOMETHING FOR "SHIFTR" TO USE
ARGEXP  .EQU    $A5             ;ARG: SECOND FLOATING ACCUMULATOR
ARGHO   .EQU    $A6
ARGMOH  .EQU    $A7
ARGMO   .EQU    $A8
ARGLO   .EQU    $A9
ARGSGN  .EQU    $AA
ARISGN  .EQU    $AB             ;A SIGN REFLECTING THE RESULT
STRNG1  .EQU    ARISGN          ;POINTER TO A STRING OR DESCRIPTOR
FACOV   .EQU    $AC             ;OVERFLOW BYTE OF THE FAC
FBUFPT  .EQU    $AD             ;POINTER INTO FBUFFR USED BY FOUT
BUFPTR  .EQU    FBUFPT          ;POINTER TO BUF USED BY "CRUNCH"
STRNG2  .EQU    FBUFPT          ;POINTER TO STRING OR DESC
POLYPT  .EQU    FBUFPT          ;POINTER INTO POLYNOMIAL COEFFICIENTS
CURTOL  .EQU    FBUFPT          ;ABSOLUTE LINEAR INDEX IS FORMED HERE
PRGEND  .EQU    $AF             ;END OF PROGRAM (APPLESOFT NAME)
CHRGET  .EQU    $B1             ;CHRGET: INCREMENT TXTPTR, THEN CHRGOT
CHRGOT  .EQU    $B7             ;CHRGOT: LDA (TXTPTR), SKIP SPACES, TEST DIGIT
TXTPTR  .EQU    $B8             ;TEXT POINTER (OPERAND OF THE LDA)
QNUM    .EQU    $BA             ;REST OF CHRGET
RNDX    .EQU    $C9             ;RANDOM NUMBER
LOCK    .EQU    $D6             ;80: RUN ON ANY COMMAND (APPLESOFT LOCK, ALWAYS 0)
ERRFLG  .EQU    $D8             ;80: ONERR ACTIVE
ERRLIN  .EQU    $DA             ;LINE NUMBER WHERE THE ERROR OCCURED
ERRPOS  .EQU    $DC             ;TXTPTR OF THE STATEMENT WITH THE ERROR
ERRNUM  .EQU    $DE             ;ERROR NUMBER (FF: BREAK)
ERRSTK  .EQU    $DF             ;STACK POINTER OF THE STATEMENT WITH THE ERROR
WRKPTR  .EQU    $E0             ;POINTER OR TWO TOKENS FOR SKPBLK, FINDPR, RUN
CASPTR  .EQU    $F0             ;CASE: POINTER TO THE VARIABLE
NAMLEN  .EQU    CASPTR+1        ;FINDPR: LENGTH OF THE NAME
INDENT  .EQU    $F2             ;LIST: INDENTATION
SRCHTK  .EQU    INDENT          ;FINDPR: TOKEN TO SEARCH FOR (PROC OR LABEL)
ONTXT   .EQU    $F4             ;ONERR: TXTPTR OF THE ONERR GOTO STATEMENT
ONLIN   .EQU    $F6             ;ONERR: ITS LINE NUMBER
STKSAV  .EQU    $F8             ;STACK POINTER AT THE START OF EACH STATEMENT
TMPD0   .EQU    $D0             ;FILE I/O TEMPORARIES
POINTL  .EQU    $FA             ;LOAD/SAVE: ADDRESS (FREAD/FWRITE PARAMETERS)
POINTH  .EQU    $FB
FLEN    .EQU    $FC             ;LOAD/SAVE: LENGTH
LOFBUF  .EQU    $FF             ;THE LOW FAC BUFFER
;
PRGTXT  .EQU    $5000           ;PROGRAM TEXT STARTS HERE
CR      .EQU    $0D             ;CARRIAGE RETURN
BLANK   .EQU    $20             ;SPACE
;
; DOS65 file header
;
        .ORG    $1FF8
        .BYTE   $02             ;(HEADER BYTES AS IN THE FILE)
        .WORD   $3000           ;ENTRY: COLD START
        .BYTE   $01
        .WORD   $2000           ;LOAD ADDRESS
        .WORD   $2E00           ;LENGTH
;
; Tokens (keyword table RESLST)
;
ENDTK   .EQU    $80             ;END.
FORTK   .EQU    $81             ;FOR
EFORTK  .EQU    $82             ;ENDFOR
DATATK  .EQU    $83             ;DATA
INPTK   .EQU    $84             ;INPUT
DELTK   .EQU    $85             ;DELETE
DIMTK   .EQU    $86             ;DIM
READTK  .EQU    $87             ;READ
RENTK   .EQU    $88             ;RENUMBER
INVTK   .EQU    $89             ;INVERSE
CLSTK   .EQU    $8A             ;CLS
ONTK    .EQU    $8B             ;ON:
CALLTK  .EQU    $8C             ;CALL
OFFTK   .EQU    $8E             ;OFF
ELSETK  .EQU    $90             ;ELSE
EWHLTK  .EQU    $92             ;ENDWHILE
WHILTK  .EQU    $93             ;WHILE
DOTK    .EQU    $94             ;DO:
UNTLTK  .EQU    $95             ;UNTIL
DOSTK   .EQU    $96             ;DOS
PROCTK  .EQU    $98             ;PROC
EXECTK  .EQU    $99             ;EXEC:
EPROTK  .EQU    $9A             ;ENDPROC
CRETK   .EQU    $9B             ;CREATE
OPENTK  .EQU    $9C             ;OPEN
CLOSTK  .EQU    $9D             ;CLOSE
DELFTK  .EQU    $9E             ;DEL
CHNTK   .EQU    $9F             ;CHAIN
ASSGTK  .EQU    $A1             ;:=
AUTOTK  .EQU    $A3             ;AUTO
LABLTK  .EQU    $A4             ;LABEL:
ONERTK  .EQU    $A5             ;ONERR
RESMTK  .EQU    $A6             ;RESUME
REPTTK  .EQU    $A7             ;REPEAT
EIFTK   .EQU    $A8             ;ENDIF
ECASTK  .EQU    $AA             ;ENDCASE
GOTOTK  .EQU    $AB             ;GOTO
RUNTK   .EQU    $AC             ;RUN
IFTK    .EQU    $AD             ;IF
RESTTK  .EQU    $AE             ;RESTORE
CASETK  .EQU    $B0             ;CASE
OTHRTK  .EQU    $B1             ;OTHERWISE
REMTK   .EQU    $B2             ;//
STOPTK  .EQU    $B3             ;STOP
WHENTK  .EQU    $B4             ;WHEN
WAITTK  .EQU    $B5             ;WAIT
LOADTK  .EQU    $B6             ;LOAD
SAVETK  .EQU    $B7             ;SAVE
DEFTK   .EQU    $B8             ;DEF
POKETK  .EQU    $B9             ;POKE
PRINTK  .EQU    $BA             ;PRINT
CONTTK  .EQU    $BB             ;CONT
LISTTK  .EQU    $BC             ;LIST
CLRTK   .EQU    $BD             ;CLEAR
GETTK   .EQU    $BE             ;GET
NEWTK   .EQU    $BF             ;NEW
TABTK   .EQU    $C0             ;TAB(
TOTK    .EQU    $C1             ;TO
FNTK    .EQU    $C2             ;FN
SPCTK   .EQU    $C3             ;SPC(
THENTK  .EQU    $C4             ;THEN
ATTK    .EQU    $C5             ;(EMPTY SLOT, AT IN APPLESOFT)
NOTTK   .EQU    $C6             ;NOT
STEPTK  .EQU    $C7             ;STEP
PLUSTK  .EQU    $C8             ;+
MINUTK  .EQU    $C9             ;-
MULTK   .EQU    $CA             ;*
DIVTK   .EQU    $CB             ;/
POWTK   .EQU    $CC             ;^
ANDTK   .EQU    $CD             ;AND
ORTK    .EQU    $CE             ;OR
GREATK  .EQU    $CF             ;>
EQULTK  .EQU    $D0             ;=
LESSTK  .EQU    $D1             ;<
ONEFUN  .EQU    $D2             ;SGN
USRTK   .EQU    $D5             ;USR
INSTK   .EQU    $D7             ;IN$
;
; Error numbers: offsets into ERRTAB
;
ERRNF   .EQU    $00             ;NEXT WITHOUT FOR
ERRSN   .EQU    $10             ;SYNTAX
ERRRG   .EQU    $16             ;ENDPROC WITHOUT EXEC
ERROD   .EQU    $2A             ;OUT OF DATA
ERRFC   .EQU    $35             ;ILLEGAL QUANTITY
ERROV   .EQU    $45             ;OVERFLOW
ERROM   .EQU    $4D             ;OUT OF MEMORY
ERRUS   .EQU    $5A             ;UNDEF'PROCEDURE
ERRBS   .EQU    $6B             ;BAD SUBSCRIPT
ERRDD   .EQU    $78             ;REDIM'D ARRAY
ERRDV0  .EQU    $85             ;DIVISION BY ZERO
ERRID   .EQU    $95             ;ILLEGAL DIRECT
ERRTM   .EQU    $A3             ;TYPE MISMATCH
ERRLS   .EQU    $B0             ;STRING TOO LONG
ERRST   .EQU    $BF             ;BAD FLOW OF CONTROL
ERRCN   .EQU    $D2             ;CAN'T CONTINUE
ERRUF   .EQU    $E0             ;UNDEF'D FUNCTION
ERRBRK  .EQU    $FF             ;BREAK (ONLY SEEN BY ONERR)

        .ORG    $2000
;
;Statement dispatch table: address-1 of the routine for tokens
;$80-$BF; entries for tokens without a keyword are unused
;
STMDSP  .WORD   END-1           ;80 END.
        .WORD   FOR-1           ;81 FOR
        .WORD   NEXT-1          ;82 ENDFOR
        .WORD   DATA-1          ;83 DATA
        .WORD   INPCH-1         ;84 INPUT
        .WORD   DELETE-1        ;85 DELETE
        .WORD   DIM-1           ;86 DIM
        .WORD   READ-1          ;87 READ
        .WORD   RENUM-1         ;88 RENUMBER
        .WORD   INVERS-1        ;89 INVERSE
        .WORD   CLS-1           ;8A CLS
        .WORD   ON-1            ;8B ON:
        .WORD   CALL-1          ;8C CALL
        .WORD   $FFFF           ;8D (NO KEYWORD) UNUSED
        .WORD   ENDREL2-1       ;8E OFF
        .WORD   $FFFF           ;8F (NO KEYWORD) UNUSED
        .WORD   ELSE-1          ;90 ELSE
        .WORD   $FFFF           ;91 (NO KEYWORD) UNUSED
        .WORD   ENDWHL-1        ;92 ENDWHILE
        .WORD   WHILE-1         ;93 WHILE
        .WORD   SNERR-1         ;94 DO:
        .WORD   UNTIL-1         ;95 UNTIL
        .WORD   DOS-1           ;96 DOS
        .WORD   $FFFF           ;97 (NO KEYWORD) UNUSED
        .WORD   SNERR-1         ;98 PROC
        .WORD   EXEC-1          ;99 EXEC:
        .WORD   ENDPRC-1        ;9A ENDPROC
        .WORD   CREATE-1        ;9B CREATE
        .WORD   OPEN-1          ;9C OPEN
        .WORD   CLOSE-1         ;9D CLOSE
        .WORD   DEL-1           ;9E DEL
        .WORD   CHAIN-1         ;9F CHAIN
        .WORD   $FFFF           ;A0 (NO KEYWORD) UNUSED
        .WORD   SNERR-1         ;A1 :=
        .WORD   $FFFF           ;A2 (NO KEYWORD) UNUSED
        .WORD   AUTO-1          ;A3 AUTO
        .WORD   REM-1           ;A4 LABEL:
        .WORD   ONERR-1         ;A5 ONERR
        .WORD   RESUM-1         ;A6 RESUME
        .WORD   REPEAT-1        ;A7 REPEAT
        .WORD   ENDIF-1         ;A8 ENDIF
        .WORD   $4261           ;A9 (NO KEYWORD) UNUSED
        .WORD   ENDCAS-1        ;AA ENDCASE
        .WORD   GOTO-1          ;AB GOTO
        .WORD   CRUN-1          ;AC RUN
        .WORD   IF-1            ;AD IF
        .WORD   RESTOR-1        ;AE RESTORE
        .WORD   $03F4           ;AF (NO KEYWORD) UNUSED
        .WORD   CASE-1          ;B0 CASE
        .WORD   WHEN-1          ;B1 OTHERWISE
        .WORD   REM-1           ;B2 //
        .WORD   STOPBK-1        ;B3 STOP
        .WORD   WHEN-1          ;B4 WHEN
        .WORD   FNWAIT-1        ;B5 WAIT
        .WORD   LOAD-1          ;B6 LOAD
        .WORD   SAVE-1          ;B7 SAVE
        .WORD   DEF-1           ;B8 DEF
        .WORD   POKE-1          ;B9 POKE
        .WORD   PRNCH-1         ;BA PRINT
        .WORD   CONT-1          ;BB CONT
        .WORD   LIST-1          ;BC LIST
        .WORD   CLEAR-1         ;BD CLEAR
        .WORD   GET-1           ;BE GET
        .WORD   SCRATH-1        ;BF NEW
;
;Function dispatch table: tokens $D2-$EA (ONEFUN...)
;
FUNDSP  .WORD   SGN             ;D2 SGN
        .WORD   INT             ;D3 INT
        .WORD   ABS             ;D4 ABS
        .WORD   USRPOK          ;D5 USR, JMP USRPOK
        .WORD   FRE             ;D6 FRE
        .WORD   $FFFF           ;D7 IN$
        .WORD   POS             ;D8 POS
        .WORD   RES             ;D9 RES
        .WORD   SQR             ;DA SQR
        .WORD   RND             ;DB RND
        .WORD   LOG             ;DC LOG
        .WORD   EXP             ;DD EXP
        .WORD   COS             ;DE COS
        .WORD   SIN             ;DF SIN
        .WORD   TAN             ;E0 TAN
        .WORD   ATN             ;E1 ATN
        .WORD   PEEK            ;E2 PEEK
        .WORD   LEN             ;E3 LEN
        .WORD   STR             ;E4 STR$
        .WORD   VAL             ;E5 VAL
        .WORD   ASC             ;E6 ASC
        .WORD   CHR             ;E7 CHR$
        .WORD   LEFT            ;E8 LEFT$
        .WORD   RIGHT           ;E9 RIGHT$
        .WORD   MID             ;EA MID$
;
;Operator table: precedence, address-1
;
OPTAB   .BYTE   $79             ;+ (PLUSTK)
        .WORD   FADDT-1
        .BYTE   $79             ;- (MINUTK)
        .WORD   FSUBT-1
        .BYTE   $7B             ;* (MULTK)
        .WORD   FMULTT-1
        .BYTE   $7B             ;/ (DIVTK)
        .WORD   FDIVT-1
        .BYTE   $7D             ;^ (POWTK)
        .WORD   FPWRT-1
        .BYTE   $50             ;AND (ANDTK), LOGICAL
        .WORD   ANDLOG-1
        .BYTE   $46             ;OR (ORTK), LOGICAL
        .WORD   ORLOG-1
        .BYTE   $7F             ;UNARY MINUS
        .WORD   NEGOP-1
        .BYTE   $7F             ;NOT
        .WORD   NOTOP-1
        .BYTE   $64             ;RELATIONAL OPERATORS
        .WORD   DOREL-1
;
;Keyword table: bit 7 set in the last character; $81 is an
;empty slot. Ends with $00.
;
RESLST  .TEXT   "END"           ;80
        .BYTE   '.'+$80
        .TEXT   "FO"            ;81
        .BYTE   'R'+$80
        .TEXT   "ENDFO"         ;82
        .BYTE   'R'+$80
        .TEXT   "DAT"           ;83
        .BYTE   'A'+$80
        .TEXT   "INPU"          ;84
        .BYTE   'T'+$80
        .TEXT   "DELET"         ;85
        .BYTE   'E'+$80
        .TEXT   "DI"            ;86
        .BYTE   'M'+$80
        .TEXT   "REA"           ;87
        .BYTE   'D'+$80
        .TEXT   "RENUMBE"       ;88
        .BYTE   'R'+$80
        .TEXT   "INVERS"        ;89
        .BYTE   'E'+$80
        .TEXT   "CL"            ;8A
        .BYTE   'S'+$80
        .TEXT   "ON"            ;8B
        .BYTE   ':'+$80
        .TEXT   "CAL"           ;8C
        .BYTE   'L'+$80
        .BYTE   $01+$80         ;8D (EMPTY SLOT)
        .TEXT   "OF"            ;8E
        .BYTE   'F'+$80
        .BYTE   $01+$80         ;8F (EMPTY SLOT)
        .TEXT   "ELS"           ;90
        .BYTE   'E'+$80
        .BYTE   $01+$80         ;91 (EMPTY SLOT)
        .TEXT   "ENDWHIL"       ;92
        .BYTE   'E'+$80
        .TEXT   "WHIL"          ;93
        .BYTE   'E'+$80
        .TEXT   "DO"            ;94
        .BYTE   ':'+$80
        .TEXT   "UNTI"          ;95
        .BYTE   'L'+$80
        .TEXT   "DO"            ;96
        .BYTE   'S'+$80
        .BYTE   $01+$80         ;97 (EMPTY SLOT)
        .TEXT   "PRO"           ;98
        .BYTE   'C'+$80
        .TEXT   "EXEC"          ;99
        .BYTE   ':'+$80
        .TEXT   "ENDPRO"        ;9A
        .BYTE   'C'+$80
        .TEXT   "CREAT"         ;9B
        .BYTE   'E'+$80
        .TEXT   "OPE"           ;9C
        .BYTE   'N'+$80
        .TEXT   "CLOS"          ;9D
        .BYTE   'E'+$80
        .TEXT   "DE"            ;9E
        .BYTE   'L'+$80
        .TEXT   "CHAI"          ;9F
        .BYTE   'N'+$80
        .BYTE   $01+$80         ;A0 (EMPTY SLOT)
        .TEXT   ":"             ;A1
        .BYTE   '='+$80
        .BYTE   $01+$80         ;A2 (EMPTY SLOT)
        .TEXT   "AUT"           ;A3
        .BYTE   'O'+$80
        .TEXT   "LABEL"         ;A4
        .BYTE   ':'+$80
        .TEXT   "ONER"          ;A5
        .BYTE   'R'+$80
        .TEXT   "RESUM"         ;A6
        .BYTE   'E'+$80
        .TEXT   "REPEA"         ;A7
        .BYTE   'T'+$80
        .TEXT   "ENDI"          ;A8
        .BYTE   'F'+$80
        .BYTE   $01+$80         ;A9 (EMPTY SLOT)
        .TEXT   "ENDCAS"        ;AA
        .BYTE   'E'+$80
        .TEXT   "GOT"           ;AB
        .BYTE   'O'+$80
        .TEXT   "RU"            ;AC
        .BYTE   'N'+$80
        .TEXT   "I"             ;AD
        .BYTE   'F'+$80
        .TEXT   "RESTOR"        ;AE
        .BYTE   'E'+$80
        .BYTE   $01+$80         ;AF (EMPTY SLOT)
        .TEXT   "CAS"           ;B0
        .BYTE   'E'+$80
        .TEXT   "OTHERWIS"      ;B1
        .BYTE   'E'+$80
        .TEXT   "/"             ;B2
        .BYTE   '/'+$80
        .TEXT   "STO"           ;B3
        .BYTE   'P'+$80
        .TEXT   "WHE"           ;B4
        .BYTE   'N'+$80
        .TEXT   "WAI"           ;B5
        .BYTE   'T'+$80
        .TEXT   "LOA"           ;B6
        .BYTE   'D'+$80
        .TEXT   "SAV"           ;B7
        .BYTE   'E'+$80
        .TEXT   "DE"            ;B8
        .BYTE   'F'+$80
        .TEXT   "POK"           ;B9
        .BYTE   'E'+$80
        .TEXT   "PRIN"          ;BA
        .BYTE   'T'+$80
        .TEXT   "CON"           ;BB
        .BYTE   'T'+$80
        .TEXT   "LIS"           ;BC
        .BYTE   'T'+$80
        .TEXT   "CLEA"          ;BD
        .BYTE   'R'+$80
        .TEXT   "GE"            ;BE
        .BYTE   'T'+$80
        .TEXT   "NE"            ;BF
        .BYTE   'W'+$80
        .TEXT   "TAB"           ;C0
        .BYTE   '('+$80
        .TEXT   "T"             ;C1
        .BYTE   'O'+$80
        .TEXT   "F"             ;C2
        .BYTE   'N'+$80
        .TEXT   "SPC"           ;C3
        .BYTE   '('+$80
        .TEXT   "THE"           ;C4
        .BYTE   'N'+$80
        .BYTE   $01+$80         ;C5 (EMPTY SLOT)
        .TEXT   "NO"            ;C6
        .BYTE   'T'+$80
        .TEXT   "STE"           ;C7
        .BYTE   'P'+$80
        .BYTE   '+'+$80         ;C8
        .BYTE   '-'+$80         ;C9
        .BYTE   '*'+$80         ;CA
        .BYTE   '/'+$80         ;CB
        .BYTE   '^'+$80         ;CC
        .TEXT   "AN"            ;CD
        .BYTE   'D'+$80
        .TEXT   "O"             ;CE
        .BYTE   'R'+$80
        .BYTE   '>'+$80         ;CF
        .BYTE   '='+$80         ;D0
        .BYTE   '<'+$80         ;D1
        .TEXT   "SG"            ;D2
        .BYTE   'N'+$80
        .TEXT   "IN"            ;D3
        .BYTE   'T'+$80
        .TEXT   "AB"            ;D4
        .BYTE   'S'+$80
        .TEXT   "US"            ;D5
        .BYTE   'R'+$80
        .TEXT   "FR"            ;D6
        .BYTE   'E'+$80
        .TEXT   "IN"            ;D7
        .BYTE   '$'+$80
        .TEXT   "PO"            ;D8
        .BYTE   'S'+$80
        .TEXT   "RE"            ;D9
        .BYTE   'S'+$80
        .TEXT   "SQ"            ;DA
        .BYTE   'R'+$80
        .TEXT   "RN"            ;DB
        .BYTE   'D'+$80
        .TEXT   "LO"            ;DC
        .BYTE   'G'+$80
        .TEXT   "EX"            ;DD
        .BYTE   'P'+$80
        .TEXT   "CO"            ;DE
        .BYTE   'S'+$80
        .TEXT   "SI"            ;DF
        .BYTE   'N'+$80
        .TEXT   "TA"            ;E0
        .BYTE   'N'+$80
        .TEXT   "AT"            ;E1
        .BYTE   'N'+$80
        .TEXT   "PEE"           ;E2
        .BYTE   'K'+$80
        .TEXT   "LE"            ;E3
        .BYTE   'N'+$80
        .TEXT   "STR"           ;E4
        .BYTE   '$'+$80
        .TEXT   "VA"            ;E5
        .BYTE   'L'+$80
        .TEXT   "AS"            ;E6
        .BYTE   'C'+$80
        .TEXT   "CHR"           ;E7
        .BYTE   '$'+$80
        .TEXT   "LEFT"          ;E8
        .BYTE   '$'+$80
        .TEXT   "RIGHT"         ;E9
        .BYTE   '$'+$80
        .TEXT   "MID"           ;EA
        .BYTE   '$'+$80
        .BYTE   $00
        .BYTE   '$'+$80
        .TEXT   "LEFT"
        .BYTE   '$'+$80
        .TEXT   "RIGHT"
        .BYTE   '$'+$80
        .TEXT   "MID"
        .BYTE   '$'+$80
        .BYTE   $00
;
;Error messages, bit 7 set in the last character
;
ERRTAB  .TEXT   "NEXT WITHOUT FO";$00 ERRNF
        .BYTE   'R'+$80
        .TEXT   "SYNTA"         ;$10 ERRSN
        .BYTE   'X'+$80
        .TEXT   "ENDPROC WITHOUT EXE";$16 ERRRG
        .BYTE   'C'+$80
        .TEXT   "OUT OF DAT"    ;$2A ERROD
        .BYTE   'A'+$80
        .TEXT   "ILLEGAL QUANTIT";$35 ERRFC
        .BYTE   'Y'+$80
        .TEXT   "OVERFLO"       ;$45 ERROV
        .BYTE   'W'+$80
        .TEXT   "OUT OF MEMOR"  ;$4D ERROM
        .BYTE   'Y'+$80
        .TEXT   "UNDEF'PROCEDUR";$5A ERRUS
        .BYTE   'E'+$80
        .TEXT   "N"             ;$69 UNUSED, END OF "UNDEF'D STATEMENT"
        .BYTE   'T'+$80
        .TEXT   "BAD SUBSCRIP"  ;$6B ERRBS
        .BYTE   'T'+$80
        .TEXT   "REDIM'D ARRA"  ;$78 ERRDD
        .BYTE   'Y'+$80
        .TEXT   "DIVISION BY ZER";$85 ERRDV0
        .BYTE   'O'+$80
        .TEXT   "ILLEGAL DIREC" ;$95 ERRID
        .BYTE   'T'+$80
        .TEXT   "TYPE MISMATC"  ;$A3 ERRTM
        .BYTE   'H'+$80
        .TEXT   "STRING TOO LON";$B0 ERRLS
        .BYTE   'G'+$80
        .TEXT   "BAD FLOW OF CONTRO";$BF ERRST
        .BYTE   'L'+$80
        .TEXT   "CAN'T CONTINU" ;$D2 ERRCN
        .BYTE   'E'+$80
        .TEXT   "UNDEF'D FUNCTIO";$E0 ERRUF
        .BYTE   'N'+$80
ERR     .TEXT   " ERROR"
        .BYTE   $07,$00
INTXT   .TEXT   " IN "
        .BYTE   $00
BRKTXT  .BYTE   $0D
        .TEXT   "BREAK"
        .BYTE   $0D,$00
;
;****************************************************************
;Microsoft BASIC core: stack search, block transfer, errors
;****************************************************************
;
FNDFOR  TSX
        INX
        INX
        INX
        INX
FFLOOP  LDA     STACK+1,X
        CMP     #FORTK          ;IS IT A "FOR" TOKEN?
        BNE     FFRTS           ;NO, NO "FOR" LOOPS WITH THIS PNTR.
        LDA     FORPNT+1        ;GET HIGH.
        BNE     CMPFOR
        LDA     STACK+2,X
        STA     FORPNT
        LDA     STACK+3,X
        STA     FORPNT+1
CMPFOR  CMP     STACK+3,X
        BNE     ADDFRS          ;NOT THIS ONE.
        LDA     FORPNT          ;GET DOWN.
        CMP     STACK+2,X
        BEQ     FFRTS           ;WE GOT IT! WE GOT IT!
ADDFRS  TXA
        CLC                     ;ADD 16 TO X.
        ADC     #$12
        TAX                     ;RESULT BACK INTO X.
        BNE     FFLOOP
FFRTS   RTS                     ;RETURN TO CALLER.
BLTU    JSR     REASON          ;ASCERTAIN THAT STRING SPACE WON'T
        STA     STREND
        STY     STREND+1
BLTUC   SEC                     ;PREPARE TO SUBTRACT.
        LDA     HIGHTR
        SBC     LOWTR           ;COMPUTE NUMBER OF THINGS TO MOVE.
        STA     INDEX           ;SAVE FOR LATER.
        TAY
        LDA     HIGHTR+1
        SBC     LOWTR+1
        TAX                     ;PUT IT IN A COUNTER REGISTER.
        INX                     ;SO THAT COUNTER ALGORITHM WORKS.
        TYA                     ;SEE IF LOW PART OF COUNT IS ZERO.
        BEQ     DECBLT          ;YES, GO START MOVING BLOCKS.
        LDA     HIGHTR          ;NO, MUST MODIFY BASE ADDR.
        SEC
        SBC     INDEX           ;BORROW IS OFF SINCE [HIGHTR].GT.[LOWTR].
        STA     HIGHTR          ;SAVE MODIFIED BASE ADDR.
        BCS     BLT1            ;IF NO BORROW, GO SHOVE IT.
        DEC     HIGHTR+1        ;BORROW IMPLIES SUB 1 FROM HIGH ORDER.
        SEC
BLT1    LDA     HIGHDS          ;MOD BASE OF DEST ADDR.
        SBC     INDEX
        STA     HIGHDS
        BCS     MOREN1          ;NO BORROW.
        DEC     HIGHDS+1        ;DECREMENT HIGH ORDER BYTE.
        BCC     MOREN1          ;ALWAYS SKIP.
BLTLP   LDA     (HIGHTR),Y      ;FETCH BYTE TO MOVE
        STA     (HIGHDS),Y      ;MOVE IT IN, MOVE IT OUT.
MOREN1  DEY
        BNE     BLTLP
        LDA     (HIGHTR),Y      ;MOVE LAST OF THE BLOCK.
        STA     (HIGHDS),Y
DECBLT  DEC     HIGHTR+1
        DEC     HIGHDS+1        ;START ON NEW BLOCKS.
        DEX
        BNE     MOREN1
        RTS                     ;RETURN TO CALLER.
GETSTK  ASL     A               ;MULT [A] BY 2. NB, CLEARS C BIT.
        ADC     #$36            ;MAKE SURE 2*NUMLEV+13 LOCS
        BCS     OMERR           ;WILL REMAIN IN STACK.
        STA     INDEX
        TSX                     ;GET STACKED.
        CPX     INDEX           ;COMPARE.
        BCC     OMERR           ;IF STACK.LE.INDEX1, OM.
        RTS
REASON  CPY     FRETOP+1
        BCC     REARTS
        BNE     TRYMOR          ;GO GARB COLLECT.
        CMP     FRETOP
        BCC     REARTS
TRYMOR  PHA
        LDX     #$09            ;IF TEMPF2 HAS ZERO IN BETWEEN.
        TYA
REASAV  PHA
        LDA     TEMPF1,X
        DEX
        BPL     REASAV          ;PUT 8 OF THEM ON STK.
        JSR     GARBA2          ;GO GARB COLLECT.
        LDX     #$F7
REASTO  PLA
        STA     FACEXP,X
        INX
        BMI     REASTO
        PLA
        TAY
        PLA                     ;RESTORE A AND Y.
        CPY     FRETOP+1        ;COMPARE HIGHS
        BCC     REARTS
        BNE     OMERR           ;HIGHER IS BAD.
        CMP     FRETOP          ;AND THE LOWS.
        BCS     OMERR
REARTS  RTS
OMERR   LDX     #ERROM
;
;Error: X = offset of the message in ERRTAB. The I/O goes
;back to the console; with ONERR active the error goes to the
;ONERR GOTO label instead.
;
ERROR   JSR     ERRHK           ;CONSOLE, ONERR? (*)
        NOP                     ;(FREE) (*)
        NOP
        NOP
        NOP
ERRPRT  JSR     CRDO            ;NEW LINE (*)
        JSR     OUTQST          ;"?" (*)
ERRPRT1 LDA     ERRTAB,X
        PHA
        JSR     OUTDO           ;OUTPUT IT.
        INX
        PLA                     ;LAST CHAR OF MESSAGE?
        BPL     ERRPRT1
TYPERR  JSR     STKINI          ;RESET THE STACK AND FLAGS.
        LDA     #ERR&$FF        ;GET PNTR TO " ERROR".
        LDY     #ERR/256
ERRFIN  JSR     STROUT          ;OUTPUT IT.
ERRFIN1 LDY     CURLIN+1
        INY                     ;WAS NUMBER 64000?
        BEQ     READY           ;YES, DON'T TYPE LINE NUMBER.
        JSR     INPRT
;
;Ready: the COMAL prompt is ")"
;
READY   JSR     CRIF            ;CONSOLE, NEW LINE IF NEEDED (*)
        LDX     #')'            ;PROMPT CHARACTER (*)
        JSR     INLINX          ;READ A LINE INTO BUF (*)
        STX     TXTPTR
        STY     TXTPTR+1
        LSR     ERRFLG          ;ONERR OFF (*)
        JSR     CHRGET
        TAX                     ;SET ZERO FLAG BASED ON [A]
        BEQ     READY           ;IF BLANK LINE, GET ANOTHER.
        LDX     #$FF            ;SET DIRECT LINE NUMBER.
        STX     CURLIN+1
        BCC     READY1          ;IS A LINE NUMBER. NOT DIRECT.
        JSR     CRUNCH          ;COMPACTIFY.
        JMP     GONE            ;EXECUTE IT.
READY1  LDX     PRGEND
        STX     VARTAB
        LDX     PRGEND+1
        STX     VARTAB+1
MAIN1   JSR     LINGET          ;READ LINE NUMBER INTO "LINNUM".
        JSR     CRUNCH
        STY     COUNT           ;RETAIN CHARACTER COUNT.
        JSR     FNDLIN
        BCC     MLOOP1          ;NO MATCH, SO DON'T DELETE.
        LDY     #$01
        LDA     (LOWTR),Y
        STA     INDEX1+1
        LDA     VARTAB
        STA     INDEX1
        LDA     LOWTR+1         ;SET TRANSFER TO.
        STA     INDEX2+1
        LDA     LOWTR
        DEY
        SBC     (LOWTR),Y       ;COMPUTE NEGATIVE LENGTH.
        CLC
        ADC     VARTAB          ;COMPUTE NEW VARTAB.
        STA     VARTAB
        STA     INDEX2          ;SET LOW OF TRANS TO.
        LDA     VARTAB+1
        ADC     #$FF
        STA     VARTAB+1        ;COMPUTE HIGH OF VARTAB.
        SBC     LOWTR+1         ;COMPUTE NUMBER OF BLOCKS TO MOVE.
        TAX
        SEC
        LDA     LOWTR
        SBC     VARTAB          ;COMPUTE OFFSET.
        TAY
        BCS     QDECT1          ;IF VARTAB.LE.LOWTR,
        INX                     ;DECR DUE TO CARRY, AND
        DEC     INDEX2+1        ;DECREMENT STORE SO CARRY WORKS.
QDECT1  CLC
        ADC     INDEX1
        BCC     MLOOP
        DEC     INDEX1+1
        CLC                     ;FOR LATER ADCQ
MLOOP   LDA     (INDEX1),Y
        STA     (INDEX2),Y
        INY
        BNE     MLOOP           ;BLOCK DONE?
        INC     INDEX1+1
        INC     INDEX2+1
        DEX
        BNE     MLOOP           ;DO ANOTHER BLOCK. ALWAYS.
;
;Insert the new line (Microsoft code, COMAL keeps PRGEND)
;
MLOOP1  LDA     BUF             ;ONLY A LINE NUMBER? (*)
        BEQ     NODELC2         ;YES, THE LINE IS DELETED (*)
        LDA     MEMSIZ
        LDY     MEMSIZ+1
        STA     FRETOP
        STY     FRETOP+1
        LDA     VARTAB
        STA     HIGHTR          ;SETUP HIGHTR.
        ADC     COUNT           ;ADD LENGTH OF LINE TO INSERT.
        STA     HIGHDS          ;THIS GIVES DEST ADDR.
        LDY     VARTAB+1
        STY     HIGHTR+1        ;SAME FOR HIGH ORDERS.
        BCC     NODELC
        INY
NODELC  STY     HIGHDS+1
        JSR     BLTU
        LDA     LINNUM          ;POSITION THE BINARY LINE NUMBER
        LDY     LINNUM+1
        STA     BUF-2
        STY     BUF-1
        LDA     STREND
        LDY     STREND+1
        STA     VARTAB
        STY     VARTAB+1
        LDY     COUNT
NODELC1 LDA     BUF-5,Y         ;MOVE THE LINE IN FROM BUF-5 (*)
        DEY
        STA     (LOWTR),Y
        BNE     NODELC1
;
;Relink the program and set PRGEND, then ready
;
NODELC2 JSR     RUNC            ;CLEAR VARIABLES (*)
NODELC3 LDA     TXTTAB
        LDY     TXTTAB+1
        STA     INDEX1
        STY     INDEX1+1
        CLC
NODELC4 LDY     #$01
        LDA     (INDEX1),Y
        BNE     NODELC5         ;NOT THE END (*)
        LDA     VARTAB          ;END OF PROGRAM: VARTAB IS FIRST FREE BYTE (*)
        STA     PRGEND
        LDA     VARTAB+1
        STA     PRGEND+1
        JMP     READY
NODELC5 LDY     #$04
CZLOOP  INY                     ;THERE IS AT LEAST ONE BYTE.
        LDA     (INDEX),Y
        BNE     CZLOOP          ;NO, CONTINUE SEARCHING.
        INY                     ;GO ONE BEYOND.
        TYA
        ADC     INDEX
        TAX
        LDY     #$00
        STA     (INDEX),Y
        LDA     INDEX1+1
        ADC     #$00
        INY
        STA     (INDEX),Y
        STX     INDEX
        STA     INDEX1+1
        BCC     NODELC4         ;ALWAYS BRANCHES.
;
;Read a line into BUF. Entry INLINX with the prompt in X.
;Returns X,Y = BUF-1, A = 0
;
INLIN   LDX     #$00            ;NO PROMPT (PRINTS A NUL) (*)
INLINX  NOP
        NOP
        JSR     AUTOIN          ;READ THE LINE, WITH AUTO LINE NUMBERS (*)
        CPX     #$EF            ;AT MOST 239 CHARACTERS (*)
        BCC     INLINX1
        LDX     #$EF
INLINX1 LDA     #$00            ;TERMINATE THE LINE (*)
        STA     BUF,X
        TXA
        BEQ     INLINX3
INLINX2 JSR     FIXCHR          ;BUF-1 IS THE FIRST CHARACTER, SO MOVE DOWN (*)
        AND     #$7F
        STA     BUF-1,X
        DEX
        BNE     INLINX2
INLINX3 LDA     #$00
        LDX     #$FF
        LDY     #$01
        RTS
;
;Get a character from the console
;
INCHR   JSR     INKEY           ;GET A KEY, ECHO PRINTABLE CHARACTERS (*)
        AND     #$7F
        RTS
;
;CRUNCH: tokenize the line in BUF (Applesoft version)
;
CRUNCH  LDX     TXTPTR
        DEX
        LDY     #$04
        STY     DORES
        BIT     LOCK            ;APPLESOFT LOCK: RUN ON ANY INPUT (NEVER SET) (*)
        BPL     CRUNCH1
        PLA                     ;DROP THE RETURN ADDRESS (*)
        PLA
        JSR     RUNC
        JMP     NOTOL3
CRUNCH1 INX
CRUNCH2 LDA     BUF,X
        BIT     DORES
        BVS     CRUNCH3
        CMP     #BLANK
        BEQ     CRUNCH1
CRUNCH3 STA     ENDCHR
        CMP     #$22
        BEQ     STRNG
        BVS     STUFFH          ;NO CRUNCH, JUST STORE.
        CMP     #'?'            ;A QMARK?
        BNE     KLOOP1
        LDA     #PRINTK         ;YES, STUFF A "PRINT" TOKEN.
        BNE     STUFFH          ;ALWAYS GO TO STUFFH.
KLOOP1  CMP     #'0'            ;SKIP NUMERICS.
        BCC     MUSTCR
        CMP     #$3A            ;":" AND ";" ARE ENTERED STRAIGHTAWAY.
        BCC     STUFFH
MUSTCR  STY     BUFPTR          ;SAVE BUFFER POINTER.
        LDA     #(RESLST-$100)&$FF;FBUFPT = RESLST-$100 (Y STARTS AT $FF+1) (*)
        STA     FACEXP
        LDA     #(RESLST-$100)/256
        STA     FACHO
        LDY     #$00
        STY     COUNT
        DEY
        STX     TXTPTR
        DEX
MUSTCR1 INY
        BNE     MUSTCR2
        INC     FACHO
MUSTCR2 INX
MUSTCR3 LDA     BUF,X
        JSR     UPCASE          ;TO UPPER CASE? (*)
        NOP
        SEC
        SBC     (FACEXP),Y
        BEQ     MUSTCR1
        CMP     #$80
        BNE     NTHIS
        ORA     COUNT
        CMP     #ATTK           ;"AT" (EMPTY SLOT IN COMAL) (*)
        BNE     GETBPT
        LDA     BUF+1,X
        CMP     #'N'            ;"ATN"? (*)
        BEQ     NTHIS
        CMP     #'O'            ;"A TO"? (*)
        BEQ     NTHIS
        LDA     #ATTK
GETBPT  LDY     BUFPTR          ;GET BUFFER PNTR.
STUFFH  INX
        INY
        STA     BUF-5,Y
        LDA     BUF-5,Y
        BEQ     CRDONE          ;NULL IMPLIES END OF LINE.
        SEC                     ;PREPARE TO SUBSTARCT.
        SBC     #':'            ;IS IT A ":"?
        BEQ     COLIS           ;YES, ALLOW CRUNCHING AGAIN.
        CMP     #$49            ;IS IT A DATATK?
        BNE     NODATT          ;NO, SEE IF IT IS REM TOKEN.
COLIS   STA     DORES           ;SETUP FLAG.
NODATT  SEC                     ;PREP TO SBCQ
        SBC     #$78            ;REM ONLY STOPS ON NULL.
        BNE     CRUNCH2         ;NO, CONTINUE CRUNCHING.
        STA     ENDCHR          ;REM STOPS ONLY ON NULL, NOT : OR ".
STR1    LDA     BUF,X
        BEQ     STUFFH          ;YES, END OF LINE, SO DONE.
        CMP     ENDCHR          ;END OF GOBBLE?
        BEQ     STUFFH          ;YES, DONE WITH STRING.
STRNG   INY                     ;INCREMENT BUFFER POINTER.
        STA     BUF-5,Y
        INX
        BNE     STR1            ;PROCESS NEXT CHARACTER.
NTHIS   LDX     TXTPTR          ;RESTORE TEXT POINTER.
        INC     COUNT           ;INCREMENT RES WORD COUNT.
NTHIS1  LDA     (FACEXP),Y
        INY
        BNE     NTHIS2
        INC     FACHO
NTHIS2  ASL     A
        BCC     NTHIS1
        LDA     (FACEXP),Y
        BNE     MUSTCR3         ;NO, TRY THE NEXT WORD.
        LDA     BUF,X
        BPL     GETBPT          ;STORE IT AWAY (ALWAYS BRANCHES).
CRDONE  STA     BUF-3,Y         ;SO THAT IF THIS IS A DIR STATEMENT
        DEC     TXTPTR+1
        LDA     #$FF            ;MAKE TXTPTR POINT TO
        STA     TXTPTR          ;CRUNCHED LINE.
LISTRT  RTS                     ;RETURN TO CALLER.
FNDLIN  LDA     TXTTAB          ;LOAD [X,A] WITH [TXTTAB]
        LDX     TXTTAB+1
FNDLNC  LDY     #$01
        STA     LOWTR           ;STORE [X,A] INTO LOWTR
        STX     LOWTR+1
        LDA     (LOWTR),Y       ;SEE IF LINK IS 0
        BEQ     FLINRT
        INY
        INY
        LDA     LINNUM+1        ;COMP HIGH ORDERS OF LINE NUMBERS.
        CMP     (LOWTR),Y
        BCC     FLNRTS          ;NO SUCH LINE NUMBER.
        BEQ     FNDLO1
        DEY
        BNE     AFFRTS          ;ALWAYS BRANCH.
FNDLO1  LDA     LINNUM
        DEY
        CMP     (LOWTR),Y       ;COMPARE LOW ORDERS.
        BCC     FLNRTS          ;NO SUCH NUMBER.
        BEQ     FLNRTS          ;GO TIT.
AFFRTS  DEY
        LDA     (LOWTR),Y       ;FETCH LINK.
        TAX
        DEY
        LDA     (LOWTR),Y
        BCS     FNDLNC          ;ALWAYS BRANCHES.
FLINRT  CLC                     ;C MAY BE HIGH.
FLNRTS  RTS                     ;RETURN TO CALLER.
;
;NEW
;
SCRATH  BNE     FLNRTS          ;MAKE SURE THERE IS A TERMINATOR.
SCRTCH  LDA     #$00            ;GET A CLEARER.
        STA     LOCK            ;LOCK OFF (*)
        TAY
        STA     (TXTTAB),Y
        INY
        STA     (TXTTAB),Y
        LDA     TXTTAB
        ADC     #$02
        STA     VARTAB
        STA     PRGEND          ;PROGRAM IS EMPTY (*)
        LDA     TXTTAB+1
        ADC     #$00
SCRTC1  STA     VARTAB+1
        STA     PRGEND+1
RUNC    JSR     STXTPT
        LDA     #$00            ;SET ZERO FLAG
CLEAR   BNE     STKRTS          ;SYNTAX ERROR IF NO TERMINATOR.
CLEARC  LDA     MEMSIZ          ;FREE UP STRING SPACE.
        LDY     MEMSIZ+1
        STA     FRETOP
        STY     FRETOP+1
        LDA     VARTAB          ;LIBERATE THE
        LDY     VARTAB+1
        STA     ARYTAB          ;VARIABLES AND
        STY     ARYTAB+1
        STA     STREND          ;ARRAYS.
        STY     STREND+1
FLOAD   JSR     RESTOR          ;RESTORE DATA.
STKINI  LDX     #TEMPST         ;INITIALIZE STRING TEMPORARIES.
        STX     TEMPPT
        PLA                     ;SETUP RETURN ADDRESS.
        TAY
        PLA
        LDX     #$F8
        TXS
        PHA
        TYA
        PHA
        LDA     #$00
        STA     OLDTXT+1        ;DISALLOWING CONTINUING
        STA     SUBFLG          ;ALLOW SUBSCRIPTS.
STKRTS  RTS
STXTPT  CLC
        LDA     TXTTAB
        ADC     #$FF
        STA     TXTPTR
        LDA     TXTTAB+1
        ADC     #$FF
        STA     TXTPTR+1        ;SETUP TEXT POINTER.
        RTS
;
;LIST [n][-m]   ("," may be used for "-")
;
LIST    BCC     GOLST           ;IT IS A DIGIT.
        BEQ     GOLST           ;IT IS A TERMINATOR.
        CMP     #MINUTK         ;DASH PRECEDING?
        BEQ     GOLST           ;IT IS A TERMINATOR.
        CMP     #$2C            ;OR A COMMA? (*)
        BNE     STKRTS          ;NO, SO SYNTAX ERROR.
GOLST   JSR     LINGET          ;GET LINE NUMBER INTO NUMLIN.
        JSR     FNDLIN          ;FIND LINE .GE. [NUMLIN].
        JSR     LSTINI          ;INDENT := 0, GET CHARACTER (*)
        BEQ     GOLST2          ;IF END OF LINE, # IS THE END.
        CMP     #MINUTK         ;DASH?
        BEQ     GOLST1          ;IF END OF LINE, # IS THE END.
        CMP     #$2C            ;OR A COMMA? (*)
        BNE     FLNRTS          ;IF NOT, SYNTAX ERROR.
GOLST1  JSR     CHRGET          ;GET NEXT CHAR.
        JSR     LINGET          ;GET END #.
        BNE     STKRTS          ;IF NOT TERMINATOR, ERROR.
GOLST2  PLA
        PLA                     ;GET RID OF "NEWSTT" RTS ADDR.
        LDA     LINNUM          ;SEE IF IT WAS EXISTENT.
        ORA     LINNUM+1
        BNE     LIST4           ;IT WAS TYPED.
        LDA     #$FF
        STA     LINNUM
        STA     LINNUM+1        ;MAKE IT HUGE.
LIST4   LDY     #$01
        LDA     (LOWTR),Y       ;IS LINK ZERO?
        BEQ     LSTEND          ;YES, GO TO READY.
        JSR     ISCNTC          ;BREAK TEST (*)
        JSR     LSTNL           ;NEW LINE AND A SPACE (*)
        INY
        LDA     (LOWTR),Y
        TAX
        INY
        LDA     (LOWTR),Y       ;GET LINE NUMBER.
        CMP     LINNUM+1        ;SEE IF BEYOND LAST.
        BNE     TSTDUN          ;GO DETERMINE RELATION.
        CPX     LINNUM          ;WAS EQUAL SO TEST LOW ORDER.
        BEQ     TYPLIN          ;EQUAL, SO LIST IT.
TSTDUN  BCS     LSTEND          ;IF LINE IS GR THAN LAST, THEN DUNE.
TYPLIN  STY     LSTPNT
        JSR     LSTLIN          ;PRINT AS INT WITHOUT LEADING SPACE.
        LDA     #$80            ;$80 AND $7F = NUL: LASTCH := 0 (*)
PRIT4   LDY     LSTPNT          ;GET POINTER TO LINE BACK.
        AND     #$7F
PLOOP   JSR     OUTDO           ;PRINT CHAR.
        NOP                     ;(REMOVED CODE) (*)
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        INY
        LDA     (LOWTR),Y       ;GET NEXT CHAR. IS IT ZERO?
        BNE     NXTKCH2         ;NOT ZERO: CHARACTER OR TOKEN (*)
        TAY
        LDA     (LOWTR),Y
        TAX
        INY
        LDA     (LOWTR),Y
        STX     LOWTR
        STA     LOWTR+1
        BNE     LIST4           ;BRANCH IF SOMETHING TO LIST.
LSTEND  LDA     #CR             ;END OF THE LIST (*)
        JSR     OUTDO
        JMP     NOTOL3
;
;Next character of the keyword table
;
NXTKCH  INY
        BNE     NXTKCH1
        INC     FACHO
NXTKCH1 LDA     (FACEXP),Y
        RTS
NXTKCH2 BPL     PLOOP
        JMP     LSTTOK
;
;List keyword X (token-$7F)
;
LSTKW   TAX
        STY     FORPNT
        LDY     #(RESLST-$100)&$FF;FACEXP,FACHO = RESLST-$100 (*)
        STY     FACEXP
        LDY     #(RESLST-$100)/256
        STY     FACHO
        LDY     #$FF
LSTKW1  DEX                     ;SKIP X-1 KEYWORDS (*)
        BEQ     LSTKW3
LSTKW2  JSR     NXTKCH
        BPL     LSTKW2
        BMI     LSTKW1
LSTKW3  LDA     #$80            ;PRINT A NUL ($80 AND $7F) (*)
        JSR     OUTDO
LSTKW4  JSR     NXTKCH          ;PRINT THE KEYWORD (*)
        BMI     LSTKW5
        JSR     OUTDO
        BNE     LSTKW4
LSTKW5  JSR     OUTDO           ;LAST CHARACTER (*)
        RTS
        .BYTE   $20,$D0,$98     ;JSR $98D0  UNUSED
;
;FOR var := start TO end [STEP step]
;
FOR     LDA     #$80
        STA     SUBFLG
        JSR     LET
        JSR     FNDFOR
        BNE     NOTOL
        JMP     SYNCHR
        .BYTE   $AA             ;TAX  UNUSED (THE TAX / TXS OF MICROSOFT'S FOR)
        .BYTE   $9A             ;TXS
NOTOL   PLA                     ;GET RID OF NEWSTT RETURN ADDRESS
        PLA                     ;IN CASE THIS IS A TOTALLY NEW ENTRY.
        LDA     #$09
        JSR     GETSTK          ;MAKE SURE 16 BYTES ARE AVAILABLE.
        JSR     DATAN           ;GET A COUNT IN [Y] OF THE NUMBER OF
        CLC                     ;PREP TO ADD.
        TYA                     ;SAVE IT FOR PUSHING.
        ADC     TXTPTR
        PHA
        LDA     TXTPTR+1
        ADC     #$00
        PHA
        LDA     CURLIN+1        ;PUT LINE NUMBER ON STACK.
        PHA
        LDA     CURLIN
        PHA
        LDA     #TOTK           ;"TO" IS NECESSARY.
        JSR     SYNCHR
        JSR     CHKNUM          ;VALUE MUST BE A NUMBER.
        JSR     FRMNUM          ;GET UPPER VALUE INTO FAC.
        LDA     FACSGN          ;PACK FAC.
        ORA     #$7F
        AND     FACHO
        STA     FACHO           ;SET PACKED SIGN BIT.
        LDA     #NOTOL1&$FF
        LDY     #NOTOL1/256
        STA     INDEX1
        STY     INDEX1+1
        JMP     FORPSH          ;PUT FAC ONTO STACK, PACKED.
NOTOL1  LDA     #$13
        LDY     #$39
        JSR     MOVFM
        JSR     CHRGOT
        CMP     #$C7
        BNE     NOTOL2
        JSR     CHRGET
        JSR     FRMNUM
NOTOL2  JSR     SIGN
        JSR     PUSHF
        LDA     FORPNT+1
        PHA
        LDA     FORPNT
        PHA
        LDA     #$81
        PHA
;
;New statement. COMAL has one statement per line: no ":".
;
NOTOL3  TSX                     ;KEEP THE STACK POINTER FOR ONERR/RESUME (*)
        STX     STKSAV
        JSR     ISCNTC
        LDA     TXTPTR
        LDY     TXTPTR+1
        LDX     CURLIN+1
        INX
        BEQ     NOTOL4
        STA     OLDTXT          ;SAVE IN CASE OF RESTART BY INPUT.
        STY     OLDTXT+1
NOTOL4  LDY     #$00
        LDA     (TXTPTR),Y
        BNE     GLET1           ;NOT THE END OF THE LINE: SYNTAX ERROR (*)
        LDY     #$02            ;LOOK AT LINK.
        LDA     (TXTPTR),Y      ;IS LINK 0?
        CLC                     ;CLEAR CARRY FOR ENDCON AND MATH THAT FOLLOWS
        BEQ     GONE1
        INY                     ;PUT LINE NUMBER IN CURLIN.
        LDA     (TXTPTR),Y
        STA     CURLIN
        INY
        LDA     (TXTPTR),Y
        STA     CURLIN+1
        TYA
        ADC     TXTPTR
        STA     TXTPTR
        BCC     GONE
        INC     TXTPTR+1
GONE    NOP                     ;(REMOVED: APPLESOFT TRACE) (*)
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
GONE4   JSR     CHRGET
EXCSTM  JSR     GONE3           ;EXECUTE THE STATEMENT (*)
        JMP     NOTOL3          ;AND THE NEXT ONE (*)
GONE1   BEQ     ENDCON
GONE3   BEQ     ISCRTS          ;IF TERMINATOR, TRY AGAIN.
GONE2   SBC     #ENDTK          ;" ON ... GOTO AND GOSUB" COME HERE.
        BCC     GLET
        CMP     #$40
        BCS     GLET1           ;SOME RES'D WORD BUT NOT
        ASL     A               ;MULTIPLY BY TWO.
        TAY                     ;MAKE AN INDEX.
        LDA     STMDSP+1,Y
        PHA
        LDA     STMDSP,Y
        PHA                     ;PUT DISP ADDR ONTO STACK.
        JMP     CHRGET
GLET    JMP     LETLST          ;NO TOKEN: ASSIGNMENT (*)
GLET1   CMP     #':'            ;":" SEPARATES STATEMENTS (*)
        BEQ     GONE4           ;YES, NEXT STATEMENT (*)
        JMP     SNERR
RESTOR  SEC
        LDA     TXTTAB
        SBC     #$01
        LDY     TXTTAB+1
        BCS     RESFIN
        DEY
RESFIN  STA     DATPTR          ;READ FINISHES COME TO "RESFIN".
        STY     DATPTR+1
ISCRTS  RTS
;
;Break test, called by NEWSTT: DOS65 checks the break key and
;jumps to STOPBK (set by INIT)
;
ISCNTC  JMP     ISBRK
;
;STOP and break: AUTO off, I/O to the console. With ONERR
;active the error number is 3.
;
STOPBK  LDY     #$00            ;AUTO OFF (*)
        STY     AUTFL
        JSR     IORST           ;CONSOLE (*)
        JSR     BRKNUM          ;X := 3 (*)
STOPB1  BIT     ERRFLG          ;ONERR ACTIVE? (*)
        BPL     STOP
        JMP     ONERRX          ;YES (*)
STOP    SEC
        JMP     END1            ;TO STOP/END (*)
END     CLC
END1    BNE     CONTRT
        LDA     TXTPTR
        LDY     TXTPTR+1
        LDX     CURLIN+1
        INX
        BEQ     DIRIS
        STA     OLDTXT
        STY     OLDTXT+1
STPEND  LDA     CURLIN
        LDY     CURLIN+1
        STA     OLDLIN
        STY     OLDLIN+1
DIRIS   PLA                     ;POP OFF NEWSTT ADDR.
        PLA
ENDCON  LDA     #BRKTXT&$FF
        LDY     #BRKTXT/256
        BCC     ENDCON1
        JMP     ERRFIN
ENDCON1 JMP     NODELC3
CONT    BNE     CONTRT          ;MAKE SURE THERE IS A TERMINATOR.
        LDX     #ERRCN          ;CONTINUE ERROR.
        LDY     OLDTXT+1        ;A STORED TXTPTR OF ZERO IS SETUP
        BNE     CONT1           ;"STOP", "END", TYPING CRLF TO
        JMP     ERROR
CONT1   LDA     OLDTXT
        STA     TXTPTR
        STY     TXTPTR+1
        LDA     OLDLIN
        LDY     OLDLIN+1
        STA     CURLIN
        STY     CURLIN+1
CONTRT  RTS                     ;RETURN TO CALLER.
;
;Get a key: printable characters are echoed (with backspace),
;^A ^C CR ESC LF VT are returned, CR gives a new line, other
;control keys give a bell and are ignored
;
GETKEY  JSR     KEYIN
        PHA
        CMP     #BLANK          ;PRINTABLE? (*)
        BPL     GETKY2
        LDY     #$0F            ;ALLOWED CONTROL KEY? (*)
GETKEY1 CMP     GETKY4,Y
        BEQ     GETKY1
        DEY
        BNE     GETKEY1
        LDA     #$07            ;NO: BELL (*)
        JSR     CONOUT
        PLA
        BNE     GETKEY          ;AND AGAIN (*)
GETKY1  CMP     #CR             ;CR? (*)
        BNE     GETKY3
        JSR     PUTCR           ;NEW LINE (*)
GETKY2  PLA
        JMP     ECHO            ;ECHO (*)
GETKY3  LDA     #'.'            ;OTHER CONTROL KEYS ECHO AS "." (*)
        JSR     CONOUT
        PLA
GETKY4  RTS
        .BYTE   $01,$03,$0D,$1B,$0A,$0B,$00,$00;CONTROL KEYS ACCEPTED BY GETKEY: ^A ^C CR ESC LF VT
        .BYTE   $00,$00,$00,$00,$00,$00,$00
ISBRK   JSR     BRKTST          ;DOS65 BREAK TEST (*)
        BCC     ISBRK1          ;(BRANCH TO THE NEXT INSTRUCTION) (*)
ISBRK1  RTS
BRKNUM  LDX     #$03
        RTS
        .FILL   30,$00          ;UNUSED
;
;Microsoft RUN, entered from CRUN
;
RUN     PHP
        DEC     CURLIN+1
        PLP
        BNE     RUN2
        JMP     RUNC
RUN2    JSR     CLEARC
        JMP     RUN1
;
;unused: Microsoft GOSUB
;
        LDA     #$03
        JSR     GETSTK
        LDA     TXTPTR+1
        PHA
        LDA     TXTPTR
        PHA
        LDA     CURLIN+1
        PHA
        LDA     CURLIN
        PHA
        LDA     #$B0
        PHA
;
;Continue at a label (ONERR)
;
RUN1    JSR     CHRGOT
        JSR     GOTO
        JMP     NOTOL3
;
;GOTO "name": find the line LABEL: "name"
;
GOTO    JSR     FRMEVL
        JSR     GETNAM
        LDA     #LABLTK         ;SEARCH FOR LABEL: (*)
        STA     INDENT
        JSR     FINDPR
        RTS
;
;unused: Microsoft GOTO, RETURN
;
        ADC     TXTPTR
        LDX     TXTPTR+1
        BCC     GOTO1
        INX
        BCS     GOTO1
        LDA     TXTTAB
        LDX     TXTTAB+1
GOTO1   JSR     FNDLNC
        BCC     $297C
        LDA     LOWTR
        SBC     #$01
        STA     TXTPTR
        LDA     LOWTR+1
        SBC     #$00
        STA     TXTPTR+1
GOTO2   RTS
        BNE     GOTO2
        LDA     #$FF
        STA     FORPNT
        JSR     FNDFOR
        TXS
        CMP     #$B0
        BEQ     GOTO4
        LDX     #$16
        BIT     $5AA2
        JMP     ERROR
GOTO3   JMP     SNERR
GOTO4   PLA
        PLA
        CPY     #$42
        BEQ     REMER1
        STA     CURLIN
        PLA
        STA     CURLIN+1
        PLA
        STA     TXTPTR
        PLA
        STA     TXTPTR+1
DATA    JSR     DATAN           ;SKIP TO END OF STATEMENT,
ADDON   TYA
        CLC
        ADC     TXTPTR
        STA     TXTPTR
        BCC     REMRTS
        INC     TXTPTR+1
REMRTS  RTS                     ;"NEWSTT" RTS ADDR IS STILL THERE.
DATAN   LDX     #':'            ;"DATA" TERMINATES ON ":" AND NULL.
        .BYTE   $2C             ;BIT $00A2: SKIP THE NEXT 2 BYTES (*)
REMN    LDX     #$00            ;THE ONLY TERMINATOR IS NULL.
        STX     CHARAC          ;PRESERVE IT.
        LDY     #$00            ;THIS MAKES CHARAC=0 AFTER SWAP.
        STY     ENDCHR
EXCHQT  LDA     ENDCHR
        LDX     CHARAC
        STA     CHARAC
        STX     ENDCHR
REMER   LDA     (TXTPTR),Y
        BEQ     REMRTS          ;NULL ALWAYS TERMINATES.
        CMP     ENDCHR          ;IS IT THE OTHER TERMINATOR?
        BEQ     REMRTS          ;YES, IT'S FINISHED.
        INY                     ;PROGRESS TO NEXT CHARACTER.
        CMP     #$22            ;IS IT A QUOTE?
        BNE     REMER           ;NO, JUST CONTINUE.
        BEQ     EXCHQT          ;YES, TIME TO TRADE.
;
;unused
;
REMER1  PLA
        PLA
        PLA
        RTS
;
;IF condition THEN
;
IF      JSR     STKEVL          ;ROOM ON THE STACK, EVALUATE (*)
        JSR     CHRGOT
        PHA                     ;THE THEN TOKEN IS THE IF MARKER ON THE STACK (*)
        LDA     #THENTK
        JSR     SYNCHR
        LDA     FACEXP          ;TRUE? (*)
        BNE     DOSTMT
        JMP     IFFALS          ;NO: TO ELSE OR ENDIF (*)
;
;LABEL: and // : skip the rest of the line
;
REM     JSR     REMN
        BEQ     ADDON           ;ALWAYS (*)
DOSTMT  JSR     CHRGOT          ;EXECUTE WHAT FOLLOWS (*)
        JMP     EXCSTM
        .BYTE   $3E,$D9,$4C     ;ROL $4CD9,X  UNUSED
        .BYTE   $28             ;PLP
        .BYTE   $D8             ;CLD
;
;ON: n GOTO ...
;
;
;(Microsoft ON ... GOTO with line numbers; COMAL's GOTO wants a
;label, so this does not work as such)
;
ON      JSR     GETBYT
        PHA                     ;THE NUMBER (*)
        CMP     #CASETK         ;GOSUB IN MICROSOFT BASIC, HERE THE CASE TOKEN (*)
        BEQ     ONGLOP
SNERR3  CMP     #GOTOTK         ;MUST BE "GOTOTK". (*)
        BNE     GOTO3
ONGLOP  DEC     FACLO           ;COUNT DOWN (*)
        BNE     ONGLP1          ;SKIP ANOTHER LINE NUMBER.
        PLA                     ;GET DISPATCH CHARACTER.
        JMP     GONE2           ;EXECUTE GOTO (*)
ONGLP1  JSR     CHRGET          ;ADVANCE AND SET CODES.
        JSR     LINGET
        CMP     #','            ;IS IT A COMMA?
        BEQ     ONGLOP
        PLA                     ;REMOVE STACK ENTRY (TOKEN).
ONGRTS  RTS                     ;EITHER END-OF-LINE OR SYNTAX ERROR.
LINGET  LDX     #$00
        STX     LINNUM          ;INITIALIZE LINE NUMBER TO ZERO.
        STX     LINNUM+1
MORLIN  BCS     ONGRTS          ;IT IS NOT A DIGIT.
        SBC     #$2F            ;-1 SINCE C=0.
        STA     CHARAC          ;SAVE CHARACTER.
        LDA     LINNUM+1
        STA     INDEX
        CMP     #$19            ;LINE NUMBER WILL BE .LT. 64000?
        BCS     SNERR3
        LDA     LINNUM
        ASL     A               ;MULTIPLY BY 10.
        ROL     INDEX
        ASL     A
        ROL     INDEX
        ADC     LINNUM
        STA     LINNUM
        LDA     INDEX
        ADC     LINNUM+1
        STA     LINNUM+1
        ASL     LINNUM
        ROL     LINNUM+1
        LDA     LINNUM
        ADC     CHARAC          ;ADD IN DIGIT.
        STA     LINNUM
        BCC     NXTLGC
        INC     LINNUM+1
NXTLGC  JSR     CHRGET
        JMP     MORLIN
LET     JSR     PTRGET          ;GET PNTR TO VARIABLE INTO "VARPNT".
        STA     FORPNT          ;PRESERVE POINTER.
        STY     FORPNT+1
        LDA     #$A1            ;"=" IS NECESSARY.
        JSR     SYNCHR
        LDA     INTFLG          ;SAVE FOR LATER.
        PHA
        LDA     VALTYP          ;RETAIN THE VARIABLE'S VALUE TYPE.
        PHA
        JSR     FRMEVL          ;GET VALUE OF FORMULA INTO "FAC".
LET1    PLA
        ROL     A               ;CARRY SET FOR STRING, OFF FOR
        JSR     CHKVAL          ;MAKE SURE "VALTYP" MATCHES CARRY.
        BNE     QINTGR2         ;IF NUMERIC, COPY IT.
        PLA                     ;GET NUMBER TYPE.
QINTGR  BPL     QINTGR1         ;STORE A FLTING NUMBER.
        JSR     ROUND           ;ROUND INTEGER.
        JSR     AYINT           ;MAKE 2-BYTE NUMBER.
        LDY     #$00
        LDA     FACMO           ;GET HIGH.
        STA     (FORPNT),Y      ;STORE IT.
        INY
        LDA     FACLO           ;GET LOW.
        STA     (FORPNT),Y
        RTS
QINTGR1 JMP     MOVVF
QINTGR2 PLA
GETSPT  LDY     #$02            ;GET PNTR TO DESCRIPTOR.
        LDA     (FACMO),Y
        CMP     FRETOP+1        ;SEE IF IT POINTS INTO STRING SPACE.
        BCC     DNTCPY          ;IF [FRETOP],GT.[2&3,FACMO], DON'T COPY.
        BNE     QVARIA          ;IT IS LESS.
        DEY
        LDA     (FACMO),Y
        CMP     FRETOP          ;COMPARE LOW ORDERS.
        BCC     DNTCPY
QVARIA  LDY     FACLO
        CPY     VARTAB+1        ;IF [VARTAB].GT.[FACMO], DON'T COPY.
        BCC     DNTCPY
        BNE     COPY            ;IT IS LESS.
        LDA     FACMO
        CMP     VARTAB          ;COMPARE LOW ORDERS.
        BCS     COPY
DNTCPY  LDA     FACMO
        LDY     FACLO
        JMP     COPYZC
COPY    LDY     #$00
        LDA     (FACMO),Y
        JSR     STRINI          ;GET ROOM TO COPY STRING INTO.
        LDA     DSCPNT          ;GET POINTER TO OLD DESCRIPTOR, SO
        LDY     DSCPNT+1
        STA     STRNG1          ;MOVINS CAN FIND STRING.
        STY     FACOV
        JSR     MOVINS          ;COPY IT.
        LDA     #DSCTMP&$FF     ;GET POINTER TO OLD DESCRIPTOR.
        LDY     #DSCTMP/256
COPYZC  STA     DSCPNT          ;REMEMBER POINTER TO DESCRIPTOR.
        STY     DSCPNT+1
        JSR     FRETMS          ;FREE UP THE TEMPORARY WITHOUT
        LDY     #$00
        LDA     (DSCPNT),Y
        STA     (FORPNT),Y
        INY                     ;POINT TO STRING PNTR.
        LDA     (DSCPNT),Y
        STA     (FORPNT),Y
        INY
        LDA     (DSCPNT),Y
        STA     (FORPNT),Y
        RTS
PRINTN  JSR     STRPRT          ;DOCMD
NEWCHR  JSR     CHRGOT          ;REGET LAST CHARACTER.
PRINT   BEQ     CRDO            ;TERMINATOR SO TYPE CRLF.
PRINTC  BEQ     CRFIN1          ;HERE AFTER SEEING TAB(X) OR , OR ;
        CMP     #TABTK          ;TAB FUNCTION?
        BEQ     TABSPC          ;YES.
        CMP     #SPCTK          ;SPACE FUNCTION?
        CLC
        BEQ     TABSPC
        CMP     #$2C            ;A COMMA? (*)
        CLC
        BEQ     CRFIN2          ;YES.
        CMP     #$3B            ;A SEMICOLON? (*)
        BEQ     NOTABR          ;YES (*)
        JSR     FRMEVL          ;EVALUATE THE FORMULA.
        BIT     VALTYP          ;A STRING?
        BMI     PRINTN          ;YES.
        JSR     FOUT
        JSR     STRLIT          ;BUILD DESCRIPTOR.
        JMP     PRINTN
;
;Print CR
;
CRDO    LDA     #CR
        JSR     OUTDO
CRFIN   EOR     #$FF
CRFIN1  RTS
;
;Comma: to a file a CR, else spaces to the next multiple of 16
;
CRFIN2  JSR     FILCOM          ;FILE: WRITE CR, A = 0 (*)
        BCS     ASPAC
        LDA     TRMPOS          ;16 - (TRMPOS MOD 16) SPACES (*)
        SEC
CRFIN3  SBC     #$10
        BCS     CRFIN3
        EOR     #$FF
        ADC     #$01
        BNE     ASPAC
        .BYTE   $19             ;UNUSED
;
;TAB( and SPC(
;
TABSPC  PHP
        JSR     GTBYTC          ;GET THE ARGUMENT (*)
        CMP     #')'
        BEQ     TABSPC1
        JMP     SNERR
TABSPC1 PLP
        BCC     XSPAC           ;SPC (*)
        NOP                     ;TAB (*)
        TXA
        SBC     TRMPOS
        BCC     NOTABR          ;NEGATIVE, DON'T PRINT ANY.
ASPAC   TAX
XSPAC   INX
XSPAC2  DEX                     ;DECREMENT THE COUNT.
        BNE     XSPAC1
NOTABR  JSR     CHRGET          ;REGET LAST CHARACTER.
        JMP     PRINTC          ;DON'T CALL CRDO.
XSPAC1  JSR     OUTSPC
        BNE     XSPAC2
STROUT  JSR     STRLIT          ;GET A STRING LITERAL.
STRPRT  JSR     FREFAC          ;RETURN TEMP POINTER.
        TAX                     ;PUT COUNT INTO COUNTER.
        LDY     #$00
        INX                     ;MOVE ONE AHEAD.
STRPR2  DEX
        BEQ     CRFIN1          ;ALL DONE.
        LDA     (INDEX),Y       ;PNTR TO ACT STRNG SET BY FREFAC.
        JSR     OUTDO
        INY
        CMP     #$0D
        BNE     STRPR2
        JSR     CRFIN           ;TYPE REST OF CARRIAGE RETURN.
        JMP     STRPR2          ;AND ON AND ON.
OUTSPC  LDA     #$20
        .BYTE   $2C             ;BIT $3FA9: SKIP THE NEXT 2 BYTES (*)
OUTQST  LDA     #$3F
;
;Print a character on the current channel
;
OUTDO   JSR     TRMUPD          ;UPDATE TRMPOS AND LASTCH (*)
        AND     #$7F
        JMP     OUTCHR          ;TO THE CHANNEL (*)
        .BYTE   $EA,$EA,$EA,$EA,$EA,$EA,$EA,$EA;UNUSED (NOP)
        .BYTE   $EA,$EA,$EA,$EA,$EA
TRMNOK  LDA     INPFLG
        BEQ     SNERR2          ;IF INPUT TRY AGAIN.
        BMI     TRMNOK1
        LDY     #$FF            ;MAKE IT LOOK DIRECT.
        BNE     STCURL          ;ALWAYS GOES.
TRMNOK1 LDA     DATLIN          ;GET DATA LINE NUMBER.
        LDY     DATLIN+1
STCURL  STA     CURLIN          ;MAKE IT CURRENT LINE.
        STY     CURLIN+1
SNERR4  JMP     SNERR
SNERR1  PLA
SNERR2  BIT     ERRFLG          ;INPUT ERROR WITH ONERR ACTIVE? (*)
        BPL     DOAGIN
        LDX     #$FE            ;YES: ERROR $FE (*)
        JMP     ONERRX
DOAGIN  LDA     #TRYAGN&$FF
        LDY     #TRYAGN/256
        JSR     STROUT          ;PRINT "?REDO FROM START".
        LDA     OLDTXT          ;POINT AT START
        LDY     OLDTXT+1
        STA     TXTPTR          ;OF THIS CURRENT LINE.
        STY     TXTPTR+1
        RTS                     ;GO TO "NEWSTT".
;
;GET var$ (one character) and INPUT var$ (a line)
;
GET     LDA     #$80            ;GET (*)
        BNE     INPUT1
INPUT   LDA     #$00            ;INPUT (*)
INPUT1  PHA
        JSR     PTRGET          ;GET THE VARIABLE (*)
        STA     FORPNT
        STY     FORPNT+1
        JSR     ERRDIR
        LDA     VALTYP
        BMI     INPUT2          ;STRING VARIABLE ONLY (*)
        JMP     CHKERR
INPUT2  PLA
        BPL     INPUT3
        JSR     INCHR           ;GET A CHARACTER (*)
        STA     BUF
        LDA     #$00
        STA     BUF+1
        BEQ     INPUT4
INPUT3  JSR     INLIN           ;READ A LINE (*)
        LDA     BUF
        CMP     #$03            ;CTRL-C? (*)
        BNE     INPUT4
        JMP     STOPBK
INPUT4  LDY     #$02            ;STRING AT BUF, ENDS WITH $00 (*)
        LDA     #$00
        TAX
        JSR     STRLIT1
        JMP     GETSPT          ;ASSIGN IT (*)
        .BYTE   $2C             ;$2C  UNUSED
        .BYTE   $D5             ;$D5
READ    LDX     DATPTR
        LDY     DATPTR+1
        LDA     #$98
        .BYTE   $2C,$A9,$00     ;BIT $00A9: SKIP THE NEXT 2 BYTES (*)
INPCO1  STA     INPFLG          ;STORE THE FLAG.
        STX     INPPTR
        STY     INPPTR+1
INLOOP  JSR     PTRGET          ;READ VARIABLE LIST.
        STA     FORPNT          ;SAVE POINTER FOR "LET" STRING STUFFING.
        STY     FORPNT+1
        LDA     TXTPTR          ;SAVE TEXT PNTR.
        LDY     TXTPTR+1
        STA     VARTXT
        STY     OPPTR+1
        LDX     INPPTR
        LDY     INPPTR+1
        STX     TXTPTR
        STY     TXTPTR+1
        JSR     CHRGOT          ;GET IT AND SET Z IF TERM.
        BNE     DATBK1
        BIT     INPFLG
        BVC     INLOOP1
        JSR     GETKEY          ;GET A KEY (*)
        AND     #$7F
        STA     BUF             ;MAKE IT FIRST CHARACTER.
        LDX     #$FF            ;POINT JUST BEFORE IT.
        LDY     #$01
        BNE     DATBK
INLOOP1 BMI     DATLOP
        JSR     OUTQST
GETNTH  JSR     $2BDC           ;GET ANOTHER LINE.
DATBK   STX     TXTPTR          ;SET FOR "CHRGET".
        STY     TXTPTR+1
DATBK1  JSR     CHRGET
        BIT     VALTYP          ;GET VALUE TYPE.
        BPL     NOWGE2          ;INPUT A NUMBER IF NUMERIC.
        BIT     INPFLG          ;GET?
        BVC     SETQUT          ;NO, GO SET QUOTE.
        INX
        STX     TXTPTR
        LDA     #$00            ;ZERO TERMINATORS.
        STA     CHARAC
        BEQ     RESETC
SETQUT  STA     CHARAC          ;ASSUME QUOTED STRING.
        CMP     #$22            ;TERMINATORS OK?
        BEQ     NOWGET          ;YES.
        LDA     #':'            ;SET TERMINATORS TO ":" AND
        STA     CHARAC
        LDA     #$2C            ;COMMA.
RESETC  CLC
NOWGET  STA     ENDCHR
        LDA     TXTPTR
        LDY     TXTPTR+1
        ADC     #$00            ;C IS SET PROPERLY ABOVE.
        BCC     NOWGE1
        INY
NOWGE1  JSR     STRLT2          ;MAKE A STRING DESCRIPTOR FOR THE VALUE
        JSR     ST2TXT          ;SET TEXT POINTER.
        JSR     GETSPT          ;DO ASSIGNMENT.
        JMP     STRDN2
NOWGE2  PHA
        LDA     BUF
        BEQ     TRMOK1
NOWGE3  PLA
        JSR     FIN
        LDA     INTFLG          ;SET CODES ON FLAG.
        JSR     QINTGR
STRDN2  JSR     CHRGOT          ;READ LAST CHARACTER.
        BEQ     TRMOK           ;":" OR EOL IS OK.
        CMP     #$2C            ;A COMMA?
        BEQ     TRMOK
        JMP     TRMNOK
TRMOK   LDA     TXTPTR
        LDY     TXTPTR+1
        STA     INPPTR          ;SAVE FOR MORE READS.
        STY     INPPTR+1
        LDA     VARTXT
        LDY     OPPTR+1
        STA     TXTPTR          ;POINT TO VARIABLE LIST.
        STY     TXTPTR+1
        JSR     CHRGOT          ;LOOK AT LAST VARIABLE LIST CHARACTER.
        BEQ     VAREND          ;THAT'S THE END OF THE LIST.
        JSR     CHKCOM          ;NOT END. CHECK FOR COMMA.
        JMP     INLOOP
TRMOK1  LDA     INPFLG
        BNE     NOWGE3
        JMP     SNERR1
DATLOP  JSR     DATAN           ;SKIP SOME TEXT.
        INY
        TAX                     ;END OF LINE?
        BNE     NOWLIN          ;SHO AIN'T.
        LDX     #ERROD          ;YES = "NO DATA" ERROR.
        INY
        LDA     (TXTPTR),Y
        BEQ     GETFOR2
        INY
        LDA     (TXTPTR),Y      ;GET HIGH BYTE OF LINE NUMBER.
        STA     DATLIN
        INY
        LDA     (TXTPTR),Y      ;GET LOW BYTE.
        INY
        STA     DATLIN+1
NOWLIN  LDA     (TXTPTR),Y      ;HOW IS IT?
        TAX
        JSR     ADDON           ;ADD [Y] TO [TXTPTR].
        CPX     #DATATK         ;IS IT A "DATA" STATEMENT.
        BNE     DATLOP          ;NOT QUITE RIGHT. KEEP LOOKING.
        JMP     DATBK1          ;THIS IS THE ONE !
VAREND  LDA     INPPTR          ;PUT AWAY A NEW DATA PNTR MAYBE.
        LDY     INPPTR+1
        LDX     INPFLG
        BPL     VARY0
        JMP     RESFIN
VARY0   LDY     #$00
        LDA     (INPPTR),Y      ;LAST DATA CHR COULD HAVE BEEN
        BEQ     VARY1           ;IT IS NULL.
        LDA     #$DF
        LDY     #$2C
        JMP     STROUT
VARY1   RTS
EXIGNT  .TEXT   "?EXTRA IGNORED"
        .BYTE   $0D,$00
TRYAGN  .TEXT   "?REENTER"
        .BYTE   $0D,$00
;
;ENDFOR (Microsoft NEXT without variable)
;
NEXT    BNE     GETFOR          ;NO VARIABLE ALLOWED (*)
        LDY     #$00            ;ANY FOR (*)
        BEQ     GETFOR1
GETFOR  JMP     SNERR
GETFOR1 STA     FORPNT
        STY     FORPNT+1
        JSR     FNDFOR
        BEQ     GETFOR3
        LDX     #$00
GETFOR2 BEQ     ERRGO4
GETFOR3 TXS
        INX
        INX
        INX
        INX
        TXA
        INX
        INX
        INX
        INX
        INX
        INX
        STX     INDEX2
        LDY     #$01            ;SET HI ADDR OF THING TO MOVE.
        JSR     MOVFM           ;GET QUANTITY INTO THE FAC.
        TSX
        LDA     STACK+9,X
        STA     FACSGN
        LDA     FORPNT
        LDY     FORPNT+1
        JSR     FADD            ;ADD INC TO LOOP VARIABLE.
        JSR     MOVVF           ;PACK THE FAC INTO MEMORY.
        LDY     #$01
        JSR     FCOMPN          ;COMPARE FAC WITH UPPER VALUE.
        TSX
        SEC
        SBC     STACK+9,X
        BEQ     LOOPDN          ;IF SIGN (FINAL-CURRENT)-SIGN STEP=0
        LDA     STACK+15,X
        STA     CURLIN          ;STORE LINE NUMBER OF "FOR" STATEMENT.
        LDA     STACK+16,X
        STA     CURLIN+1
        LDA     STACK+18,X
        STA     TXTPTR          ;STORE TEXT PNTR INTO "FOR" STATEMENT.
        LDA     STACK+17,X
        STA     TXTPTR+1
NEWSGO  JMP     NOTOL3          ;PROCESS NEXT STATEMENT.
LOOPDN  TXA
        ADC     #$11            ;ADDS 16 WITH CARRY.
        TAX
        TXS                     ;NEW STACK PNTR.
        JSR     CHRGOT
        CMP     #$2C            ;COMMA AT END?
        BNE     NEWSGO
        JSR     CHRGET
        JSR     GETFOR          ;DO NEXT BUT DON'T ALLOW BLANK VARIABLE
FRMNUM  JSR     FRMEVL
CHKNUM  CLC
        .BYTE   $24             ;BIT $38: SKIP THE NEXT BYTE (*)
CHKSTR  SEC                     ;SET CARRY.
CHKVAL  BIT     VALTYP          ;WILL NOT F UP "VALTYP".
        BMI     DOCSTR
        BCS     CHKERR
CHKOK   RTS
DOCSTR  BCS     CHKOK
CHKERR  LDX     #ERRTM
ERRGO4  JMP     ERROR
FRMEVL  LDX     TXTPTR
        BNE     FRMEV1
        DEC     TXTPTR+1
FRMEV1  DEC     TXTPTR
        LDX     #$00            ;INITIAL DUMMY PRECEDENCE IS 0.
        .BYTE   $24             ;BIT $48: SKIP THE NEXT BYTE (*)
LPOPER  PHA                     ;SAVE LOW PRECEDENCE. (MASK.)
        TXA
        PHA                     ;SAVE HIGH PRECEDENCE.
        LDA     #$01
        JSR     GETSTK          ;MAKE SURE THERE IS ROOM FOR
        JSR     EVAL            ;EVALUATE SOMETHING.
        LDA     #$00            ;PREPARE TO BUILD MASK MAYBE.
        STA     OPMASK
TSTOP   JSR     CHRGOT          ;REGET LAST CHARACTER.
LOPREL  SEC                     ;PREP TO SUBTRACT.
        SBC     #GREATK         ;IS CURRENT CHARACTER A RELATION?
        BCC     ENDREL          ;NO. RELATIONS ALL THROUGH.
        CMP     #$03            ;REALLY RELATIONAL?
        BCS     ENDREL          ;NO -- JUST BIG.
        CMP     #$01            ;RESET CARRY FOR ZERO ONLY.
        ROL     A               ;0 TO 1, 1 TO 2, 2 TO 4.
        EOR     #$01
        EOR     OPMASK          ;BRING IN THE OLD BITS.
        CMP     OPMASK          ;MAKE SURE THE NEW MASK IS BIGGER.
        BCC     SNERR5          ;SYNTAX ERROR. BECAUSE TWO OF THE SAME.
        STA     OPMASK          ;SAVE MASK.
        JSR     CHRGET
        JMP     LOPREL          ;GET THE NEXT CANDIDATE.
ENDREL  LDX     OPMASK          ;WERE THERE ANY?
        BNE     FINREL          ;YES, HANDLE AS SPECIAL OP.
        BCS     QOP             ;NOT AN OPERATOR.
        ADC     #$07
        BCC     QOP             ;NOT AN OPERATOR.
        ADC     VALTYP          ;[C]=1.
        BNE     ENDREL1         ;ONLY IF [A]=0 AND [VALTYP]=-1 (A STR).
        JMP     CAT
ENDREL1 ADC     #$FF            ;GET BACK ORIGINAL [A].
        STA     INDEX1
        ASL     A               ;MULTIPLY BY 2.
ENDREL2 ADC     INDEX1          ;BY THREE.
        TAY                     ;SET UP FOR LATER.
QPREC   PLA                     ;GET PREVIOUS PRECEDENCE.
        CMP     OPTAB,Y         ;IS OLD PRECEDENCE GREATER OR EQUAL?
        BCS     QCHNUM          ;YES, GO OPERATE.
        JSR     CHKNUM          ;CAN'T BE STRING HERE.
DOPREC  PHA                     ;SAVE OLD PRECEDENCE.
NEGPRC  JSR     DOPRE1          ;SET A RETURN ADDRESS FOR OP.
        PLA                     ;PULL OFF PREVIOUS PRECEDENCE.
        LDY     OPPTR           ;GET POINTER TO OP.
        BPL     QPREC1          ;THAT'S A REAL OPERATOR.
        TAX                     ;DONE ?
        BEQ     QOPGO           ;DONE !
        BNE     PULSTK
FINREL  LSR     VALTYP          ;GET VALUE TYPE INTO "C".
        TXA
        ROL     A               ;PUT VALTYP INTO LOW ORDER BIT OF MASK.
        LDX     TXTPTR          ;DECREMENT TEXT POINTER.
        BNE     FINRE2
        DEC     TXTPTR+1
FINRE2  DEC     TXTPTR
        LDY     #$1B            ;MAKE [YREG] POINT AT OPERATOR ENTRY.
        STA     OPMASK          ;SAVE THE OPERATION MASK.
        BNE     QPREC           ;SAVE IT ALL. BR ALWAYS.
QPREC1  CMP     OPTAB,Y         ;LAST PRECEDENCE IS GREATER?
        BCS     PULSTK          ;YES, GO OPERATE.
        BCC     DOPREC          ;NO SAVE ARGUMENT AND GET OTHER OPERAND.
DOPRE1  LDA     OPTAB+2,Y
        PHA                     ;DISP ADDR GOES ONTO STACK.
        LDA     OPTAB+1,Y
        PHA
        JSR     PUSHF1          ;SAVE FAC ON STACK UNPACKED.
        LDA     OPMASK          ;[ACCA] MAY BE MASK FOR REL.
        JMP     LPOPER
SNERR5  JMP     SNERR           ;GO TO AN ERROR.
PUSHF1  LDA     FACSGN
        LDX     OPTAB,Y         ;GET HIGH PRECEDENCE.
PUSHF   TAY                     ;GET POINTER INTO STACK.
        PLA
        STA     INDEX1
        INC     INDEX1
        PLA
        STA     INDEX1+1
        TYA
        PHA                     ;START WITH SIGN SET UP.
FORPSH  JSR     ROUND           ;PUT ROUNDED FAC ON STACK.
        LDA     FACLO           ;ENTRY POINT TO SKIP STORING SIGN.
        PHA
        LDA     FACMO
        PHA
        LDA     FACMOH
        PHA
        LDA     FACHO
        PHA
        LDA     FACEXP
        PHA
        JMP     (INDEX1)
QOP     LDY     #$FF
        PLA                     ;GET HIGH PRECEDENCE OF LAST OP.
QOPGO   BEQ     QOPRTS          ;DONE !
QCHNUM  CMP     #$64            ;RELATIONAL OPERATOR?
        BEQ     UNPSTK          ;YES, DON'T CHECK OPERAND.
        JSR     CHKNUM          ;MUST BE NUMBER.
UNPSTK  STY     OPPTR           ;SAVE OPERATOR'S POINTER FOR NEXT TIME.
PULSTK  PLA                     ;GET MASK FOR REL OP IF IT IS ONE.
        LSR     A               ;SETUP [C] FOR DOREL'S "CHKVAL".
        STA     DOMASK          ;SAVE FOR "DOCMP".
        PLA                     ;UNPACK STACK INTO ARG.
        STA     ARGEXP
        PLA
        STA     ARGHO
        PLA
        STA     ARGMOH
        PLA
        STA     ARGMO
        PLA
        STA     ARGLO
        PLA
        STA     ARGSGN
        EOR     FACSGN          ;GET PROBABLE RESULT SIGN.
        STA     ARISGN          ;ARITHMETIC SIGN. USED BY
QOPRTS  LDA     FACEXP          ;GET IT AND SET CODES.
UNPRTS  RTS                     ;RETURN.
EVAL    LDA     #$00            ;ASSUME VALUE WILL BE NUMERIC.
        STA     VALTYP
EVAL0   JSR     CHRGET          ;GET A CHARACTER.
        BCS     EVAL2
EVAL1   JMP     FIN             ;IT IS A NUMBER.
EVAL2   JSR     ISLETC          ;VARIABLE NAME?
        BCS     ISVAR           ;YES.
        CMP     #$2E
        BEQ     EVAL1
        CMP     #MINUTK         ;NEGATION?
        BEQ     DOMIN           ;SHO IS.
        CMP     #PLUSTK
        BEQ     EVAL0
        CMP     #$22            ;A QUOTE? A STRING?
        BNE     EVAL3
STRTXT  LDA     TXTPTR
        LDY     TXTPTR+1
        ADC     #$00            ;TO INC, ADD C=1.
        BCC     STRTX2
        INY
STRTX2  JSR     STRLIT          ;YES. GO PROCESS IT.
        JMP     ST2TXT
EVAL3   CMP     #NOTTK          ;CHECK FOR "NOT" OPERATOR.
        BNE     EVAL4
        LDY     #$18            ;"NOT" HAS PRECEDENCE 90.
        BNE     GONPRC          ;GO DO ITS EVALUATION.
;
;NOT: logical, gives 1 or 0
;
NOTOP   LDA     FACEXP          ;ZERO? (*)
        BNE     NOTOP1
        LDY     #$01            ;NO: 0 ... YES: 1 (*)
        .BYTE   $2C             ;BIT $00A0: SKIP THE NEXT 2 BYTES (*)
NOTOP1  LDY     #$00
        JMP     SNGFLT          ;FLOAT Y (*)
EVAL4   CMP     #FNTK           ;USER-DEFINED FUNCTION?
        BNE     EVAL5
        JMP     FNDOER
EVAL5   CMP     #ONEFUN         ;A FUNCTION NAME?
        BCC     PARCHK          ;FUNCTIONS ARE THE HIGHEST NUMBERED
        JMP     NOFUN1          ;CHARACTERS SO NO NEED TO CHECK
PARCHK  JSR     CHKOPN          ;ONLY POSSIBILITY LEFT IS
        JSR     FRMEVL          ;A FORMULA IN PARENTHESIS.
CHKCLS  LDA     #$29            ;CHECK FOR A RIGHT PARENTHESE
        .BYTE   $2C             ;BIT $28A9: SKIP THE NEXT 2 BYTES (*)
CHKOPN  LDA     #$28
        .BYTE   $2C             ;BIT $2CA9: SKIP THE NEXT 2 BYTES (*)
CHKCOM  LDA     #$2C
SYNCHR  LDY     #$00
        CMP     (TXTPTR),Y      ;CHARACTERS EQUAL?
        BNE     SNERR
CHRGO5  JMP     CHRGET
SNERR   LDX     #ERRSN          ;"SYNTAX ERROR"
        JMP     ERROR
DOMIN   LDY     #$15            ;A PRECEDENCE BELOW "^".
GONPRC  PLA                     ;GET RID OF RTS ADDR.
        PLA
        JMP     NEGPRC          ;EVALUTE FOR NEGATION.
ISVAR   JSR     PTRGET          ;GET A PNTR TO VARIABLE.
ISVRET  STA     FACMO
        STY     FACLO
        LDX     VALTYP
        BEQ     STRRTS1
        LDX     #$00
        STX     FACOV
STRRTS  RTS
STRRTS1 LDX     INTFLG
        BPL     MOVFMJ
        LDY     #$00
        LDA     (FACMO),Y       ;FETCH HIGH.
        TAX
        INY
        LDA     (FACMO),Y
        TAY                     ;PUT LOW IN Y.
        TXA                     ;GET HIGH IN A.
        JMP     GIVAYF
MOVFMJ  JMP     MOVFM
NOFUN   BRK                     ;IN$ IS NOT IMPLEMENTED: BRK (*)
        .FILL   18,$00          ;UNUSED
NOFUN1  CMP     #INSTK          ;IN$ (NO FUNCTION ADDRESS)? (*)
        BEQ     NOFUN
ISFUN   ASL     A               ;MULTIPLY BY TWO.
        PHA
        TAX
        JSR     CHRGET          ;SET UP FOR SYNCHK.
        CPX     #$CF            ;IS IT PAST "LASNUM"?
        BCC     OKNORM          ;NO, MUST BE NORMAL FUNCTION.
        JSR     CHKOPN          ;CHECK FOR AN OPEN PARENTHESE
        JSR     FRMEVL          ;EAT OPEN PAREN AND FIRST ARG.
        JSR     CHKCOM          ;TWO ARGS SO COMMA MUST DELIMIT.
        JSR     CHKSTR          ;MAKE SURE FIRST WAS STRING.
        PLA                     ;GET FUNCTION NUMBER.
        TAX
        LDA     FACLO
        PHA
        LDA     FACMO
        PHA
        TXA
        PHA                     ;RESAVE FUNCTION NUMBER.
        JSR     GETBYT          ;[X]=VALUE OF FORMULA.
        PLA                     ;GET FUNCTION NUMBER.
        TAY
        TXA
        PHA
        JMP     FINGO           ;DISPATCH TO FUNCTION.
OKNORM  JSR     PARCHK          ;READ A FORMULA SURROUNDED BY PARENS.
        PLA                     ;GET DISPATCH FUNCTION.
        TAY
FINGO   LDA     FUNDSP-$A4,Y    ;TOKEN*2 IN Y, $A4 = ONEFUN*2 AND $FF (*)
        STA     SIZE
        LDA     FUNDSP-$A4+1,Y
        STA     OLDOV
        JSR     JMPER           ;DISPATCH!
        JMP     CHKNUM          ;CHECK IT FOR NUMERICNESS AND RETURN.
;
;OR and AND: logical, give 1 or 0
;
ORLOG   LDA     ARGEXP          ;OR: ONE OF THEM NOT ZERO? (*)
        ORA     FACEXP
        BNE     BOOL1
ANDLOG  LDA     ARGEXP          ;AND: BOTH NOT ZERO? (*)
        BEQ     BOOL0
        LDA     FACEXP
        BNE     BOOL1
BOOL0   LDY     #$00            ;FALSE (*)
        .BYTE   $2C             ;LDY #$01 TRUE (*)
BOOL1   LDY     #$01
        JMP     SNGFLT          ;FLOAT Y (*)
DOREL   JSR     CHKVAL          ;CHECK FOR MATCH.
        BCS     STRCMP          ;IT IS A STRING.
        LDA     ARGSGN          ;PACK ARG FOR FCOMP.
        ORA     #$7F
        AND     ARGHO
        STA     ARGHO
        LDA     #ARGEXP&$FF
        LDY     #ARGEXP/256
        JSR     FCOMP
        TAX
        JMP     QCOMP
STRCMP  LDA     #$00            ;RESULT WILL BE NUMERIC.
        STA     VALTYP
        DEC     OPMASK          ;TURN OFF VALTYP WHICH WAS STRING.
        JSR     FREFAC          ;FREE THE FACLO STRING.
        STA     DSCTMP          ;SAVE FOR LATER.
        STX     FACHO
        STY     FACMOH
        LDA     ARGMO           ;GET POINTER TO OTHER STRING.
        LDY     ARGLO
        JSR     FRETMP          ;FREES FIRST DESC POINTER.
        STX     ARGMO
        STY     ARGLO
        TAX                     ;COPY COUNT INTO X.
        SEC
        SBC     DSCTMP          ;WHICH IS GREATER. IF 0, ALL SET UP.
        BEQ     STASGN          ;JUST PUT SIGN OF DIFFERENCE AWAY.
        LDA     #$01
        BCC     STASGN          ;SIGN IS POSITIVE.
        LDX     DSCTMP          ;LENGTH OF FAC IS SHORTER.
        LDA     #$FF            ;GET A MINUS 1 FOR NEGATIVES.
STASGN  STA     FACSGN          ;KEEP FOR LATER.
        LDY     #$FF            ;SET POINTER TO FIRST STRING. (ARG.)
        INX                     ;TO LOOP PROPERLY.
NXTCMP  INY
        DEX                     ;ANY CHARACTERS LEFT TO COMPARE?
        BNE     GETCMP          ;NOT DONE YET.
        LDX     FACSGN          ;USE SIGN OF LENGTH DIFFERENCE
QCOMP   BMI     DOCMP           ;C IS ALWAYS SET THEN.
        CLC
        BCC     DOCMP           ;ALWAYS BRANCH.
GETCMP  LDA     (ARGMO),Y       ;GET NEXT CHAR TO COMPARE.
        CMP     (FACHO),Y
        BEQ     NXTCMP          ;YEP. TRY FURTHER.
        LDX     #$FF            ;SET A POSITIVE DIFFERENCE.
        BCS     DOCMP           ;PUT STACK BACK TOGETHER.
        LDX     #$01            ;SET A NEGATIVE DIFFERENCE.
DOCMP   INX                     ;-1 TO 1, 0 TO 2, 1 TO 4.
        TXA
        ROL     A
        AND     DOMASK
        BEQ     GOFLOT
        LDA     #$01            ;MAP 0 TO 0. ALL OTHERS TO -1.
GOFLOT  JMP     FLOAT           ;FLOAT THE ONE-BYTE RESULT INTO FAC.
        .FILL   9,$00           ;UNUSED
DIM3    JSR     CHKCOM          ;MUST BE A COMMA
DIM     TAX                     ;SET [ACCX] NONZERO.
DIM1    JSR     PTRGT1
DIMCON  JSR     CHRGOT          ;GET LAST CHARACTER.
        BNE     DIM3
        RTS
PTRGET  LDX     #$00            ;MAKE [ACCX]=0.
        JSR     CHRGOT          ;RETRIEVE LAST CHARACTER.
PTRGT1  STX     DIMFLG          ;STORE FLAG AWAY.
PTRGT2  STA     VARNAM
        JSR     CHRGOT          ;GET CURRENT CHARACTER
        JSR     ISLETC          ;CHECK FOR LETTER.
        BCS     PTRGT3          ;MUST HAVE A LETTER.
INTERR  JMP     SNERR
PTRGT3  LDX     #$00            ;ASSUME NO SECOND CHARACTER.
        STX     VALTYP          ;DEFAULT IS NUMERIC.
        STX     INTFLG
        JMP     WARMST1
;
;Entry points, in the middle of PTRGET
;
COLDST  JMP     (COLDV)         ;COLD START (*)
WARMST  JMP     READY           ;WARM START (*)
        .FILL   1,$00           ;UNUSED
WARMST1 JSR     CHRGET          ;GET FOLLOWING CHARACTER.
        BCC     ISSEC           ;CARRY RESET BY CHRGET IF NUMERIC.
        JSR     ISLETC          ;SET CARRY IF NOT ALPHABETIC.
        BCC     NOSEC           ;ALLOW ALPHABETICS.
ISSEC   TAX                     ;IT IS A NUMBER -- SAVE IN ACCX.
EATEM   JSR     CHRGET          ;LOOK AT NEXT CHARACTER.
        BCC     EATEM           ;SKIP NUMERICS.
        JSR     ISLETC
        BCS     EATEM           ;SKIP ALPHABETICS.
NOSEC   CMP     #'$'            ;IS IT A STRING?
        BNE     NOTSTR          ;IF NOT, [VALTYP]=0.
        LDA     #$FF            ;SET [VALTYP]=255 (STRING !).
        STA     VALTYP
        BNE     TURNON          ;ALWAYS GOES.
NOTSTR  CMP     #'%'            ;INTEGER VARIABLE?
        BNE     STRNAM          ;NO.
        LDA     SUBFLG
        BMI     INTERR
        LDA     #$80
        STA     INTFLG          ;SET FLAG.
        ORA     VARNAM          ;TURN ON BOTH HIGH BITS.
        STA     VARNAM
TURNON  TXA
        ORA     #$80
        TAX
        JSR     CHRGET          ;GET CHARACTER AFTER $.
STRNAM  STX     VARNAM+1        ;STORE AWAY SECOND CHARACTER.
        SEC
        ORA     SUBFLG          ;ADD FLAG WHETHER TO ALLOW ARRAYS.
        SBC     #$28            ;(CHECK FOR "(") WON'T MATCH IF SUBFLG SET.
        BNE     STRNAM2         ;IT IS!
STRNAM1 JMP     QINTGO1
STRNAM2 BIT     SUBFLG
        BMI     STRNAM3
        BVS     STRNAM1
STRNAM3 LDA     #$00            ;ALLOW SUBSCRIPTS AGAIN.
        STA     SUBFLG
        LDA     VARTAB          ;PLACE TO START SEARCH.
        LDX     VARTAB+1
        LDY     #$00
STXFND  STX     LOWTR+1
LOPFND  STA     LOWTR
        CPX     ARYTAB+1        ;AT END OF TABLE YET?
        BNE     LOPFN
        CMP     ARYTAB
        BEQ     NOTFNS          ;YES. WE COULDN'T FIND IT.
LOPFN   LDA     VARNAM
        CMP     (LOWTR),Y       ;COMPARE HIGH ORDERS.
        BNE     NOTIT           ;NO COMPARISON.
        LDA     VARNAM+1
        INY
        CMP     (LOWTR),Y       ;AND THE LOW PART?
        BEQ     FINPTR          ;THAT'S IT ! THAT'S IT !
        DEY
NOTIT   CLC
        LDA     LOWTR
        ADC     #$07            ;MAKES NO DIF AMONG TYPES.
        BCC     LOPFND
        INX
        BNE     STXFND          ;ALWAYS BRANCHES.
ISLETC  CMP     #'A'
        BCC     ISLRTS          ;IF LESS THAN "A", RET.
        SBC     #$7B
        SEC
        SBC     #$85            ;RESET CARRY IF [A] .GT. "Z".
ISLRTS  RTS                     ;RETURN TO CALLER.
NOTFNS  PLA                     ;CHECK WHO'S CALLING.
        PHA                     ;RESTORE IT.
        CMP     #$D7            ;IS EVAL CALLING?
        BNE     VAROK           ;NO, CARRY ON.
        TSX
        LDA     STACK+2,X
        CMP     #$DE
        BNE     VAROK
LDZR    LDA     #ZERO&$FF       ;SET UP PNTR TO SIMULATED ZERO.
        LDY     #ZERO/256
        RTS                     ;FOR STRINGS OR NUMERIC.
ZERO    .BYTE   $00,$00         ;FLOATING ZERO (EXPONENT 0)
VAROK   LDA     ARYTAB
        LDY     ARYTAB+1
        STA     LOWTR           ;LOWEST THING TO MOVE.
        STY     LOWTR+1
        LDA     STREND          ;GET HIGHEST ADDR TO MOVE.
        LDY     STREND+1
        STA     HIGHTR
        STY     HIGHTR+1
        CLC
        ADC     #$07
        BCC     NOTEVE
        INY
NOTEVE  STA     HIGHDS          ;PLACE TO STUFF IT.
        STY     HIGHDS+1
        JSR     BLTU            ;MOVE IT ALL.
        LDA     HIGHDS          ;AND SET UP
        LDY     HIGHDS+1
        INY
        STA     ARYTAB          ;NEW START OF ARRAY TABLE.
        STY     ARYTAB+1
        LDY     #$00            ;GET ADDR OF VARIABLE ENTRY.
        LDA     VARNAM
        STA     (LOWTR),Y
        INY
        LDA     VARNAM+1
        STA     (LOWTR),Y       ;STORE NAME OF VARIABLE.
        LDA     #$00
        INY
        STA     (LOWTR),Y
        INY
        STA     (LOWTR),Y
        INY
        STA     (LOWTR),Y
        INY
        STA     (LOWTR),Y       ;FOURTH ZERO FOR DEF FUNC.
        INY
        STA     (LOWTR),Y
FINPTR  LDA     LOWTR
        CLC
        ADC     #$02
        LDY     LOWTR+1
        BCC     FINNOW
        INY
FINNOW  STA     VARPNT          ;THIS IS IT.
        STY     VARPNT+1
        RTS
FMAPTR  LDA     COUNT
        ASL     A
        ADC     #$05            ;POINT TO ENTRIES. C CLR'D BY ASL.
        ADC     LOWTR
        LDY     LOWTR+1
        BCC     JSRGM
        INY
JSRGM   STA     ARYPNT
        STY     HIGHDS+1
        RTS
N32768  .BYTE   $90,$80,$00,$00 ;-32768 (4 BYTES, THE FIFTH IS THE NEXT OPCODE)
INTIDX  JSR     CHRGET
        JSR     FRMNUM          ;GET A NUMBER
POSINT  LDA     FACSGN
        BMI     NONONO          ;IF NEGATIVE, BLOW HIM OUT.
AYINT   LDA     FACEXP
        CMP     #$90            ;FAC .GT. 32767?
        BCC     QINTGO
        LDA     #N32768&$FF     ;GET ADDR OF -32768.
        LDY     #N32768/256
        JSR     FCOMP           ;SEE IF FAC=[[Y,A]].
NONONO  BNE     FCERR           ;NO, FAC IS TOO BIG.
QINTGO  JMP     QINT            ;GO TO QINT AND SHOVE IT.
QINTGO1 LDA     SUBFLG
        BNE     INDLOP1
ISARY   LDA     DIMFLG
        ORA     INTFLG
        PHA                     ;SAVE [DIMFLG] FOR RECURSION.
        LDA     VALTYP
        PHA                     ;SAVE [VALTYP] FOR RECURSION.
        LDY     #$00            ;SET NUMBER OF DIMENSIONS TO ZERO.
INDLOP  TYA                     ;SAVE NUMBER OF DIMS.
        PHA
        LDA     VARNAM+1        ;SAVE LOOKS.
        PHA
        LDA     VARNAM
        PHA
        JSR     INTIDX          ;EVALUATE INDICE INTO FACMO&LO.
        PLA                     ;GET BACK ALL... WE'RE HOME.
        STA     VARNAM
        PLA
        STA     VARNAM+1
        PLA                     ;(# OF DIMS).
        TAY
        TSX
        LDA     STACK+2,X
        PHA                     ;PUSH DIMFLG AND VALTYP FURTHER.
        LDA     STACK+1,X
        PHA
        LDA     INDICE          ;PUT INDICE ONTO STACK.
        STA     STACK+2,X
        LDA     FACLO
        STA     STACK+1,X
        INY                     ;INCREMENT # OF DIMS.
        JSR     CHRGOT          ;GET TERMINATING CHARACTER.
        CMP     #$2C            ;A COMMA?
        BEQ     INDLOP          ;YES.
        STY     COUNT           ;SAVE COUNT OF DIMS.
        JSR     CHKCLS          ;MUST BE CLOSED PAREN.
        PLA
        STA     VALTYP          ;GET VALTYP AND
        PLA
        STA     INTFLG
        AND     #$7F
        STA     DIMFLG          ;DIMFLG OFF STACK.
INDLOP1 LDX     ARYTAB          ;PLACE TO START SEARCH.
        LDA     ARYTAB+1
LOPFDA  STX     LOWTR
        STA     LOWTR+1
        CMP     STREND+1        ;END OF ARRAYS?
        BNE     LOPFDV
        CPX     STREND
        BEQ     GOTARY2         ;A FINE THING! NO ARRAY!.
LOPFDV  LDY     #$00
        LDA     (LOWTR),Y
        INY
        CMP     VARNAM          ;COMPARE HIGH ORDERS.
        BNE     NMARY1          ;NO WAY IS IT THIS. GET OUT OF HERE.
        LDA     VARNAM+1
        CMP     (LOWTR),Y       ;LOW ORDERS?
        BEQ     GOTARY          ;WELL, HERE IT IS !!
NMARY1  INY
        LDA     (LOWTR),Y       ;GET LENGTH.
        CLC
        ADC     LOWTR
        TAX
        INY
        LDA     (LOWTR),Y
        ADC     LOWTR+1
        BCC     LOPFDA          ;ALWAYS BRANCHES.
BSERR   LDX     #ERRBS          ;GET BAD SUB ERROR NUMBER.
        .BYTE   $2C             ;BIT $35A2: SKIP THE NEXT 2 BYTES (*)
FCERR   LDX     #ERRFC          ;TOO BIG. "FUNCTION CALL" ERROR.
ERRGO3  JMP     ERROR
GOTARY  LDX     #ERRDD          ;PERHAPS A "RE-DIMENSION" ERROR
        LDA     DIMFLG          ;TEST THE DIMFLG
        BNE     ERRGO3
        LDA     SUBFLG          ;SUBSCRIPTS NOT ALLOWED? (*)
        BEQ     GOTARY1
        SEC
        RTS
GOTARY1 JSR     FMAPTR
        LDA     COUNT
        LDY     #$04
        CMP     (LOWTR),Y
        BNE     BSERR
        JMP     GETDEF
GOTARY2 LDA     SUBFLG          ;SUBSCRIPTS NOT ALLOWED? (*)
        BEQ     GOTARY3
        LDX     #$2A            ;ARRAY NOT FOUND: ERROR $2A (OUT OF DATA) (*)
        JMP     ERROR
GOTARY3 JSR     FMAPTR
        JSR     REASON
        LDA     #$00
        TAY
        STA     FBUFPT+1
        LDX     #$05
        LDA     VARNAM
        STA     (LOWTR),Y
        BPL     GOTARY4
        DEX
GOTARY4 INY
        LDA     VARNAM+1
        STA     (LOWTR),Y
        BPL     GOTARY5
        DEX
        DEX
GOTARY5 STX     FBUFPT
        LDA     COUNT
        INY
        INY
        INY
        STA     (LOWTR),Y       ;SAVE NUMBER OF DIMENSIONS.
LOPPTA  LDX     #$0B            ;DEFAULT SIZE.
        LDA     #$00
        BIT     DIMFLG
        BVC     NOTDIM          ;NOT IN A DIM STATEMENT.
        PLA                     ;GET LOW ORDER OF INDICE.
        CLC
        ADC     #$01
        TAX
        PLA                     ;GET HIGH PART OF INDICE.
        ADC     #$00
NOTDIM  INY
        STA     (LOWTR),Y       ;STORE HIGH PART OF INDICE.
        INY
        TXA
        STA     (LOWTR),Y       ;STORE LOW ORDER OF INDICE.
        JSR     UMULT           ;[X,A]=[CURTOL]*[LOWTR,Y]
        STX     CURTOL          ;SAVE NEW TALLY.
        STA     FBUFPT+1
        LDY     INDEX
        DEC     COUNT           ;ANY MORE INDICES LEFT?
        BNE     LOPPTA          ;YES.
        ADC     HIGHDS+1
        BCS     OMERR1          ;OVERFLOW.
        STA     HIGHDS+1
        TAY
        TXA
        ADC     ARYPNT
        BCC     GREASE
        INY
        BEQ     OMERR1
GREASE  JSR     REASON          ;GET ROOM.
        STA     STREND          ;NEW END OF STORAGE.
        STY     STREND+1
        LDA     #$00            ;STORING [ACCA] IS FASTER THAN CLEAR.
        INC     FBUFPT+1
        LDY     CURTOL
        BEQ     DECCUR
ZERITA  DEY
        STA     (ARYPNT),Y
        BNE     ZERITA          ;NO. CONTINUE.
DECCUR  DEC     HIGHDS+1
        DEC     FBUFPT+1
        BNE     ZERITA          ;DO ANOTHER BLOCK.
        INC     HIGHDS+1
        SEC
        LDA     STREND          ;RESTORE [ACCA].
        SBC     LOWTR           ;DETERMINE LENGTH.
        LDY     #$02
        STA     (LOWTR),Y       ;LOW.
        LDA     STREND+1
        INY
        SBC     LOWTR+1
        STA     (LOWTR),Y       ;HIGH.
        LDA     DIMFLG
        BNE     DIMRTS          ;BYE.
        INY
GETDEF  LDA     (LOWTR),Y
        STA     COUNT           ;SAVE A COUNTER.
        LDA     #$00            ;ZERO [CURTOL].
        STA     CURTOL
INLPNM  STA     FBUFPT+1
        INY
        PLA                     ;GET LOW INDICE.
        TAX
        STA     INDICE
        PLA                     ;AND THE HIGH PART
        STA     FACLO
        CMP     (LOWTR),Y       ;COMPARE WITH MAX INDICE.
        BCC     INLPN2
        BNE     BSERR7          ;IF GREATER, "BAD SUBSCRIPT" ERROR.
        INY
        TXA
        CMP     (LOWTR),Y
        BCC     INLPN1
BSERR7  JMP     BSERR
OMERR1  JMP     OMERR
INLPN2  INY
INLPN1  LDA     FBUFPT+1
        ORA     CURTOL
        CLC                     ;PREPARE TO GET INDICE BACK.
        BEQ     ADDIND          ;GET HIGH PART OF INDICE BACK.
        JSR     UMULT           ;MULTIPLY [CURTOL] BY [LOWTR,Y,Y+1].
        TXA
        ADC     INDICE          ;ADD IN [INDICE].
        TAX
        TYA
        LDY     INDEX1
ADDIND  ADC     FACLO
        STX     CURTOL
        DEC     COUNT           ;ANY MORE?
        BNE     INLPNM          ;YES.
        STA     FBUFPT+1
        LDX     #$05
        LDA     VARNAM
        BPL     ADDIND1
        DEX
ADDIND1 LDA     VARNAM+1
        BPL     STOML1
        DEX
        DEX
STOML1  STX     ADDEND
        LDA     #$00
        JSR     UMULTD          ;ON RTS, A&Y=HI . X=LO.
        TXA
        ADC     ARYPNT
        STA     VARPNT
        TYA
        ADC     HIGHDS+1
        STA     VARPNT+1
        TAY
        LDA     VARPNT
DIMRTS  RTS                     ;RETURN TO CALLER.
UMULT   STY     INDEX
        LDA     (LOWTR),Y
        STA     ADDEND          ;LOW, THEN HIGH.
        DEY
        LDA     (LOWTR),Y       ;PUT [LOWTR,Y,Y+1] IN FASTER MEMORY.
UMULTD  STA     RESLO
        LDA     #$10
        STA     DECCNT
        LDX     #$00            ;CLR THE ACCS.
        LDY     #$00            ;RESULT INITIALLY ZERO.
UMULTC  TXA
        ASL     A               ;MULTIPLY BY TWO.
        TAX
        TYA
        ROL     A
        TAY
        BCS     OMERR1          ;TWO MUCH !
        ASL     CURTOL
        ROL     FBUFPT+1
        BCC     UMLCNT          ;NOTHING IN THIS POSITION TO MULTIPLY.
        CLC
        TXA
        ADC     ADDEND
        TAX
        TYA
        ADC     RESLO
        TAY
        BCS     OMERR1          ;MAN, JUST TOO MUCH !
UMLCNT  DEC     DECCNT          ;DONE?
        BNE     UMULTC          ;KEEP IT UP.
UMLRTS  RTS                     ;YES, ALL DONE.
FRE     LDA     VALTYP
        BEQ     NOFREF
        JSR     FREFAC
NOFREF  JSR     GARBA2
        SEC
        LDA     FRETOP          ;WE WANT
        SBC     STREND          ;[FRETOP]-[STREND].
        TAY
        LDA     FRETOP+1
        SBC     STREND+1
GIVAYF  LDX     #$00
        STX     VALTYP
        STA     FACHO
        STY     FACMOH
        LDX     #$90            ;SET EXPONENT TO 2^16.
        JMP     FLOATS          ;TURN IT TO A FLOATING PNT #.
POS     LDY     TRMPOS          ;GET POSITION.
SNGFLT  LDA     #$00
        SEC
        BEQ     GIVAYF          ;FLOAT IT.
ERRDIR  LDX     CURLIN+1        ;DIR MODE HAS [CURLIN]=0,255
        INX                     ;SO NOW, IS RESULT ZERO?
        BNE     DIMRTS          ;YES.
        LDX     #ERRID          ;INPUT DIRECT ERROR CODE.
        .BYTE   $2C             ;BIT $30A2: SKIP THE NEXT 2 BYTES (*)
ERRGUF  LDX     #$30            ;USER DEFINED FUNCTION NEVER DEFINED
ERRGO1  JMP     ERROR
DEF     JSR     GETFNM          ;GET A PNTR TO THE FUNCTION.
        JSR     ERRDIR
        JSR     CHKOPN          ;MUST HAVE "(".
        LDA     #$80
        STA     SUBFLG          ;PROHIBIT SUBSCRIPTED VARIABLES.
        JSR     PTRGET          ;GET PNTR TO ARGUMENT.
        JSR     CHKNUM          ;IS IT A NUMBER?
        JSR     CHKCLS          ;MUST HAVE ")"
        LDA     #EQULTK         ;MUST HAVE "=".
        JSR     SYNCHR
        PHA
        LDA     VARPNT+1
        PHA
        LDA     VARPNT
        PHA
        LDA     TXTPTR+1
        PHA
        LDA     TXTPTR
        PHA
        JSR     DATA
        JMP     DEFFIN
GETFNM  LDA     #FNTK           ;MUST START WITH FN.
        JSR     SYNCHR
        ORA     #$80
        STA     SUBFLG
        JSR     PTRGT2          ;GET POINTER TO FUNCTION OR CREATE ANEW.
        STA     DEFPNT
        STY     DEFPNT+1
        JMP     CHKNUM          ;MAKE SURE IT'S NOT A STRING AND RETURN.
FNDOER  JSR     GETFNM          ;GET THE FUNCTION'S NAME.
        LDA     DEFPNT+1
        PHA
        LDA     DEFPNT
        PHA
        JSR     PARCHK          ;EVALUATE PARAMETER.
        JSR     CHKNUM
        PLA
        STA     DEFPNT
        PLA
        STA     DEFPNT+1
        LDY     #$02
        LDA     (DEFPNT),Y      ;GET POINTER TO VARIABLE.
        STA     VARPNT          ;SAVE VARIABLE POINTER.
        TAX
        INY
        LDA     (DEFPNT),Y
        BEQ     ERRGUF
        STA     VARPNT+1
        INY
DEFSTF  LDA     (VARPNT),Y
        PHA                     ;PUSH IT ALL ON STACK.
        DEY                     ;SINCE WE ARE RECURSING MAYBE.
        BPL     DEFSTF
        LDY     VARPNT+1
        JSR     MOVMF           ;PUT CURRENT FAC INTO OUR ARG VARIABLE.
        LDA     TXTPTR+1        ;SAVE TEXT POINTER.
        PHA
        LDA     TXTPTR
        PHA
        LDA     (DEFPNT),Y      ;PNTR TO FUNCTION.
        STA     TXTPTR
        INY
        LDA     (DEFPNT),Y
        STA     TXTPTR+1
        LDA     VARPNT+1        ;SAVE VARIABLE POINTER.
        PHA
        LDA     VARPNT
        PHA
        JSR     FRMNUM          ;EVALUATE FORMULA AND CHECK NUMERIC.
        PLA
        STA     DEFPNT
        PLA
        STA     DEFPNT+1
        JSR     CHRGOT
        BEQ     DEFSTF1         ;IT DIDN'T TERMINATE. HUH?
        JMP     SNERR
DEFSTF1 PLA                     ;RESTORE TEXT PNTR.
        STA     TXTPTR
        PLA
        STA     TXTPTR+1
DEFFIN  LDY     #$00
        PLA                     ;GET OLD ARG VALUE OFF STACK
        STA     (DEFPNT),Y      ;AND PUT IT BACK IN VARIABLE.
        PLA
        INY
        STA     (DEFPNT),Y
        PLA
        INY
        STA     (DEFPNT),Y
        PLA
        INY
        STA     (DEFPNT),Y
        PLA
        INY
        STA     (DEFPNT),Y
DEFRTS  RTS
STR     JSR     CHKNUM          ;ARG HAS TO BE NUMERIC.
        LDY     #$00
        JSR     FOUTC           ;DO ITS OUTPUT.
        PLA
        PLA
TIMSTR  LDA     #LOFBUF&$FF
        LDY     #LOFBUF/256
        BEQ     STRLIT          ;SCAN IT AND TURN IT INTO A STRING.
STRINI  LDX     FACMO           ;GET FACMO TO STORE IN DSCPNT.
        LDY     FACLO
        STX     DSCPNT          ;RETAIN THE DESCRIPTOR POINTER.
        STY     DSCPNT+1
STRSPA  JSR     GETSPA          ;GET STRING SPACE.
        STX     FACHO
        STY     FACMOH
        STA     DSCTMP          ;SAVE LENGTH.
        RTS                     ;ALL DONE.
STRLIT  LDX     #$22            ;ASSUME STRING ENDS ON QUOTE.
STRLIT1 STX     CHARAC
        STX     ENDCHR
STRLT2  STA     STRNG1          ;SAVE POINTER TO STRING.
        STY     FACOV
        STA     FACHO
        STY     FACMOH
        LDY     #$FF            ;INITIALIZE CHARACTER COUNT.
STRGET  INY
        LDA     (STRNG1),Y      ;GET CHARACTER.
        BEQ     STRFI1          ;IF ZERO.
        CMP     CHARAC          ;THIS TERMINATOR?
        BEQ     STRFIN          ;YES.
        CMP     ENDCHR
        BNE     STRGET          ;LOOK FURTHER.
STRFIN  CMP     #$22            ;QUOTE?
        BEQ     STRFI2
STRFI1  CLC                     ;NO, BACK UP.
STRFI2  STY     DSCTMP          ;RETAIN COUNT.
        TYA
        ADC     STRNG1          ;WISHING TO SET [TXTPTR].
        STA     STRNG2
        LDX     FACOV
        BCC     STRST2
        INX
STRST2  STX     FBUFPT+1
        LDA     FACOV
        BEQ     STRCP
        CMP     #$02
        BNE     PUTNEW
STRCP   TYA
        JSR     STRINI
        LDX     STRNG1
        LDY     FACOV
        JSR     MOVSTR          ;MOVE STRING.
PUTNEW  LDX     TEMPPT          ;POINTER TO FIRST FREE TEMP.
        CPX     #$5E
        BNE     PUTNW1
ERRST1  LDX     #ERRST          ;STRING TEMPORARY ERROR.
ERRGO2  JMP     ERROR           ;GO TELL HIM.
PUTNW1  LDA     DSCTMP
        STA     START,X
        LDA     FACHO
        STA     START+1,X
        LDA     FACMOH
        STA     START+2,X
        LDY     #$00
        STX     FACMO
        STY     FACLO
        DEY
        STY     VALTYP          ;TYPE IS "STRING".
        STX     LASTPT          ;SET POINTER TO LAST-USED TEMP.
        INX
        INX
        INX                     ;POINT FURTHER.
        STX     TEMPPT          ;SAVE POINTER TO NEXT TEMP IF ANY.
        RTS                     ;ALL DONE.
GETSPA  LSR     GARBFL          ;SIGNAL NO GARBAGE COLLECTION YET.
TRYAG2  PHA                     ;SAVE FOR LATER.
        EOR     #$FF
        SEC                     ;ADD ONE TO COMPLETE NEGATION.
        ADC     FRETOP
        LDY     FRETOP+1
        BCS     TRYAG3
        DEY
TRYAG3  CPY     STREND+1        ;COMPARE HIGH ORDERS.
        BCC     GARBAG          ;MAKE ROOM FOR MORE.
        BNE     STRFRE          ;SAVE NEW FRETOP.
        CMP     STREND          ;COMPARE LOW ORDERS.
        BCC     GARBAG          ;CLEAN UP.
STRFRE  STA     FRETOP          ;SAVE NEW [FRETOP].
        STY     FRETOP+1
        STA     FRESPC          ;PUT IT THERE OLD MAN.
        STY     FRESPC+1
        TAX                     ;PRESERVE A IN X.
        PLA                     ;GET COUNT BACK IN ACCA.
        RTS                     ;ALL DONE.
GARBAG  LDX     #ERROM          ;"OUT OF STRING SPACE"
        LDA     GARBFL
        BMI     ERRGO2
        JSR     GARBA2
        LDA     #$80
        STA     GARBFL
        PLA                     ;GET BACK STRING LENGTH.
        BNE     TRYAG2          ;ALWAYS BRANCHES.
GARBA2  LDX     MEMSIZ
        LDA     MEMSIZ+1
GARBA1  STX     FRETOP
        STA     FRETOP+1
        LDY     #$00
        STY     DEFPNT+1
        LDA     STREND
        LDX     STREND+1
        STA     GRBTOP
        STX     LOWTR+1
        LDA     #TEMPST&$FF
        LDX     #TEMPST/256
        STA     INDEX1
        STX     INDEX1+1
TVAR    CMP     TEMPPT          ;DONE WITH TEMPS?
        BEQ     SVARS           ;YEP.
        JSR     DVAR
        BEQ     TVAR            ;LOOP.
SVARS   LDA     #$07
        STA     FOUR6
        LDA     VARTAB          ;GET START OF SIMPLE VARIABLES.
        LDX     VARTAB+1
        STA     INDEX1
        STX     INDEX1+1
SVAR    CPX     ARYTAB+1        ;DONE WITH SIMPLE VARIABLES?
        BNE     SVARGO          ;NO.
        CMP     ARYTAB
        BEQ     ARYVAR          ;YEP.
SVARGO  JSR     DVARS           ;DO IT , AGAIN.
        BEQ     SVAR            ;LOOP.
ARYVAR  STA     ARYPNT          ;SAVE FOR ADDITION.
        STX     HIGHDS+1
        LDA     #$03
        STA     FOUR6
ARYVA2  LDA     ARYPNT          ;GET THE POINTER TO VARIABLE.
        LDX     HIGHDS+1
ARYVA3  CPX     STREND+1        ;DONE WITH ARRAYS?
        BNE     ARYVGO          ;NO.
        CMP     STREND
        BNE     ARYVGO          ;YES, GO FINISH UP.
        JMP     GRBRTS1
ARYVGO  STA     INDEX1
        STX     INDEX1+1
        LDY     #$00
        LDA     (INDEX1),Y
        TAX
        INY
        LDA     (INDEX1),Y
        PHP
        INY
        LDA     (INDEX1),Y
        ADC     ARYPNT
        STA     ARYPNT          ;FORM POINTER TO NEXT ARRAY VAR.
        INY
        LDA     (INDEX1),Y
        ADC     HIGHDS+1
        STA     HIGHDS+1
        PLP
        BPL     ARYVA2
        TXA
        BMI     ARYVA2
        INY
        LDA     (INDEX1),Y
        LDY     #$00            ;RESET INDEX Y.
        ASL     A
        ADC     #$05            ;CARRY IS OFF AND OFF AFTER ADD.
        ADC     INDEX1
        STA     INDEX1
        BCC     ARYGET
        INC     INDEX1+1
ARYGET  LDX     INDEX1+1
ARYSTR  CPX     HIGHDS+1
        BNE     GOGO
        CMP     ARYPNT
        BEQ     ARYVA3          ;YES.
GOGO    JSR     DVAR
        BEQ     ARYSTR          ;CYCLE.
DVARS   LDA     (INDEX1),Y
        BMI     DVARTS
        INY
        LDA     (INDEX1),Y
        BPL     DVARTS
        INY
DVAR    LDA     (INDEX1),Y      ;IS LENGTH=0?
        BEQ     DVARTS          ;YES, RETURN.
        INY
        LDA     (INDEX1),Y      ;GET LOW(ADR).
        TAX
        INY
        LDA     (INDEX1),Y
        CMP     FRETOP+1        ;COMPARE HIGHS.
        BCC     DVAR2           ;IF THIS STRING'S PNTR .GE. [FRETOP]
        BNE     DVARTS          ;NO NEED TO MESS WITH IT FURTHER.
        CPX     FRETOP          ;COMPARE LOWS.
        BCS     DVARTS
DVAR2   CMP     LOWTR+1
        BCC     DVARTS          ;IF THIS STRING IS BELOW PREVIOUS,
        BNE     DVAR3
        CPX     GRBTOP          ;COMPARE LOW ORDERS.
        BCC     DVARTS          ;[X,A] .LE. [GRBTOP].
DVAR3   STX     GRBTOP
        STA     LOWTR+1
        LDA     INDEX1
        LDX     INDEX1+1
        STA     GRBPNT
        STX     DEFPNT+1
        LDA     FOUR6
        STA     SIZE
DVARTS  LDA     FOUR6
        CLC
        ADC     INDEX1
        STA     INDEX1
        BCC     GRBRTS
        INC     INDEX1+1
GRBRTS  LDX     INDEX1+1
        LDY     #$00
        RTS                     ;DONE.
GRBRTS1 LDX     DEFPNT+1
        BEQ     GRBRTS          ;ALL DONE.
        LDA     SIZE
        AND     #$04            ;LEAVES C OFF.
        LSR     A
        TAY
        STA     SIZE
        LDA     (GRBPNT),Y
        ADC     LOWTR
        STA     HIGHTR
        LDA     LOWTR+1
        ADC     #$00
        STA     HIGHTR+1
        LDA     FRETOP
        LDX     FRETOP+1
        STA     HIGHDS          ;WHERE IT ALL GOES.
        STX     HIGHDS+1
        JSR     BLTUC
        LDY     SIZE
        INY
        LDA     HIGHDS          ;GET POSITION OF START OF RESULT.
        STA     (GRBPNT),Y
        TAX
        INC     HIGHDS+1
        LDA     HIGHDS+1
        INY
        STA     (GRBPNT),Y      ;CHANGE ADDR OF STRING IN VAR.
        JMP     GARBA1          ;GO TO FNDVAR WITH SOMETHING FOR
CAT     LDA     FACLO           ;PSH HIGH ORDER ONTO STACK.
        PHA
        LDA     FACMO           ;AND THE LOW.
        PHA
        JSR     EVAL            ;CAN COME BACK HERE SINCE
        JSR     CHKSTR          ;RESULT MUST BE STRING.
        PLA
        STA     STRNG1          ;GET HIGH ORDER OF OLD DESC.
        PLA
        STA     FACOV
        LDY     #$00
        LDA     (STRNG1),Y      ;GET LENGTH OF OLD STRING.
        CLC
        ADC     (FACMO),Y
        BCC     SIZEOK          ;RESULT IS LESS THAN 256.
        LDX     #ERRLS          ;ERROR "LONG STRING".
        JMP     ERROR
SIZEOK  JSR     STRINI          ;INITIALIZE STRING.
        JSR     MOVINS          ;MOVE IT.
        LDA     DSCPNT          ;GET POINTER TO SECOND.
        LDY     DSCPNT+1
        JSR     FRETMP          ;FREE IT.
        JSR     MOVDO
        LDA     STRNG1
        LDY     FACOV
        JSR     FRETMP
        JSR     PUTNEW
        JMP     TSTOP           ;"CAT" REENTERS FORM EVAL AT TSTOP.
MOVINS  LDY     #$00            ;GET ADDR OF STRING.
        LDA     (STRNG1),Y
        PHA
        INY
        LDA     (STRNG1),Y
        TAX
        INY
        LDA     (STRNG1),Y
        TAY
        PLA
MOVSTR  STX     INDEX
        STY     INDEX1+1
MOVDO   TAY
        BEQ     MVDONE
        PHA
MOVLP   DEY
        LDA     (INDEX),Y
        STA     (FRESPC),Y
QMOVE   TYA
        BNE     MOVLP
        PLA
MVDONE  CLC
        ADC     FRESPC
        STA     FRESPC
        BCC     MVSTRT
        INC     FRESPC+1
MVSTRT  RTS
FRESTR  JSR     CHKSTR          ;MAKE SURE ITS A STRING.
FREFAC  LDA     FACMO           ;FREE UP STR PNT'D TO BY FAC.
        LDY     FACLO
FRETMP  STA     INDEX           ;GET LENGTH FOR LATER.
        STY     INDEX1+1
        JSR     FRETMS          ;FREE UP THE TEMPORARY DESC.
        PHP                     ;SAVE CODES.
        LDY     #$00            ;PREP TO GET STUFF.
        LDA     (INDEX),Y       ;GET COUNT AND
        PHA                     ;SAVE IT.
        INY
        LDA     (INDEX),Y
        TAX                     ;SAVE LOW ORDER.
        INY
        LDA     (INDEX),Y
        TAY                     ;SAVE HIGH ORDER.
        PLA
        PLP                     ;RETURN STATUS.
        BNE     FRETRT
        CPY     FRETOP+1        ;STRING IS LAST ONE IN?
        BNE     FRETRT
        CPX     FRETOP
        BNE     FRETRT
        PHA
        CLC
        ADC     FRETOP
        STA     FRETOP
        BCC     FREPLA
        INC     FRETOP+1
FREPLA  PLA                     ;GET COUNT BACK.
FRETRT  STX     INDEX           ;SAVE FOR LATER USE.
        STY     INDEX1+1
        RTS
FRETMS  CPY     LASTPT+1        ;LAST ENTRY TO TEMP?
        BNE     FRERTS
        CMP     LASTPT
        BNE     FRERTS
        STA     TEMPPT
        SBC     #$03            ;POINT TO LAST ONE.
        STA     LASTPT          ;UPDATE TEMP PNTR.
        LDY     #$00            ;ALSO CLEARS ZFLG SO WE DO REST OF FRETMP.
FRERTS  RTS                     ;ALL DONE.
CHR     JSR     CONINT          ;GET INTEGER IN RANGE.
        TXA
        PHA
        LDA     #$01            ;ONE-CHARACTER STRING.
        JSR     STRSPA          ;GET SPACE FOR STRING.
        PLA
        LDY     #$00
        STA     (FACHO),Y
        PLA                     ;GET RID OF "CHKNUM" RETURN ADDR.
        PLA
RLZRET  JMP     PUTNEW          ;SETUP FAC TO POINT TO DESC.
LEFT    JSR     PREAM           ;TEST PARAMETERS.
        CMP     (DSCPNT),Y
        TYA
RLEFT   BCC     RLEFT1
        LDA     (DSCPNT),Y
        TAX                     ;PUT LENGTH INTO X.
        TYA                     ;ZERO A, THE OFFSET.
RLEFT1  PHA                     ;SAVE OFFSET.
RLEFT2  TXA
RLEFT3  PHA                     ;SAVE LENGTH.
        JSR     STRSPA          ;GET SPACE.
        LDA     DSCPNT
        LDY     DSCPNT+1
        JSR     FRETMP
        PLA
        TAY
        PLA
        CLC
        ADC     INDEX           ;COMPUTE WHERE TO COPY.
        STA     INDEX
        BCC     PULMOR
        INC     INDEX1+1
PULMOR  TYA
        JSR     MOVDO           ;GO MOVE IT.
        JMP     PUTNEW
RIGHT   JSR     PREAM
        CLC                     ;[LENGTH DES'D]-[LENGTH]-1.
        SBC     (DSCPNT),Y
        EOR     #$FF            ;NEGATE.
        JMP     RLEFT
MID     LDA     #$FF            ;DEFAULT.
        STA     FACLO           ;SAVE FOR LATER COMPARE.
        JSR     CHRGOT          ;GET CURRENT CHARACTER.
        CMP     #$29            ;IS IT A RIGHT PAREN )?
        BEQ     MID2            ;NO THIRD PARAM.
        JSR     CHKCOM          ;MUST HAVE COMMA.
        JSR     GETBYT          ;GET THE LENGTH INTO "FACLO".
MID2    JSR     PREAM           ;CHECK IT OUT.
        DEX                     ;COMPUTE OFFSET.
        TXA
        PHA                     ;PRSERVE AWHILE.
        CLC
        LDX     #$00
        SBC     (DSCPNT),Y      ;GET LENGTH OF WHAT'S LEFT.
        BCS     RLEFT2          ;GIVE NULL STRING.
        EOR     #$FF            ;IN SUB C WAS 0 SO JUST COMPLEMENT.
        CMP     FACLO           ;GREATER THAN WHAT'S DESIRED?
        BCC     RLEFT3          ;NO, COPY THAT MUCH.
        LDA     FACLO           ;GET LENGTH OF WHAT'S DESIRED.
        BCS     RLEFT3          ;COPY IT.
PREAM   JSR     CHKCLS          ;PARAM LIST SHOULD END.
        PLA                     ;GET THE RETURN ADDRESS INTO
        TAY                     ;[JMPER+1,Y]
        PLA
        STA     SIZE
        PLA                     ;GET RID OF FINGO'S JSR RET ADDR.
        PLA
        PLA                     ;GET LENGTH.
        TAX
        PLA
        STA     DSCPNT
        PLA
        STA     DSCPNT+1
        LDA     SIZE
        PHA
        TYA
        PHA
        LDY     #$00
        TXA
        NOP
        NOP
        RTS
LEN     JSR     LEN1
        JMP     SNGFLT
LEN1    JSR     FRESTR          ;FREE UP STRING.
        LDX     #$00
        STX     VALTYP          ;FORCE NUMERIC.
        TAY                     ;SET CODES ON LENGTH.
        RTS                     ;DONE.
ASC     JSR     LEN1
        BEQ     GOFUC           ;NULL STRING, BAD ARG.
        LDY     #$00
        LDA     (INDEX1),Y      ;GET CHARACTER.
        TAY
        JMP     SNGFLT
GOFUC   JMP     FCERR           ;YES.
GTBYTC  JSR     CHRGET
GETBYT  JSR     FRMNUM          ;READ FORMULA INTO FAC.
CONINT  JSR     POSINT          ;CONVERT THE FAC TO A SINGLE BYTE INT.
        LDX     FACMO
        BNE     GOFUC           ;RESULT MUST BE .LE. 255.
        LDX     FACLO
CHRGO2  JMP     CHRGOT          ;SET CONDITION CODES ON TERMINATOR.
VAL     JSR     LEN1            ;DO SETUP. SET RESULT=NUMERIC.
        BNE     VAL1            ;ZERO THE FAC ON A NULL STRING
        JMP     ZEROFC
VAL1    LDX     TXTPTR
        LDY     TXTPTR+1
        STX     STRNG2          ;SAVE FOR LATER.
        STY     FBUFPT+1
        LDX     INDEX1
        STX     TXTPTR
        CLC
        ADC     INDEX1
        STA     INDEX2
        LDX     INDEX1+1
        STX     TXTPTR+1
        BCC     VAL2            ;NO CARRY, NO INC.
        INX
VAL2    STX     INDEX2+1
        LDY     #$00
        LDA     (INDEX2),Y      ;PRESERVE CHARACTER.
        PHA
        LDA     #$00            ;SET A TERMINATOR.
        STA     (INDEX2),Y
        JSR     CHRGOT          ;GET CHARACTER PNT'D TO AND SET FLAGS.
        JSR     FIN
        PLA                     ;GET PRES'D CHARACTER.
        LDY     #$00
        STA     (INDEX2),Y      ;STUFF IT BACK.
ST2TXT  LDX     STRNG2
        LDY     FBUFPT+1
        STX     TXTPTR
        STY     TXTPTR+1
VALRTS  RTS                     ;ALL DONE WITH STRINGS.
GETNUM  JSR     FRMNUM          ;GET ADDRESS.
        JSR     GETADR          ;GET THAT LOCATION.
COMBYT  JSR     CHKCOM          ;CHECK FOR A COMMA.
        JMP     GETBYT          ;GET SOMETHING TO STORE AND RETURN.
GETADR  LDA     FACEXP
        CMP     #$91
        BCS     GOFUC           ;FUNCTION CALL ERROR.
GETADR1 JSR     QINT            ;INTEGERIZE IT.
        LDA     FACMO
        LDY     FACLO
        STY     POKER
        STA     LINNUM+1
        RTS                     ;IT'S DONE !.
PEEK    LDA     POKER
        PHA
        LDA     LINNUM+1
        PHA
        JSR     GETADR
        LDY     #$00
GETCON  LDA     (POKER),Y       ;GET THAT BYTE.
        TAY
DOSGFL  PLA
        STA     LINNUM+1
        PLA
        STA     POKER
        JMP     SNGFLT          ;FLOAT IT.
POKE    JSR     GETNUM
        TXA
        LDY     #$00
        STA     (POKER),Y       ;STORE VALUE AWAY.
        RTS                     ;SCANNED  EVERYTHING.
;
;WAIT n: a delay of about n milliseconds (?)
;
FNWAIT  JSR     FRMNUM
        LDA     FACEXP
        JSR     GETADR1         ;LINNUM := n (*)
FNWAIT1 LDA     #$2E            ;INNER LOOP (*)
        STA     FORPNT
FNWAIT2 DEC     FORPNT
        BNE     FNWAIT2
        DEC     LINNUM+1        ;COUNT LINNUM DOWN (*)
        BNE     FNWAIT1
        DEC     LINNUM
        BNE     FNWAIT1
        RTS
        .BYTE   $F0,$F8         ;BEQ $3797  UNUSED
ZERRTS  RTS                     ;GOT A NONZERO.
FADDH   LDA     #FHALF&$FF      ;ENTRY TO ADD 1/2.
        LDY     #FHALF/256
        JMP     FADD            ;UNPACK AND GO ADD IT.
FSUB    JSR     CONUPK          ;UNPACK ARGUMENT INTO ARG.
FSUBT   LDA     FACSGN
        EOR     #$FF            ;COMPLEMENT IT.
        STA     FACSGN
        EOR     ARGSGN          ;COMPLEMENT ARISGN.
        STA     ARISGN
        LDA     FACEXP          ;SET CODES ON FACEXP.
        JMP     FADDT           ;[Y]=ARGEXP..
FADD5   JSR     SHIFTR          ;DO A LONG SHIFT.
        BCC     FADD4           ;CONTINUE WITH ADDITION.
FADD    JSR     CONUPK
FADDT   BNE     FADDT1          ;IF FAC=0, RESULT IS IN ARG.
        JMP     MOVFA
FADDT1  LDX     FACOV
        STX     OLDOV
        LDX     #ARGEXP         ;DEFAULT IS SHIFT ARGUMENT.
        LDA     ARGEXP          ;IF ARG=0, FAC IS RESULT.
FADDC   TAY                     ;ALSO COPY ACCA INTO ACCY.
        BEQ     ZERRTS          ;RETURN.
        SEC
        SBC     FACEXP
        BEQ     FADD4           ;NO SHIFTING.
        BCC     FADDA           ;BR IF ARGEXP.LT.FACEXP.
        STY     FACEXP          ;RESULTING EXPONENT.
        LDY     ARGSGN          ;SINCE ARG IS BIGGER, IT'S
        STY     FACSGN          ;SIGN IS SIGN OF RESULT.
        EOR     #$FF            ;SHIFT A NEGATIVE NUMBER OF PLACES.
        ADC     #$00            ;COMPLETE NEGATION. W/ C=1.
        LDY     #$00            ;ZERO OLDOV.
        STY     OLDOV
        LDX     #FAC            ;SHIFT THE FAC INSTEAD.
        BNE     FADD1
FADDA   LDY     #$00
        STY     FACOV
FADD1   CMP     #$F9            ;FOR SPEED AND NECESSITY.  GETS
        BMI     FADD5           ;SHIFT BIG.
        TAY
        LDA     FACOV           ;SET FACOV.
        LSR     START+1,X
        JSR     ROLSHF          ;DO THE ROLLING.
FADD4   BIT     ARISGN          ;GET RESULTING SIGN.
        BPL     FADD2           ;IF POSITIVE, ADD.
FADD3   LDY     #FACEXP
        CPX     #ARGEXP         ;FAC IS BIGGER.
        BEQ     SUBIT
        LDY     #ARGEXP         ;ARG IS BIGGER.
SUBIT   SEC
        EOR     #$FF
        ADC     OLDOV
        STA     FACOV
        LDA     RDYJSR+1,Y
        SBC     RDYJSR+1,X
        STA     FACLO
        LDA     RDYJSR,Y
        SBC     RDYJSR,X
        STA     FACMO
        LDA     START+2,Y
        SBC     START+2,X
        STA     FACMOH
        LDA     START+1,Y
        SBC     START+1,X
        STA     FACHO
FADFLT  BCS     NORMAL          ;HERE IF SIGNS DIFFER. IF CARRY,
        JSR     NEGFAC          ;NEGATE [FAC].
NORMAL  LDY     #$00
        TYA
        CLC
NORM3   LDX     FACHO
        BNE     NORM1
        LDX     FACMOH
        STX     FACHO
        LDX     FACMO
        STX     FACMOH
        LDX     FACLO
        STX     FACMO
        LDX     FACOV
        STX     FACLO
        STY     FACOV
        ADC     #$08
        CMP     #$20
        BNE     NORM3
ZEROFC  LDA     #$00            ;NOT NEED BY NORMAL BUT BY OTHERS.
ZEROF1  STA     FACEXP          ;NUMBER MUST BE ZERO.
ZEROML  STA     FACSGN          ;MAKE SIGN POSITIVE.
        RTS                     ;ALL DONE.
FADD2   ADC     OLDOV
        STA     FACOV
        LDA     FACLO
        ADC     ARGLO
        STA     FACLO
        LDA     FACMO
        ADC     ARGMO
        STA     FACMO
        LDA     FACMOH
        ADC     ARGMOH
        STA     FACMOH
        LDA     FACHO
        ADC     ARGHO
        STA     FACHO
        JMP     SQUEEZ          ;GO ROUND IF SIGNS SAME.
NORM2   ADC     #$01            ;DECREMENT SHIFT COUNT.
        ASL     FACOV           ;SHIFT ALL LEFT ONE BIT.
        ROL     FACLO
        ROL     FACMO
        ROL     FACMOH
        ROL     FACHO
NORM1   BPL     NORM2           ;IF MSB=0 SHIFT AGAIN.
        SEC
        SBC     FACEXP
        BCS     ZEROFC
        EOR     #$FF
        ADC     #$01            ;COMPLEMENT.
        STA     FACEXP
SQUEEZ  BCC     RNDRTS          ;BITS TO SHIFT?
RNDSHF  INC     FACEXP
        BEQ     OVERR
        ROR     FACHO
        ROR     FACMOH
        ROR     FACMO
        ROR     FACLO
        ROR     FACOV
RNDRTS  RTS                     ;ALL DONE ADDING.
NEGFAC  LDA     FACSGN          ;COMPLEMENT FAC	 ENTIRELY.
        EOR     #$FF
        STA     FACSGN
NEGFCH  LDA     FACHO           ;COMPLEMENT JUST THE NUMBER.
        EOR     #$FF
        STA     FACHO
        LDA     FACMOH
        EOR     #$FF
        STA     FACMOH
        LDA     FACMO
        EOR     #$FF
        STA     FACMO
        LDA     FACLO
        EOR     #$FF
        STA     FACLO
        LDA     FACOV
        EOR     #$FF
        STA     FACOV
        INC     FACOV
        BNE     INCFRT
INCFAC  INC     FACLO
        BNE     INCFRT
        INC     FACMO
        BNE     INCFRT          ;IF NO CARRY, RETURN.
        INC     FACMOH
        BNE     INCFRT
        INC     FACHO           ;CARRY INCREMENT.
INCFRT  RTS
OVERR   LDX     #ERROV
        JMP     ERROR           ;TELL USER.
MULSHF  LDX     #$61            ;ENTRY POINT FOR MULTIPLIER.
SHFTR2  LDY     RDYJSR+1,X
        STY     FACOV
        LDY     RDYJSR,X
        STY     RDYJSR+1,X
        LDY     START+2,X
        STY     RDYJSR,X
        LDY     START+1,X
        STY     START+2,X
        LDY     BITS
        STY     START+1,X
SHIFTR  ADC     #$08
        BMI     SHFTR2
        BEQ     SHFTR2
        SBC     #$08            ;C CAN BE EITHER 1,0 AND IT WORKS.
        TAY
        LDA     FACOV
        BCS     SHFTRT          ;EQUIV TO BEQ HERE.
SHFTR3  ASL     START+1,X
        BCC     SHFTR4
        INC     START+1,X
SHFTR4  ROR     START+1,X
        ROR     START+1,X
ROLSHF  ROR     START+2,X
        ROR     RDYJSR,X
        ROR     RDYJSR+1,X
        ROR     A
SHFTR7  INY
        BNE     SHFTR3          ;$$$ ( MOST EXPENSIVE ! )
SHFTRT  CLC                     ;CLEAR OUTPUT OF FACOV.
        RTS
FONE    .BYTE   $81,$00,$00,$00,$00;1
LOGCN2  .BYTE   $03             ;3 = 4 COEFFICIENTS FOLLOW
        .BYTE   $7F,$5E,$56,$CB,$79;0.4342559419
        .BYTE   $80,$13,$9B,$0B,$64;0.5765845412
        .BYTE   $80,$76,$38,$93,$16;0.9618007592
        .BYTE   $82,$38,$AA,$3B,$20;2.885390073
SQRHLF  .BYTE   $80,$35,$04,$F3,$34;0.7071067812
SQRTWO  .BYTE   $81,$35,$04,$F3,$34;1.414213562
NEGHLF  .BYTE   $80,$80,$00,$00,$00;-0.5
LOG2    .BYTE   $80,$31,$72,$17,$F8;0.6931471806
LOG     JSR     SIGN            ;IS IT POSITIVE?
        BEQ     LOGERR
        BPL     LOG1
LOGERR  JMP     FCERR           ;CAN'T TOLERATE NEG OR ZERO.
LOG1    LDA     FACEXP          ;GET EXPONENT INTO ACCA.
        SBC     #$7F            ;REMOVE BIAS. (CARRY IS OFF)
        PHA                     ;SAVE AWHILE.
        LDA     #$80
        STA     FACEXP          ;RESULT IS FAC IN RANGE [0.5,1].
        LDA     #SQRHLF&$FF     ;GET POINTER TO SQR(0.5).
        LDY     #SQRHLF/256
        JSR     FADD            ;ADD TO FAC.
        LDA     #SQRTWO&$FF     ;GET SQR(2.).
        LDY     #SQRTWO/256
        JSR     FDIV
        LDA     #FONE&$FF
        LDY     #FONE/256
        JSR     FSUB
        LDA     #LOGCN2&$FF
        LDY     #LOGCN2/256
        JSR     POLYX           ;EVALUATE APPROXIMATION POLYNOMIAL.
        LDA     #NEGHLF&$FF     ;ADD IN LAST CONSTANT.
        LDY     #NEGHLF/256
        JSR     FADD
        PLA                     ;GET EXPONENT BACK.
        JSR     FINLOG          ;ADD IT IN.
MULLN2  LDA     #LOG2&$FF       ;MULTIPLY RESULT BY LOG(2.0).
        LDY     #LOG2/256
FMULT   JSR     CONUPK          ;UNPACK THE CONSTANT INTO ARG FOR USE.
FMULTT  BNE     FMULTT1         ;IF FAC=0, RETURN. FAC IS SET.
        JMP     MULTRT
FMULTT1 JSR     MULDIV          ;FIX UP THE EXPONENTS.
        LDA     #$00            ;TO CLEAR RESULT.
        STA     RESHO
        STA     RESMOH
        STA     RESMO
        STA     RESLO
        LDA     FACOV
        JSR     MLTPLY
        LDA     FACLO           ;MLTPLY ARG BY FACLO.
        JSR     MLTPLY
        LDA     FACMO           ;MLTPLY ARG BY FACMO.
        JSR     MLTPLY
        LDA     FACMOH
        JSR     MLTPLY
        LDA     FACHO           ;MLTPLY ARG BY FACHO.
        JSR     MLTPL1
        JMP     MOVFR           ;MOVE RESULT INTO FAC,
MLTPLY  BNE     MLTPL1          ;SHIFT RESULT RIGHT 1 BYTE.
        JMP     MULSHF
MLTPL1  LSR     A
        ORA     #$80
MLTPL2  TAY
        BCC     MLTPL3          ;IT MULT BIT=0, JUST SHIFT.
        CLC
        LDA     RESLO
        ADC     ARGLO
        STA     RESLO
        LDA     RESMO
        ADC     ARGMO
        STA     RESMO
        LDA     RESMOH
        ADC     ARGMOH
        STA     RESMOH
        LDA     RESHO
        ADC     ARGHO
        STA     RESHO
MLTPL3  ROR     RESHO
        ROR     RESMOH
        ROR     RESMO
        ROR     RESLO
        ROR     FACOV           ;SAVE FOR ROUNDING.
        TYA
        LSR     A               ;CLEAR MSB SO WE GET A CLOSER TO 0.
        BNE     MLTPL2          ;SLOW AS A TURTLE !
MULTRT  RTS
CONUPK  STA     INDEX1
        STY     INDEX1+1
        LDY     #$04
        LDA     (INDEX1),Y
        STA     ARGLO
        DEY
        LDA     (INDEX1),Y
        STA     ARGMO
        DEY
        LDA     (INDEX1),Y
        STA     ARGMOH
        DEY
        LDA     (INDEX1),Y
        STA     ARGSGN
        EOR     FACSGN
        STA     ARISGN
        LDA     ARGSGN
        ORA     #$80
        STA     ARGHO
        DEY
        LDA     (INDEX1),Y
        STA     ARGEXP
        LDA     FACEXP          ;SET CODES OF FACEXP.
        RTS
MULDIV  LDA     ARGEXP          ;EXP OF ARG=0?
MLDEXP  BEQ     ZEREMV          ;SO WE GET ZERO EXPONENT.
        CLC
        ADC     FACEXP          ;RESULT IS IN ACCA.
        BCC     TRYOFF          ;FIND [C] XOR [N].
        BMI     GOOVER          ;OVERFLOW IF BITS MATCH.
        CLC
        .BYTE   $2C             ;BIT $1410: SKIP THE NEXT 2 BYTES (*)
TRYOFF  BPL     ZEREMV          ;UNDERFLOW.
        ADC     #$80            ;ADD BIAS.
        STA     FACEXP
        BNE     TRYOFF1         ;ZERO THE REST OF IT.
        JMP     ZEROML
TRYOFF1 LDA     ARISGN
        STA     FACSGN          ;ARISGN IS RESULT'S SIGN.
        RTS                     ;DONE.
MLDVEX  LDA     FACSGN          ;GET SIGN.
        EOR     #$FF            ;COMPLEMENT IT.
        BMI     GOOVER
ZEREMV  PLA                     ;GET ADDR OFF STACK.
        PLA
        JMP     ZEROFC          ;UNDERFLOW.
GOOVER  JMP     OVERR           ;OVERFLOW.
MUL10   JSR     MOVAF           ;COPY FAC INTO ARG.
        TAX
        BEQ     MUL10R          ;IF [FAC]=0, GOT ANSWER.
        CLC
        ADC     #$02            ;AUGMENT EXP BY 2.
        BCS     GOOVER          ;OVERFLOW.
FINML6  LDX     #$00
        STX     ARISGN          ;SIGNS ARE SAME.
        JSR     FADDC           ;ADD TOGETHER.
        INC     FACEXP          ;MULTIPLY BY TWO.
        BEQ     GOOVER          ;OVERFLOW.
MUL10R  RTS
TENZC   .BYTE   $84,$20,$00,$00,$00;10
DIV10   JSR     MOVAF           ;MOVE FAC TO ARG.
        LDA     #TENZC&$FF      ;POINT TO CONSTANT OF 10.0
        LDY     #TENZC/256
        LDX     #$00            ;SIGNS ARE BOTH POSITIVE.
FDIVF   STX     ARISGN
        JSR     MOVFM           ;PUT IT INTO FAC.
        JMP     FDIVT           ;SKIP OVER NEXT TWO BYTES.
FDIV    JSR     CONUPK          ;UNPACK CONSTANT.
FDIVT   BEQ     DV0ERR          ;CAN'T DIVIDE BY ZERO !
        JSR     ROUND           ;TAKE FACOV INTO ACCT IN FAC.
        LDA     #$00            ;NEGATE FACEXP.
        SEC
        SBC     FACEXP
        STA     FACEXP
        JSR     MULDIV          ;FIX UP EXPONENTS.
        INC     FACEXP          ;SCALE IT RIGHT.
        BEQ     GOOVER          ;OVERFLOW.
        LDX     #$FC            ;SETUP PROCEDURE.
        LDA     #$01
FDIVT1  LDY     ARGHO           ;SEE WHAT RELATION HOLDS.
        CPY     FACHO
        BNE     SAVQUO          ;[C]=0,1. N(C=0)=0.
        LDY     ARGMOH
        CPY     FACMOH
        BNE     SAVQUO
        LDY     ARGMO
        CPY     FACMO
        BNE     SAVQUO
        LDY     ARGLO
        CPY     FACLO
SAVQUO  PHP
        ROL     A               ;SAVE RESULT.
        BCC     QSHFT           ;IF NOT DONE, CONTINUE.
        INX
        STA     RESLO,X
        BEQ     LD100
        BPL     LD1             ;NOTE THIS REQ 1 MO RAM THEN NECESS.
        LDA     #$01
QSHFT   PLP                     ;RETURN CONDITION CODES.
        BCS     DIVSUB          ;FAC .LE. ARG.
SHFARG  ASL     ARGLO           ;SHIFT ARG ONE PLACE LEFT.
        ROL     ARGMO
        ROL     ARGMOH
        ROL     ARGHO
        BCS     SAVQUO          ;SAVE A RESULT OF ONE FOR THIS POSITION
        BMI     FDIVT1          ;IF MSB ON, GO DECIDE WHETHER TO SUB.
        BPL     SAVQUO
DIVSUB  TAY                     ;NOTICE C MUST BE ON HERE.
        LDA     ARGLO
        SBC     FACLO
        STA     ARGLO
        LDA     ARGMO
        SBC     FACMO
        STA     ARGMO
        LDA     ARGMOH
        SBC     FACMOH
        STA     ARGMOH
        LDA     ARGHO
        SBC     FACHO
        STA     ARGHO
        TYA
        JMP     SHFARG
LD100   LDA     #$40            ;ONLY WANT TWO MORE BITS.
        BNE     QSHFT           ;ALWAYS BRANCHES.
LD1     ASL     A
        ASL     A
        ASL     A
        ASL     A
        ASL     A
        ASL     A
        STA     FACOV
        PLP                     ;TO GET GARBAGE OFF STACK.
        JMP     MOVFR           ;MOVE RESULT INTO FAC, THEN
DV0ERR  LDX     #ERRDV0
        JMP     ERROR
MOVFR   LDA     RESHO
        STA     FACHO
        LDA     RESMOH
        STA     FACMOH
        LDA     RESMO
        STA     FACMO
        LDA     RESLO           ;MOVE LO AND SGN.
        STA     FACLO
        JMP     NORMAL          ;ALL DONE.
MOVFM   STA     INDEX1
        STY     INDEX1+1
        LDY     #$04
        LDA     (INDEX1),Y
        STA     FACLO
        DEY
        LDA     (INDEX1),Y
        STA     FACMO
        DEY
        LDA     (INDEX1),Y
        STA     FACMOH
        DEY
        LDA     (INDEX1),Y
        STA     FACSGN
        ORA     #$80
        STA     FACHO
        DEY
        LDA     (INDEX1),Y
        STA     FACEXP          ;LEAVE SWITCHES SET ON EXP.
        STY     FACOV
        RTS
MOV2F   LDX     #TEMPF2
        .BYTE   $2C             ;BIT $93A2: SKIP THE NEXT 2 BYTES (*)
MOV1F   LDX     #TEMPF1
MOVML   LDY     #$00
        BEQ     MOVMF           ;ALWAYS BRANCHES.
MOVVF   LDX     FORPNT
        LDY     FORPNT+1
MOVMF   JSR     ROUND
        STX     INDEX1
        STY     INDEX1+1
        LDY     #$04
        LDA     FACLO
        STA     (INDEX),Y
        DEY
        LDA     FACMO
        STA     (INDEX),Y
        DEY
        LDA     FACMOH
        STA     (INDEX),Y
        DEY
        LDA     FACSGN          ;INCLUDE SIGN IN HO.
        ORA     #$7F
        AND     FACHO
        STA     (INDEX),Y
        DEY
        LDA     FACEXP
        STA     (INDEX),Y
        STY     FACOV           ;ZERO IT SINCE ROUNDED.
        RTS                     ;[Y]=0.
MOVFA   LDA     ARGSGN
MOVFA1  STA     FACSGN
        LDX     #$05
MOVFAL  LDA     BITS,X
        STA     LOWTR+1,X
        DEX
        BNE     MOVFAL
        STX     FACOV
        RTS
MOVAF   JSR     ROUND
MOVEF   LDX     #$06
MOVAFL  LDA     LOWTR+1,X
        STA     BITS,X
        DEX
        BNE     MOVAFL
        STX     FACOV           ;ZERO IT SINCE ROUNDED.
MOVRTS  RTS
ROUND   LDA     FACEXP          ;ZERO?
        BEQ     MOVRTS          ;YES. DONE ROUNDING.
        ASL     FACOV           ;ROUND?
        BCC     MOVRTS          ;NO. MSB OFF.
INCRND  JSR     INCFAC          ;YES, ADD ONE TO LSB(FAC).
        BNE     MOVRTS          ;NO CARRY MEANS DONE.
        JMP     RNDSHF          ;SQUEEZ MSB IN AND RTS.
SIGN    LDA     FACEXP
        BEQ     SIGNRT          ;IF NUMBER IS ZERO, SO IS RESULT.
FCSIGN  LDA     FACSGN
FCOMPS  ROL     A
        LDA     #$FF            ;ASSUME NEGATIVE.
        BCS     SIGNRT
        LDA     #$01            ;GET +1.
SIGNRT  RTS
SGN     JSR     SIGN
FLOAT   STA     FACHO           ;PUT [ACCA] IN HIGH ORDER.
        LDA     #$00
        STA     FACMOH
        LDX     #$88            ;GET THE EXPONENT.
FLOATS  LDA     FACHO
        EOR     #$FF
        ROL     A               ;GET COMP OF SIGN IN CARRY.
FLOATC  LDA     #$00            ;ZERO [ACCA] BUT NOT CARRY.
        STA     FACLO
        STA     FACMO
FLOATB  STX     FACEXP
        STA     FACOV
        STA     FACSGN
        JMP     FADFLT
ABS     LSR     FACSGN
        RTS
FCOMP   STA     INDEX2
FCOMPN  STY     INDEX2+1
        LDY     #$00
        LDA     (INDEX2),Y      ;HAS ARGEXP.
        INY                     ;BUMP PNTR UP.
        TAX                     ;SAVE A IN X AND RESET CODES.
        BEQ     SIGN
        LDA     (INDEX2),Y
        EOR     FACSGN          ;SIGNS THE SAME.
        BMI     FCSIGN          ;SIGNS DIFFER SO RESULT IS
FOUTCP  CPX     FACEXP
        BNE     FCOMPC
        LDA     (INDEX2),Y
        ORA     #$80
        CMP     FACHO
        BNE     FCOMPC
        INY
        LDA     (INDEX2),Y
        CMP     FACMOH
        BNE     FCOMPC
        INY
        LDA     (INDEX2),Y
        CMP     FACMO
        BNE     FCOMPC
        INY
        LDA     #$7F
        CMP     FACOV
        LDA     (INDEX2),Y
        SBC     FACLO           ;GET ZERO IF EQUAL.
        BEQ     QINTRT
FCOMPC  LDA     FACSGN
        BCC     FCOMPD
        EOR     #$FF
FCOMPD  JMP     FCOMPS          ;A PART OF SIGN SETS ACCA UP.
QINT    LDA     FACEXP
        BEQ     INT1            ;IF ZERO, GOT IT.
        SEC
        SBC     #$A0            ;GET NUMBER OF PLACES TO SHIFT.
        BIT     FACSGN
        BPL     QISHFT
        TAX
        LDA     #$FF
        STA     BITS            ;PUT 377 IN WHEN SHFTR SHIFTS BYTES.
        JSR     NEGFCH          ;TRULY NEGATE QUANTITY IN FAC.
        TXA
QISHFT  LDX     #FAC
        CMP     #$F9
        BPL     QINT1           ;IF NUMBER OF PLACES .GE. 7
        JSR     SHIFTR          ;START SHIFTING BYTES, THEN BITS.
        STY     BITS            ;ZERO BITS SINCE ADDER WANTS ZERO.
QINTRT  RTS
QINT1   TAY                     ;PUT COUNT IN COUNTER.
        LDA     FACSGN
        AND     #$80            ;GET SIGN BIT.
        LSR     FACHO           ;SAVE FIRST SHIFTED BYTE.
        ORA     FACHO
        STA     FACHO
        JSR     ROLSHF          ;SHIFT THE REST.
        STY     BITS            ;ZERO [BITS].
        RTS
INT     LDA     FACEXP
        CMP     #$A0
        BCS     INTRTS          ;FORGET IT.
        JSR     QINT
        STY     FACOV           ;CLR OVERFLOW BYTE.
        LDA     FACSGN
        STY     FACSGN          ;MAKE FAC LOOK POSITIVE.
        EOR     #$80            ;GET COMPLEMENT OF SIGN IN CARRY.
        ROL     A
        LDA     #$A0
        STA     FACEXP
        LDA     FACLO
        STA     INTEGR
        JMP     FADFLT
INT1    STA     FACHO           ;MAKE IT REALLY ZERO.
CLRFAC  STA     FACMOH
        STA     FACMO
        STA     FACLO
        TAY
INTRTS  RTS
FIN     LDY     #$00            ;ZERO FACSGN&SGNFLG.
        LDX     #$0A            ;ZERO EXP AND HO (AND MOH).
FINZLP  STY     DECCNT,X        ;ZERO MO AND LO.
        DEX                     ;ZERO TENEXP AND EXPSGN
        BPL     FINZLP          ;ZERO DECCNT, DPTFLG.
        BCC     FINDGQ          ;FLAGS STILL SET FROM CHRGET.
        CMP     #'-'            ;A NEGATIVE SIGN?
        BNE     QPLUS           ;NO, TRY PLUS SIGN.
        STX     SGNFLG          ;IT'S NEGATIVE. (X=377).
        BEQ     FINC            ;ALWAYS BRANCHES.
QPLUS   CMP     #'+'            ;PLUS SIGN?
        BNE     FIN1            ;YES, SKIP IT.
FINC    JSR     CHRGET
FINDGQ  BCC     FINDIG
FIN1    CMP     #'.'            ;THE DP?
        BEQ     FINDP           ;NO KIDDING.
        CMP     #'E'            ;EXPONENT FOLLOWS.
        BNE     FINE            ;NO.
        JSR     CHRGET          ;YES. GET ANOTHER.
        BCC     FNEDG1          ;IT IS A DIGIT. (EASIER THAN
        CMP     #MINUTK         ;MINUS?
        BEQ     FINEC1          ;NEGATE.
        CMP     #'-'            ;MINUS SIGN?
        BEQ     FINEC1
        CMP     #PLUSTK         ;PLUS?
        BEQ     FINEC
        CMP     #'+'            ;PLUS SIGN?
        BEQ     FINEC
        BNE     FINEC2
FINEC1  ROR     EXPSGN          ;TURN IT ON.
FINEC   JSR     CHRGET          ;GET ANOTHER.
FNEDG1  BCC     FINEDG          ;IT IS A DIGIT.
FINEC2  BIT     EXPSGN
        BPL     FINE
        LDA     #$00
        SEC
        SBC     TENEXP
        JMP     FINE1
FINDP   ROR     DPTFLG
        BIT     DPTFLG
        BVC     FINC
FINE    LDA     TENEXP
FINE1   SEC
        SBC     DECCNT          ;GET NUMBER OF PLACES TO SHIFT.
        STA     TENEXP
        BEQ     FINQNG          ;NEGATE?
        BPL     FINMUL          ;POSITIVE SO MULTIPLY.
FINDIV  JSR     DIV10
        INC     TENEXP          ;DONE?
        BNE     FINDIV          ;NO.
        BEQ     FINQNG          ;YES.
FINMUL  JSR     MUL10
        DEC     TENEXP          ;DONE?
        BNE     FINMUL          ;NO
FINQNG  LDA     SGNFLG
        BMI     NEGXQS          ;IF POSITIVE, RETURN.
        RTS
NEGXQS  JMP     NEGOP           ;OTHERWISE, NEGATE AND RETURN.
FINDIG  PHA
        BIT     DPTFLG
        BPL     FINDG1
        INC     DECCNT
FINDG1  JSR     MUL10
        PLA                     ;GET IT BACK.
        SEC
        SBC     #'0'
        JSR     FINLOG          ;ADD IT IN.
        JMP     FINC
FINLOG  PHA
        JSR     MOVAF           ;SAVE FAC FOR LATER.
        PLA
        JSR     FLOAT           ;FLOAT THE VALUE IN ACCA.
        LDA     ARGSGN
        EOR     FACSGN
        STA     ARISGN          ;RESULTANT SIGN.
        LDX     FACEXP          ;SET SIGNS ON THING TO ADD.
        JMP     FADDT           ;ADD TOGETHER AND RETURN.
FINEDG  LDA     TENEXP          ;GET EXP SO FAR.
        CMP     #$0A            ;WILL RESULT BE .GE. 100?
        BCC     MLEX10
        LDA     #$64            ;GET 100.
        BIT     EXPSGN
        BMI     MLEXMI          ;IF NEG EXP, NO CHK FOR OVERR.
        JMP     OVERR
MLEX10  ASL     A               ;MULT BY 2 TWICE
        ASL     A
        CLC                     ;POSSIBLE SHIFT OUT OF HIGH.
        ADC     TENEXP          ;LIKE MULTIPLYING BY FIVE.
        ASL     A               ;AND NOW BY TEN.
        CLC
        LDY     #$00
        ADC     (TXTPTR),Y
        SEC
        SBC     #'0'
MLEXMI  STA     TENEXP          ;SAVE RESULT.
        JMP     FINEC
NZ0999  .BYTE   $9B,$3E,$BC,$1F,$FD;99999999.91
NZ9999  .BYTE   $9E,$6E,$6B,$27,$FD;999999999.2
NZMIL   .BYTE   $9E,$6E,$6B,$28,$00;1000000000
INPRT   LDA     #INTXT&$FF
        LDY     #INTXT/256
        JSR     STROU2
        LDA     CURLIN+1
        LDX     CURLIN
LINPRT  STA     FACHO
        STX     FACMOH
        LDX     #$90            ;EXPONENT OF 16.
        SEC                     ;NUMBER IS POSITIVE.
        JSR     FLOATC
        JSR     FOUT
STROU2  JMP     STROUT          ;PRINT AND RETURN.
FOUT    LDY     #$01
FOUTC   LDA     #$2D            ;PRINT SPACE IF POSITIVE.
        DEY
        BIT     FACSGN
        BPL     FOUT10
        INY
FOUT1   STA     LOFBUF,Y
FOUT10  STA     FACSGN          ;MAKE FAC POS FOR QINT.
        STY     FBUFPT          ;SAVE FOR LATER.
        INY
        LDA     #'0'            ;GET ZERO TO TYPE IF FAC=0.
        LDX     FACEXP
        BNE     FOUT13
        JMP     FOUT19
FOUT13  LDA     #$00
        CPX     #$80            ;IS NUMBER .LT. 1.0 ?
        BEQ     FOUT37          ;NO.
        BCS     FOUT7
FOUT37  LDA     #NZMIL&$FF      ;MULTIPLY BY 10^6.
        LDY     #NZMIL/256
        JSR     FMULT
        LDA     #$F7
FOUT7   STA     DECCNT          ;SAVE COUNT OR ZERO IT.
FOUT4   LDA     #NZ9999&$FF
        LDY     #NZ9999/256
        JSR     FCOMP           ;IS NUMBER .GT. 999999.499 ?
        BEQ     BIGGES
        BPL     FOUT9           ;YES. MAKE IT SMALLER.
FOUT3   LDA     #NZ0999&$FF
        LDY     #NZ0999/256
        JSR     FCOMP           ;IS NUMBER .GT. 99999.9499 ?
        BEQ     FOUT38
        BPL     FOUT5           ;YES. DONE MULTIPLYING.
FOUT38  JSR     MUL10           ;MAKE IT BIGGER.
        DEC     DECCNT
        BNE     FOUT3           ;SEE IF THAT DOES IT.
FOUT9   JSR     DIV10           ;MAKE IT SMALLER.
        INC     DECCNT
        BNE     FOUT4           ;SEE IF THAT DOES IT.
FOUT5   JSR     FADDH           ;ADD A HALF TO ROUND UP.
BIGGES  JSR     QINT
        LDX     #$01            ;DECIMAL POINT COUNT.
        LDA     DECCNT
        CLC
        ADC     #$0A            ;SHOULD NUMBER BE PRINTED IN E NOTATION?
        BMI     FOUTPI          ;YES.
        CMP     #$0B            ;IS IT .GT. 999999 (999999999)?
        BCS     FOUT6           ;YES. USE E NOTATION.
        ADC     #$FF            ;NUMBER OF PLACES BEFORE DECIMAL POINT.
        TAX                     ;PUT INTO ACCX.
        LDA     #$02            ;NO E NOTATION.
FOUTPI  SEC
FOUT6   SBC     #$02            ;EFFECTIVELY ADD 5 TO ORIG EXP.
        STA     TENEXP          ;THAT IS THE EXPONENT TO PRINT.
        STX     DECCNT          ;NUMBER OF DECIMAL PLACES.
        TXA
        BEQ     FOUT39
        BPL     FOUT8           ;SOME PLACES BEFORE DEC PNT.
FOUT39  LDY     FBUFPT          ;GET POINTER TO OUTPUT.
        LDA     #'.'            ;PUT IN "."
        INY
        STA     LOFBUF,Y
        TXA
        BEQ     FOUT16
        LDA     #'0'            ;GET THE ENSUING ZERO.
        INY
        STA     LOFBUF,Y
FOUT16  STY     FBUFPT          ;SAVE FOR LATER.
FOUT8   LDY     #$00
FOUTIM  LDX     #$80            ;FIRST PASS THRU, ACCX HAS MSB SET.
FOUT2   LDA     FACLO
        CLC
        ADC     FOUTBL+3,Y
        STA     FACLO
        LDA     FACMO
        ADC     FOUTBL+2,Y
        STA     FACMO
        LDA     FACMOH
        ADC     FOUTBL+1,Y
        STA     FACMOH
        LDA     FACHO
        ADC     FOUTBL,Y
        STA     FACHO
        INX                     ;IT WAS DONE YET ANOTHER TIME.
        BCS     FOUT41
        BPL     FOUT2
        BMI     FOUT40
FOUT41  BMI     FOUT2
FOUT40  TXA
        BCC     FOUTYP          ;CAN USE ACCA AS IS.
        EOR     #$FF            ;FIND 11.-[A].
        ADC     #$0A            ;C IS STILL ON TO COMPLETE NEGATION.
FOUTYP  ADC     #$2F            ;GET A CHARACTER TO PRINT.
        INY
        INY
        INY
        INY
        STY     FDECPT
        LDY     FBUFPT
        INY                     ;POINT TO PLACE TO STORE OUTPUT.
        TAX
        AND     #$7F            ;GET RID OF MSB.
        STA     LOFBUF,Y
        DEC     DECCNT
        BNE     STXBUF          ;NOT TIME FOR DP YET.
        LDA     #'.'
        INY
        STA     LOFBUF,Y
STXBUF  STY     FBUFPT          ;STORE PNTR FOR LATER.
        LDY     FDECPT
FOUTCM  TXA                     ;COMPLEMENT ACCX
        EOR     #$FF            ;COMPLEMENT ACCA.
        AND     #$80            ;SAVE ONLY MSB.
        TAX
        CPY     #$24
        BNE     FOUT2           ;CONTINUE WITH OUTPUT.
FOULDY  LDY     FBUFPT          ;GET BACK OUTPUT PNTR.
FOUT11  LDA     LOFBUF,Y
        DEY
        CMP     #'0'
        BEQ     FOUT11
        CMP     #'.'
        BEQ     FOUT12          ;RUN INTO DP. STOP.
        INY                     ;SOMETHING ELSE. SAVE IT.
FOUT12  LDA     #'+'
        LDX     TENEXP
        BEQ     FOUT17          ;NO EXPONENT TO OUTPUT.
        BPL     FOUT14
        LDA     #$00
        SEC
        SBC     TENEXP
        TAX
        LDA     #'-'            ;EXPONENT IS NEGATIVE.
FOUT14  STA     FBUFFR+1,Y
        LDA     #'E'
        STA     FBUFFR,Y
        TXA
        LDX     #$2F
        SEC
FOUT15  INX                     ;MOVE CLOSER TO OUTPUT VALUE.
        SBC     #$0A            ;SUBTRACT 10.
        BCS     FOUT15          ;NOT NEGATIVE YET.
        ADC     #$3A            ;GET SECOND OUTPUT CHARACTER.
        STA     FBUFFR+3,Y
        TXA
        STA     FBUFFR+2,Y
        LDA     #$00            ;PUT IN TERMINATOR.
        STA     FBUFFR+4,Y
        BEQ     FOUT20          ;RETURN. (ALWAYS BRANCHES).
FOUT19  STA     LOFBUF,Y
FOUT17  LDA     #$00            ;A TERMINATOR.
        STA     FBUFFR,Y
FOUT20  LDA     #FBUFFR&$FF
        LDY     #FBUFFR/256
FPWRRT  RTS                     ;ALL DONE.
FHALF   .BYTE   $80,$00,$00,$00,$00;0.5
FOUTBL  .BYTE   $FA,$0A,$1F,$00 ;-100000000
        .BYTE   $00,$98,$96,$80 ;10000000
        .BYTE   $FF,$F0,$BD,$C0 ;-1000000
        .BYTE   $00,$01,$86,$A0 ;100000
        .BYTE   $FF,$FF,$D8,$F0 ;-10000
        .BYTE   $00,$00,$03,$E8 ;1000
        .BYTE   $FF,$FF,$FF,$9C ;-100
        .BYTE   $00,$00,$00,$0A ;10
        .BYTE   $FF,$FF,$FF,$FF ;-1
SQR     JSR     MOVAF           ;MOVE FAC INTO ARG.
        LDA     #FHALF&$FF
        LDY     #FHALF/256
        JSR     MOVFM           ;PUT MEMORY INTO FAC.
FPWRT   BEQ     EXP             ;IF FAC=0, JUST EXPONENTIATE THAT.
        LDA     ARGEXP          ;IS X=0?
        BNE     FPWRT1
        JMP     ZEROF1          ;ZERO FAC.
FPWRT1  LDX     #TEMPF3         ;SAVE FOR LATER IN A TEMP.
        LDY     #$00
        JSR     MOVMF
        LDA     ARGSGN
        BPL     FPWR1           ;NO PROBLEMS IF X.GT.0.
        JSR     INT             ;INTEGERIZE THE FAC.
        LDA     #TEMPF3&$FF     ;GET ADDR OF COMPERAND.
        LDY     #TEMPF3/256
        JSR     FCOMP           ;EQUAL?
        BNE     FPWR1           ;LEAVE X NEG. LOG WILL BLOW HIM OUT.
        TYA                     ;NEGATE X. MAKE POSITIVE.
        LDY     INTEGR          ;GET EVENNESS.
FPWR1   JSR     MOVFA1          ;ALTERNATE ENTRY POINT.
        TYA
        PHA                     ;SAVE EVENNESS FOR LATER.
        JSR     LOG             ;FIND LOG.
        LDA     #TEMPF3&$FF     ;MULTIPLY FAC TIMES LOG(X).
        LDY     #TEMPF3/256
        JSR     FMULT
        JSR     EXP             ;EXPONENTIATE THE FAC.
        PLA
        LSR     A               ;IS IT EVEN?
        BCC     NEGRTS          ;YES. OR X.GT.0.
NEGOP   LDA     FACEXP
        BEQ     NEGRTS
        LDA     FACSGN
        EOR     #$FF
        STA     FACSGN
NEGRTS  RTS
LOGEB2  .BYTE   $81,$38,$AA,$3B,$29;1.442695041
EXPCON  .BYTE   $07             ;7 = 8 COEFFICIENTS FOLLOW
        .BYTE   $71,$34,$58,$3E,$56;2.14987637E-05
        .BYTE   $74,$16,$7E,$B3,$1B;0.0001435231404
        .BYTE   $77,$2F,$EE,$E3,$85;0.001342263482
        .BYTE   $7A,$1D,$84,$1C,$2A;0.009614017014
        .BYTE   $7C,$63,$59,$58,$0A;0.05550512686
        .BYTE   $7E,$75,$FD,$E7,$C6;0.2402263846
        .BYTE   $80,$31,$72,$18,$10;0.6931471862
        .BYTE   $81,$00,$00,$00,$00;1
EXP     LDA     #LOGEB2&$FF     ;MULTIPLY BY LOG(E) BASE 2.
        LDY     #LOGEB2/256
        JSR     FMULT
        LDA     FACOV
        ADC     #$50
        BCC     STOLD
        JSR     INCRND
STOLD   STA     OLDOV
        JSR     MOVEF           ;TO SAVE IN ARG WITHOUT ROUND.
        LDA     FACEXP
        CMP     #$88            ;IF ABS(FAC) .GE. 128, TOO BIG.
        BCC     EXP1
GOMLDV  JSR     MLDVEX          ;OVERFLOW OR OVERFLOW.
EXP1    JSR     INT
        LDA     INTEGR          ;GET LOW PART.
        CLC
        ADC     #$81
        BEQ     GOMLDV          ;OVERFLOW OR OVERFLOW !!
        SEC
        SBC     #$01            ;SUBTRACT 1.
        PHA                     ;SAVE A WHILE.
        LDX     #$05            ;PREP TO SWAP FAC AND ARG.
SWAPLP  LDA     ARGEXP,X
        LDY     FACEXP,X
        STA     FACEXP,X
        STY     ARGEXP,X
        DEX
        BPL     SWAPLP
        LDA     OLDOV
        STA     FACOV
        JSR     FSUBT
        JSR     NEGOP           ;NEGATE FAC.
        LDA     #EXPCON&$FF
        LDY     #EXPCON/256
        JSR     POLY
        LDA     #$00            ;MULTIPLY BY POSITIVE 1.0.
        STA     ARISGN
        PLA                     ;GET SCALE FACTOR.
        JSR     MLDEXP          ;MODIFY FACEXP AND CHECK FOR OVERFLOW.
        RTS                     ;HAS TO DO JSR DUE TO PULAS IN MULDIV.
POLYX   STA     POLYPT          ;RETAIN POLYNOMIAL POINTER FOR LATER.
        STY     FBUFPT+1
        JSR     MOV1F           ;SAVE FAC IN FACTMP.
        LDA     #TEMPF1
        JSR     FMULT           ;COMPUTE X^2.
        JSR     POLY1           ;COMPUTE P(X^2).
        LDA     #TEMPF1&$FF
        LDY     #TEMPF1/256
        JMP     FMULT           ;MULTIPLY BY FAC AGAIN.
POLY    STA     POLYPT
        STY     FBUFPT+1
POLY1   JSR     MOV2F           ;SAVE FAC.
        LDA     (POLYPT),Y
        STA     DEGREE
        LDY     POLYPT
        INY
        TYA
        BNE     POLY3
        INC     FBUFPT+1
POLY3   STA     POLYPT
        LDY     FBUFPT+1
POLY2   JSR     FMULT
        LDA     POLYPT          ;GET CURRENT POINTER.
        LDY     FBUFPT+1
        CLC
        ADC     #$05
        BCC     POLY4
        INY
POLY4   STA     POLYPT
        STY     FBUFPT+1
        JSR     FADD            ;ADD IN CONSTANT.
        LDA     #TEMPF2&$FF     ;MULTIPLY THE ORIGINAL FAC.
        LDY     #TEMPF2/256
        DEC     DEGREE          ;DONE?
        BNE     POLY2
RANDRT  RTS                     ;YES.
RMULZC  .BYTE   $98,$35,$44,$7A ;RND MULTIPLIER
RADDZC  .BYTE   $68,$28,$B1,$46 ;RND ADDEND
RND     JSR     SIGN            ;GET SIGN INTO ACCX.
        TAX
        BMI     QSETNR1
QSETNR  LDA     #RNDX&$FF       ;GET LAST ONE INTO FAC.
        LDY     #RNDX/256
        JSR     MOVFM
        TXA                     ;FAC WAS ZERO?
        BEQ     RANDRT
        LDA     #RMULZC&$FF     ;MULTIPLY BY RANDOM CONSTANT.
        LDY     #RMULZC/256
        JSR     FMULT
        LDA     #RADDZC&$FF
        LDY     #RADDZC/256
        JSR     FADD            ;ADD RANDOM CONSTANT.
QSETNR1 LDX     FACLO
        LDA     FACHO
        STA     FACLO
        STX     FACHO
STRNEX  LDA     #$00            ;MAKE NUMBER POSITIVE.
        STA     FACSGN
        LDA     FACEXP          ;PUT EXP WHERE IT WILL
        STA     FACOV           ;BE SHIFTED IN BY NORMAL.
        LDA     #$80
        STA     FACEXP          ;MAKE RESULT BETWEEN 0 AND 1.
        JSR     NORMAL          ;NORMALIZE.
        LDX     #RNDX
        LDY     #$00
GMOVMF  JMP     MOVMF           ;PUT NEW ONE INTO MEMORY.
COS     LDA     #PI2&$FF        ;PNTR TO PI/2.
        LDY     #PI2/256
        JSR     FADD            ;ADD IT IN.
SIN     JSR     MOVAF
        LDA     #TWOPI&$FF      ;GET PNTR TO DIVISOR.
        LDY     #TWOPI/256
        LDX     ARGSGN          ;GET SIGN OF RESULT.
        JSR     FDIVF
        JSR     MOVAF           ;GET RESULT INTO ARG.
        JSR     INT             ;INTEGERIZE FAC.
        LDA     #$00            ;ALWAYS HAVE THE SAME SIGN.
        STA     ARISGN
        JSR     FSUBT           ;KEEP ONLY THE FRACTIONAL PART.
        LDA     #FR4&$FF        ;GET PNTR TO 1/4.
        LDY     #FR4/256
        JSR     FSUB            ;COMPUTE 1/4-FAC.
        LDA     FACSGN          ;SAVE SIGN FOR LATER.
        PHA
        BPL     SIN1            ;FIRST QUADRANT.
        JSR     FADDH           ;ADD 1/2 TO FAC.
        LDA     FACSGN          ;SIGN IS NEGATIVE?
        BMI     SIN2
        LDA     TANSGN          ;QUADRANTS II AND III COME HERE.
        EOR     #$FF
        STA     TANSGN
SIN1    JSR     NEGOP           ;IF POSITIVE, NEGATE IT.
SIN2    LDA     #FR4&$FF        ;POINTER TO 1/4.
        LDY     #FR4/256
        JSR     FADD            ;ADD IT IN.
        PLA                     ;GET ORIGINAL QUADRANT.
        BPL     SIN3
        JSR     NEGOP           ;IF NEGATIVE, NEGATE RESULT.
SIN3    LDA     #SINCON&$FF
        LDY     #SINCON/256
GPOLYX  JMP     POLYX           ;DO APPROXIMATION POLYNOMIAL.
TAN     JSR     MOV1F           ;MOVE FAC INTO TEMPORARY.
        LDA     #$00            ;REMEMBER WHETHER TO NEGATE.
        STA     TANSGN
        JSR     SIN             ;COMPUTE THE SIN.
        LDX     #TEMPF3
        LDY     #$00
        JSR     GMOVMF          ;PUT SIGN INTO OTHER TEMP.
        LDA     #TEMPF1&$FF
        LDY     #TEMPF1/256
        JSR     MOVFM           ;PUT THIS MEMORY LOC INTO FAC.
        LDA     #$00            ;START OFF POSITIVE.
        STA     FACSGN
        LDA     TANSGN
        JSR     COSC            ;COMPUTE COSINE.
        LDA     #TEMPF3&$FF     ;ADDRESS OF SINE VALUE.
        LDY     #TEMPF3/256
GFDIV   JMP     FDIV            ;DIVIDE SINE BY COSINE AND RETURN.
COSC    PHA
        JMP     SIN1
PI2     .BYTE   $81,$49,$0F,$DA,$A2;1.570796327
TWOPI   .BYTE   $83,$49,$0F,$DA,$A2;6.283185307
FR4     .BYTE   $7F,$00,$00,$00,$00;0.25
SINCON  .BYTE   $05             ;5 = 6 COEFFICIENTS FOLLOW
        .BYTE   $84,$E6,$1A,$2D,$1B;-14.38139067
        .BYTE   $86,$28,$07,$FB,$F8;42.00779712
        .BYTE   $87,$99,$68,$89,$01;-76.70417026
        .BYTE   $87,$23,$35,$DF,$E1;81.60522369
        .BYTE   $86,$A5,$5D,$E7,$28;-41.3417021
        .BYTE   $83,$49,$0F,$DA,$A2;6.283185307
;
;"MICROSOFT!" backwards, each character EOR $87
;
        .BYTE   $A6,$D3,$C1,$C8,$D4,$C8,$D5,$C4;!TFOS
        .BYTE   $CE,$CA         ;OR
ATN     LDA     FACSGN          ;WHAT IS SIGN?
        PHA                     ;(MEANWHILE SAVE FOR LATER.)
        BPL     ATN1
        JSR     NEGOP           ;IF NEGATIVE, NEGATE FAC.
ATN1    LDA     FACEXP
        PHA                     ;SAVE THIS TOO FOR LATER.
        CMP     #$81            ;SEE IF FAC .GE. 1.0 .
        BCC     ATN2            ;IT IS LESS THAN 1.
        LDA     #FONE&$FF       ;GET PNTR TO 1.0 .
        LDY     #FONE/256
        JSR     FDIV            ;COMPUTE RECIPROCAL.
ATN2    LDA     #ATNCON&$FF     ;PNTR TO ARCTAN CONSTANTS.
        LDY     #ATNCON/256
        JSR     POLYX
        PLA
        CMP     #$81            ;WAS ORIGINAL ARGUMENT .LT. 1 ?
        BCC     ATN3            ;YES.
        LDA     #PI2&$FF
        LDY     #PI2/256
        JSR     FSUB            ;SUBTRACT ARCTAGN FROM PI/2.
ATN3    PLA                     ;WAS ORIGINAL ARGUMENT POSITIVE?
        BPL     ATN4            ;YES.
        JMP     NEGOP           ;IF NEGATIVE, NEGATE RESULT.
ATN4    RTS                     ;ALL DONE.
ATNCON  .BYTE   $0B             ;11 = 12 COEFFICIENTS FOLLOW
        .BYTE   $76,$B3,$83,$BD,$D3;-0.0006847939119
        .BYTE   $79,$1E,$F4,$A6,$F5;0.004850942156
        .BYTE   $7B,$83,$FC,$B0,$10;-0.01611170184
        .BYTE   $7C,$0C,$1F,$67,$CA;0.03420963805
        .BYTE   $7C,$DE,$53,$CB,$C1;-0.05427913276
        .BYTE   $7D,$14,$64,$70,$4C;0.07245719654
        .BYTE   $7D,$B7,$EA,$51,$7A;-0.08980239538
        .BYTE   $7D,$63,$30,$88,$7E;0.1109324134
        .BYTE   $7E,$92,$44,$99,$3A;-0.1428398077
        .BYTE   $7E,$4C,$CC,$91,$C7;0.1999991205
        .BYTE   $7F,$AA,$AA,$AA,$13;-0.3333333157
        .BYTE   $81,$00,$00,$00,$00;1
;
;CHRGET, copied to $B1-$CC by INIT (disassembly as at $B1)
;
CHRGIM  .BYTE   $E6,$B8         ;B1 INC $B8
        .BYTE   $D0,$02         ;B3 BNE $00B7
        .BYTE   $E6,$B9         ;B5 INC $B9
        .BYTE   $AD,$60,$EA     ;B7 LDA $EA60
        .BYTE   $C9,$3A         ;BA CMP #$3A
        .BYTE   $B0,$0A         ;BC BCS $00C8
        .BYTE   $C9,$20         ;BE CMP #$20
        .BYTE   $F0,$EF         ;C0 BEQ $00B1
        .BYTE   $38             ;C2 SEC
        .BYTE   $E9,$30         ;C3 SBC #$30
        .BYTE   $38             ;C5 SEC
        .BYTE   $E9,$D0         ;C6 SBC #$D0
        .BYTE   $60             ;C8 RTS
        .BYTE   $80,$4F,$C7,$52 ;RNDX, COPIED TO $C9-$CC
        .BYTE   $58             ;FIFTH BYTE OF RNDX, NOT COPIED
;
;****************************************************************
;COMAL additions
;****************************************************************
;
;INIT: cold start
;
INIT    LDX     #$FF            ;DIRECT MODE (*)
        STX     CURLIN+1        ;ERROR MESSAGE.
        LDX     #$FB
        TXS
        LDA     #INIT&$FF       ;START, RDYJSR: JMP INIT (*)
        LDY     #INIT/256
        STA     START+1
        STY     START+2
        STA     RDYJSR+1        ;RTS HERE ON ERRORS.
        STY     RDYJSR+2        ;BREAK VECTOR TO STOPBK (*)
        JSR     SETBRV
        LDA     #$4C            ;JMP INSTRUCTION.
        STA     START
        STA     RDYJSR
        STA     JMPER
        STA     USRPOK
        LDA     #FCERR&$FF      ;USR: JMP FCERR (*)
        LDY     #FCERR/256
        STA     USRPOK+1
        STY     USRPOK+2
        LDX     #RNDX+4-CHRGET  ;COPY CHRGET AND RNDX TO PAGE ZERO (*)
INIT1   LDA     CHRGIM-1,X
        STA     CHRGET-1,X
        STX     CASPTR+1        ;(NAMLEN) (*)
        DEX
        BNE     INIT1
        STX     INDENT          ;INDENT := 0 (*)
        TXA
        STA     BITS
        STA     LASTPT+1
        PHA
        LDA     #$03
        STA     FOUR6
        JSR     CRDO            ;NEW LINE (*)
        LDA     #$01
        STA     BUF-3           ;BUF-3, BUF-4 NOT ZERO (*)
        STA     BUF-4
        LDX     #$55            ;STRING TEMPORARIES (*)
        STX     TEMPPT
        LDY     #$FF            ;(RAM TEST REMOVED, MEMSIZ IS SET IN INIT2) (*)
        LDA     #$8F
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        NOP
        AND     #$F0
        STY     MEMSIZ
        STA     MEMSIZ+1
        STY     FRETOP
        STA     FRETOP+1
        LDX     #PRGTXT&$FF     ;TXTTAB = PRGTXT (*)
        LDY     #PRGTXT/256
        STX     TXTTAB
        STY     TXTTAB+1
        LDY     #$00
        STY     LOCK            ;LOCK OFF (*)
        TYA                     ;ZERO BEFORE THE PROGRAM, TXTTAB+1 (*)
        STA     (TXTTAB),Y      ;SET UP TEXT TABLE.
        INC     TXTTAB
        BNE     QROOM
        INC     TXTTAB+1
QROOM   LDA     TXTTAB          ;PREPARE TO USE "REASON".
        LDY     TXTTAB+1
        JSR     REASON          ;ENOUGH ROOM? (*)
        JSR     SCRTCH          ;NEW (*)
        LDA     #STROUT&$FF     ;RDYJSR: JMP STROUT (*)
        LDY     #STROUT/256
        STA     RDYJSR+1
        STY     RDYJSR+2
        LDA     #READY&$FF      ;START: JMP READY (*)
        LDY     #READY/256
        STA     START+1
        STY     START+2
        JMP     INIT2           ;TO INIT2 (*)
;
;CALL address
;
CALL    JSR     FRMNUM
        JSR     GETADR
        JMP     (LINNUM)        ;RTS RETURNS TO NEWSTT (*)
;
;RENUMBER [start][,step]  (default 10,10). GOTO uses labels,
;so only the line numbers change.
;
RENUM   LDA     #$00
        STA     RENSTP+1
        STA     RENLIN+1
        LDA     #$0A            ;RENSTP := 10, RENLIN := 10 (*)
        STA     RENSTP
        STA     RENLIN
        JSR     CHRGOT          ;NUMBER FOLLOWS? (*)
        BCS     RENUM1
        JSR     LINGET          ;START LINE (*)
        PHA
        LDA     LINNUM
        STA     RENLIN
        LDA     LINNUM+1
        STA     RENLIN+1
        PLA
        CMP     #','
        BNE     RENUM1
        JSR     CHRGET
        BCS     RENUM1
        JSR     LINGET          ;STEP (*)
        LDA     LINNUM
        STA     RENSTP
        LDA     LINNUM+1
        STA     RENSTP+1
RENUM1  LDA     TXTTAB          ;FROM THE FIRST LINE (*)
        LDX     TXTTAB+1
        STA     TXTPTR
        STX     TXTPTR+1
RENLP   LDY     #$01
        LDA     (TXTPTR),Y      ;LINK HIGH ZERO: END (*)
        BEQ     RENEND
        INY                     ;SET THE LINE NUMBER (*)
        LDA     RENLIN
        STA     (TXTPTR),Y
        INY
        LDA     RENLIN+1
        STA     (TXTPTR),Y
        LDY     #$00            ;TO THE NEXT LINE (*)
        LDA     (TXTPTR),Y
        PHA
        INY
        LDA     (TXTPTR),Y
        STA     TXTPTR+1
        PLA
        STA     TXTPTR
        CLC                     ;RENLIN := RENLIN + RENSTP (*)
        LDA     RENLIN
        ADC     RENSTP
        STA     RENLIN
        LDA     RENLIN+1
        ADC     RENSTP+1
        STA     RENLIN+1
        JMP     RENLP
RENEND  JMP     READY
;
;unused: break test of an earlier version
;
        .BYTE   $2C,$80,$FA     ;BIT $FA80
        .BYTE   $30,$07         ;BMI $4254
        .BYTE   $2C,$80,$FA     ;BIT $FA80
        .BYTE   $10,$FB         ;BPL $424D
        .BYTE   $A9,$00         ;LDA #$00
        .BYTE   $60             ;RTS
        .BYTE   $00             ;BRK
        .BYTE   $00             ;BRK
        .BYTE   $00             ;BRK
;
;Set the DOS65 break vector to STOPBK
;
SETBRV  LDA     #STOPBK/256
        LDY     #STOPBK&$FF
        JMP     SETBRK
        .BYTE   $8D,$7D,$1A     ;STA $1A7D  UNUSED (STA $1A7D)
SETBRV1 RTS
;
;Rest of the cold start: memory up to MEMTOP, channels, title
;
INIT2   LDA     #MEMTOP&$FF     ;MEMSIZ, FRESPC, FRETOP := MEMTOP (*)
        STA     MEMSIZ
        STA     FRESPC
        STA     FRETOP
        LDA     #MEMTOP/256
        STA     MEMSIZ+1
        STA     FRESPC+1
        STA     FRETOP+1
        JSR     IORST           ;CONSOLE (*)
        LDA     #$00            ;AUTO OFF (*)
        STA     AUTFL
        JSR     CLRTAB          ;CLEAR THE CHANNEL TABLE (*)
        LDA     #IOBUF&$FF      ;IOBUFP := IOBUF (*)
        LDY     #IOBUF/256
        STA     IOBUFP
        STY     IOBUFP+1
        LDA     BSCODE          ;BACKSPACE CODE (*)
        STA     BSCHR
        LDA     #TITLE&$FF      ;PRINT THE TITLE (*)
        LDY     #TITLE/256
        JSR     STROUT
        JMP     (START+1)       ;TO READY (*)
TITLE   .BYTE   $0C
        .TEXT   "Structured COMAL version 2.1"
        .BYTE   $0D,$00
;
;ONERR GOTO "label" / ONERR OFF
;
ONERR   CMP     #GOTOTK
        BEQ     ONERR1
        CMP     #OFFTK          ;OFF? (*)
        BNE     ONERR2
        LDA     #$00            ;ONERR OFF (*)
        STA     ERRFLG
        JMP     CHRGET
ONERR1  JSR     CHRGET
        JMP     ONERR3          ;THE JUNIOR ONERR CODE (*)
ONERR2  LDX     #$86            ;SYNTAX (*)
        JMP     DOSERR
        .FILL   3,$00           ;UNUSED
ONERR3  LDA     TXTPTR
        STA     ONTXT
        LDA     TXTPTR+1
        STA     ONTXT+1
        SEC                     ;ERRFLG BIT 7 := 1 (*)
        ROR     ERRFLG
        LDA     CURLIN          ;AND THE LINE NUMBER (*)
        STA     ONLIN
        LDA     CURLIN+1
        STA     ONLIN+1
        JSR     REMN            ;SKIP THE REST OF THE LINE (*)
        JMP     ADDON
;
;Error with ONERR active: X = error number
;
ONERRX  STX     ERRNUM
        LDX     STKSAV          ;STACK POINTER OF THE STATEMENT (*)
        STX     ERRSTK
        LDA     CURLIN          ;LINE OF THE ERROR (*)
        STA     ERRLIN
        LDA     CURLIN+1
        STA     ERRLIN+1
        LDA     OLDTXT          ;STATEMENT OF THE ERROR (*)
        STA     ERRPOS
        LDA     OLDTXT+1
        STA     ERRPOS+1
        LDA     ONTXT           ;BACK TO THE ONERR STATEMENT (*)
        STA     TXTPTR
        LDA     ONTXT+1
        STA     TXTPTR+1
        LDA     ONLIN
        STA     CURLIN
        LDA     ONLIN+1
        STA     CURLIN+1
        JSR     CHRGOT          ;GET THE LABEL NAME (*)
        JSR     GOTO            ;AND GO THERE (*)
        JMP     NOTOL3
;
;RESUME: execute the statement with the error again
;
;
;RESUME part: restore line, TXTPTR and X = stack pointer
;
RESUME  LDA     ERRLIN
        STA     CURLIN
        LDA     ERRLIN+1
        STA     CURLIN+1
        LDA     ERRPOS
        STA     TXTPTR
        LDA     ERRPOS+1
        STA     TXTPTR+1
        LDX     ERRSTK          ;STACK AS IT WAS (*)
        RTS                     ;TO RESUM (*)
        .FILL   3,$00           ;UNUSED
DELSN   JMP     SNERR
;
;DELETE n,m
;
DELETE  BCS     DELSN           ;NO NUMBER (*)
        LDX     PRGEND          ;VARTAB := PRGEND (*)
        STX     VARTAB
        LDX     PRGEND+1
        STX     VARTAB+1
        JSR     LINGET          ;FIRST LINE (*)
        JSR     FNDLIN
        LDA     LOWTR           ;INDEX2 := FIRST LINE TO DELETE (*)
        STA     INDEX2
        LDA     LOWTR+1
        STA     INDEX2+1
        LDA     #','
        JSR     SYNCHR
        JSR     LINGET          ;LAST LINE (*)
        INC     LINNUM
        BNE     DELET1
        INC     LINNUM+1
DELET1  JSR     FNDLIN          ;LOWTR := FIRST LINE KEPT (*)
        LDA     LOWTR           ;NOTHING TO DELETE? (*)
        CMP     INDEX2
        LDA     LOWTR+1
        SBC     INDEX2+1
        BCS     DELMOV
        RTS
DELMOV  LDY     #$00
DELLP   LDA     (LOWTR),Y       ;MOVE DOWN (*)
        STA     (INDEX2),Y
        INC     LOWTR
        BNE     DELLP2
        INC     LOWTR+1
DELLP2  INC     INDEX2
        BNE     DELLP1
        INC     INDEX2+1
DELLP1  LDA     VARTAB          ;UP TO VARTAB (*)
        CMP     LOWTR
        LDA     VARTAB+1
        SBC     LOWTR+1
        BCS     DELLP
        LDX     INDEX2+1        ;VARTAB := LAST BYTE MOVED (*)
        LDY     INDEX2
        BNE     DELLP3
        DEX
DELLP3  DEY
        STX     VARTAB+1
        STY     VARTAB
        JMP     NODELC2         ;RELINK, READY (*)
        .FILL   15,$00          ;UNUSED
;
;TXTPTR := TXTPTR + 1
;
INCTXT  INC     TXTPTR
        BNE     INCTXT1
        INC     TXTPTR+1
INCTXT1 RTS
;
;First token of the line at TXTPTR (link, line number, token)
;
LINTOK  LDY     #$04
        LDA     (TXTPTR),Y
        RTS
;
;SKPBLK: find the line that starts with token A or X, from the
;next line on; blocks OPNTOK..CLSTOK are skipped. The statement
;must end here. On return TXTPTR points to the link of that
;line, A = its token.
;
SKPBLK  PHA
        JSR     CHRGOT          ;END OF THE STATEMENT? (*)
        BEQ     SKPBL0
        JMP     SNERR
SKPBL0  JSR     INCTXT          ;TO THE NEXT LINE (*)
        PLA
SKPBL1  STA     WRKPTR          ;THE TWO TOKENS TO FIND (*)
        STX     WRKPTR+1
SKPLP   JSR     LINTOK          ;TOKEN OF THIS LINE (*)
        CMP     OPNTOK          ;A NESTED BLOCK? (*)
        BNE     SKPTST
        LDA     WRKPTR          ;YES, KEEP THE TOKENS (*)
        PHA
        LDA     WRKPTR+1
        PHA
        JSR     NXTLIN          ;TO THE NEXT LINE (*)
        LDA     CLSTOK          ;FIND ITS END (*)
        TAX
        JSR     SKPBL1
        PLA
        STA     WRKPTR+1
        PLA
        STA     WRKPTR
        BNE     SKPNXT
SKPTST  CMP     WRKPTR          ;ONE OF THE TOKENS? (*)
        BEQ     BFERR1
        CMP     WRKPTR+1
        BEQ     BFERR1
SKPNXT  JSR     NXTLIN          ;NEXT LINE (*)
        BNE     SKPLP           ;NOT THE END OF THE PROGRAM (*)
BFERR   JMP     ERRST1          ;BAD FLOW OF CONTROL (*)
BFERR1  RTS
;
;To the next line: CURLIN := line number, TXTPTR := link
;
NXTLIN  LDY     #$03
        LDA     (TXTPTR),Y
        STA     CURLIN+1
        DEY
        LDA     (TXTPTR),Y
        STA     CURLIN
        DEY
        LDA     (TXTPTR),Y
        PHA
        DEY
        LDA     (TXTPTR),Y
        STA     TXTPTR
        PLA
        STA     TXTPTR+1
        RTS
;
;IF condition false: continue after ELSE or at ENDIF
;
IFFALS  LDA     #IFTK
        STA     OPNTOK
        LDA     #EIFTK
        STA     CLSTOK
        LDX     #ELSETK         ;FIND ELSE OR ENDIF (*)
        JSR     SKPBLK
        PHA
        JSR     SKPHDR          ;SKIP LINK AND LINE NUMBER (*)
        PLA
        CMP     #ELSETK         ;ELSE? (*)
        BNE     IFFALS1
        JMP     GONE            ;YES: EXECUTE WHAT FOLLOWS ELSE (*)
IFFALS1 JMP     DOSTMT          ;ENDIF: EXECUTE IT (*)
;
;ELSE reached: the THEN part is done, go to ENDIF
;
ELSE    LDA     #IFTK
        STA     OPNTOK
        LDA     #EIFTK
        STA     CLSTOK
        TAX
        JSR     SKPBLK          ;FIND ENDIF (*)
        JSR     SKPHDR
        JSR     CHRGOT
        JMP     GONE3           ;EXECUTE ENDIF (*)
;
;ENDIF: remove the IF marker
;
ENDIF   PLA                     ;RETURN ADDRESS (*)
        PLA
        PLA                     ;THE MARKER (*)
        CMP     #THENTK
        BNE     BFERR           ;NO IF: BAD FLOW OF CONTROL (*)
        RTS
;
;TXTPTR := TXTPTR + 4: skip link and line number
;
SKPHDR  CLC
        LDA     #$04
        ADC     TXTPTR
        STA     TXTPTR
        BCC     SKPHDR1
        INC     TXTPTR+1
SKPHDR1 RTS
;
;Room for a 1 entry frame, evaluate the condition
;
STKEVL  LDA     #$01
        JSR     GETSTK
        JMP     FRMEVL
;
;REPEAT: push the REPEAT marker and TXTPTR
;
REPEAT  BNE     UNTIL3          ;SOMETHING FOLLOWS: IGNORE THE STATEMENT (*)
        LDA     #REPTTK
        PHA
        LDA     #$02
        JSR     GETSTK
        LDA     TXTPTR          ;TXTPTR (END OF THE REPEAT LINE) (*)
        PHA
        LDA     TXTPTR+1
        PHA
        JSR     CHRGOT
        JMP     NOTOL3          ;BACK TO NEWSTT, THE FRAME STAYS (*)
;
;UNTIL condition
;
UNTIL   JSR     FRMEVL
        TSX                     ;STACK: RETURN, TXTPTR HIGH, LOW, MARKER (*)
        LDA     STACK+5,X
        CMP     #REPTTK
        BEQ     UNTIL1          ;NO REPEAT: BAD FLOW OF CONTROL (*)
        JMP     ERRST1
UNTIL1  LDA     FACEXP          ;TRUE? (*)
        BNE     UNTIL2
        LDA     STACK+4,X       ;NO: BACK TO THE REPEAT LINE (*)
        STA     TXTPTR
        LDA     STACK+3,X
        STA     TXTPTR+1
        JMP     CHRGOT
UNTIL2  PLA                     ;YES: DROP RETURN AND FRAME (*)
        PLA
        PLA
        PLA
        PLA
UNTIL3  RTS
;
;WHILE condition DO:  (the frame holds TXTPTR at the condition)
;
WHILE   LDA     #$02
        JSR     GETSTK
        LDA     #WHILTK         ;WHILE MARKER (*)
        PHA
        LDA     TXTPTR
        PHA
        LDA     TXTPTR+1
        PHA
WHILE1  JSR     CHRGOT
        JSR     FRMEVL          ;EVALUATE THE CONDITION (*)
        LDA     #DOTK
        JSR     SYNCHR
        LDA     FACEXP          ;TRUE? (*)
        BNE     WHILE2          ;YES: EXECUTE WHAT FOLLOWS DO (*)
        PLA                     ;NO: DROP THE FRAME (*)
        PLA
        PLA
        LDA     #WHILTK
        STA     OPNTOK
        LDA     #EWHLTK
        STA     CLSTOK
        TAX
        JSR     SKPBLK          ;FIND ENDWHILE (*)
        JSR     SKPHDR
        JSR     CHRGET          ;EXECUTE WHAT FOLLOWS IT (*)
        JMP     GONE3
WHILE2  JMP     DOSTMT
;
;ENDWHILE: back to the condition
;
ENDWHL  PLA                     ;RETURN ADDRESS (*)
        PLA
        TSX
        LDA     STACK+3,X
        CMP     #WHILTK         ;NO WHILE: BAD FLOW OF CONTROL (*)
        BEQ     ENDWHL1
        JMP     BFERR
ENDWHL1 LDA     STACK+2,X       ;TXTPTR := CONDITION (*)
        STA     TXTPTR
        LDA     STACK+1,X
        STA     TXTPTR+1
        JMP     WHILE1
;
;EXEC: "name"[,var...]   Entry EXEC1 from RES with the name
;in the FAC.
;
EXEC    JSR     FRMEVL          ;EVALUATE THE NAME (*)
EXEC1   JSR     GETNAM          ;NAMLEN, WRKPTR := THE NAME (*)
        LDA     #$04            ;ROOM FOR A FRAME (*)
        JSR     GETSTK
        LDA     #EPROTK         ;ENDPROC MARKER (*)
        PHA
        LDA     TXTPTR          ;PUSH TXTPTR, PARPTR := TXTPTR (*)
        PHA
        STA     PARPTR
        LDA     TXTPTR+1
        PHA
        STA     PARPTR+1
        LDA     #PROCTK         ;FIND PROC "name" (*)
        STA     INDENT
        JSR     FINDPR
        LDA     TXTPTR          ;PUSH TXTPTR IN THE PROC LINE (*)
        PHA
        LDA     TXTPTR+1
        PHA
        JSR     PARAMS          ;PASS THE PARAMETERS IN (*)
        JSR     CHRGOT
        JMP     EXCSTM          ;EXECUTE WHAT FOLLOWS (*)
;
;FINDPR: find the line SRCHTK "name" (PROC or LABEL:), name
;in WRKPTR, NAMLEN. Error UNDEF'PROCEDURE if none.
;
FINDPR  LDA     TXTTAB
        STA     TXTPTR
        LDA     TXTTAB+1
        STA     TXTPTR+1
FINDLP  LDY     #$01            ;LINK HIGH ZERO: END OF THE PROGRAM (*)
        LDA     (TXTPTR),Y
        BNE     FINDLP1
        LDX     #ERRUS
        JMP     ERROR
FINDLP1 PHA                     ;PUSH THE LINK (*)
        DEY
        LDA     (TXTPTR),Y
        PHA
        JSR     SKPHDR          ;SKIP LINK AND LINE NUMBER (*)
        JSR     CHRGOT
        CMP     INDENT          ;THE RIGHT TOKEN? (*)
        BNE     FINDLP3
        JSR     CHRGET          ;EVALUATE THE NAME (*)
        JSR     FRMEVL
        JSR     FRESTR          ;SAME LENGTH? (*)
        CMP     CASPTR+1
        BNE     FINDLP3
        LDY     CASPTR+1
FINDLP2 DEY                     ;COMPARE (*)
        CPY     #$FF
        BEQ     FINDLP4
        LDA     (WRKPTR),Y
        CMP     (INDEX1),Y
        BEQ     FINDLP2
FINDLP3 PLA                     ;NO: TO THE NEXT LINE (*)
        STA     TXTPTR
        PLA
        STA     TXTPTR+1
        JMP     FINDLP
FINDLP4 PLA                     ;FOUND: DROP THE LINK (*)
        PLA
        JMP     CHRGOT
;
;ENDPROC: pass the parameters back, return after EXEC
;
ENDPRC  PLA                     ;RETURN ADDRESS (*)
RETU1   PLA                     ;REMOVE GOSUTK.
        PLA                     ;PARPTR := TXTPTR IN THE PROC LINE (*)
        STA     PARPTR+1
        PLA
        STA     PARPTR
        PLA                     ;TXTPTR := TXTPTR AFTER EXEC (*)
        STA     TXTPTR+1
        PLA
        STA     TXTPTR
        JSR     PARAMS          ;PASS THE PARAMETERS BACK (*)
        PLA                     ;THE MARKER (*)
        CMP     #EPROTK
        BEQ     RETU2
        LDX     #ERRRG          ;NO EXEC (*)
        JMP     ERROR
RETU2   JSR     CHRGOT
        RTS                     ;RETURN TO NEWSTT (THE CASE DISPATCH ENTRY POINTS HERE) (*)
;
;CASE var
;
CASE    LDA     #$80            ;NO SUBSCRIPTS (*)
        STA     SUBFLG
        JSR     PTRGET          ;GET THE VARIABLE (*)
        STA     CASPTR          ;CASPTR := ITS ADDRESS (*)
        STY     CASPTR+1
        LDA     #$01
        JSR     GETSTK
        LDA     #CASETK         ;CASE MARKER (*)
        PHA
CASE1   JSR     CHRGOT          ;END OF THE STATEMENT? (*)
        BEQ     CASE2
        JMP     SNERR
CASE2   LDA     #CASETK         ;FIND WHEN OR OTHERWISE, SKIP NESTED CASE BLOCKS (*)
        STA     OPNTOK
        LDA     #ECASTK
        STA     CLSTOK
        LDA     #WHENTK
        LDX     #OTHRTK
        JSR     SKPBLK
        JSR     SKPHDR
        JSR     CHRGOT
        CMP     #WHENTK         ;WHEN? (*)
        BNE     CASE7
        JSR     CHRGET          ;EVALUATE THE VALUE (*)
        JSR     FRMEVL
        BIT     VALTYP          ;A STRING? (*)
        BPL     CASE4
        JSR     FRESTR          ;COMPARE WITH THE STRING VARIABLE: LENGTH (*)
        LDY     #$00
        CMP     (CASPTR),Y
        BNE     CASE1
        INY                     ;POINTER (*)
        LDA     (CASPTR),Y
        STA     INDEX1
        INY
        LDA     (CASPTR),Y
        STA     INDEX1+1
        LDY     #$00
CASE3   LDA     (INDEX1),Y      ;CHARACTERS (*)
        CMP     (FACHO),Y
        BNE     CASE1
        INY
        CPY     FACEXP
        BNE     CASE3
        BEQ     CASE5           ;EQUAL (*)
CASE4   LDA     CASPTR          ;COMPARE WITH THE NUMERIC VARIABLE (*)
        LDY     CASPTR+1
        JSR     FCOMP
        BNE     CASE1           ;NOT EQUAL: NEXT WHEN (*)
CASE5   JSR     CHRGOT          ;EQUAL: EXECUTE WHAT FOLLOWS (*)
CASE6   JMP     EXCSTM
CASE7   JSR     CHRGET          ;OTHERWISE: NOTHING MAY FOLLOW (*)
        BEQ     CASE6
CASE8   JMP     ERRST1
;
;WHEN or OTHERWISE reached: the selected part is done
;
WHEN    JSR     REM             ;SKIP THE REST OF THE LINE (*)
        LDA     #CASETK
        STA     OPNTOK
        LDA     #ECASTK
        STA     CLSTOK
        TAX
        JSR     SKPBLK          ;FIND ENDCASE (*)
        JSR     SKPHDR
        JSR     CHRGOT
        JMP     GONE3           ;EXECUTE ENDCASE (*)
;
;ENDCASE: remove the CASE marker
;
ENDCAS  PLA
        PLA
        PLA
        CMP     #CASETK
        BNE     CASE8
        RTS
;
;LIST a token with indentation: block ends indent one step
;less before, block starts one step more after
;
LSTTOK  PHA
        STA     WRKPTR+1        ;KEEP THE TOKEN (*)
        CMP     #EFORTK         ;BLOCK ENDS AND MIDDLES (*)
        BEQ     LSTTOK2         ;NEGATE.
        CMP     #ELSETK         ;MINUS SIGN?
        BEQ     LSTTOK2
        CMP     #EIFTK          ;PLUS?
        BEQ     LSTTOK2
        CMP     #UNTLTK         ;PLUS SIGN?
        BEQ     LSTTOK2
        CMP     #EWHLTK         ;PLUS SIGN?
        BEQ     LSTTOK2
        CMP     #EPROTK         ;PLUS SIGN?
        BEQ     LSTTOK2
        CMP     #OTHRTK         ;PLUS SIGN?
        BEQ     LSTTOK2
        CMP     #WHENTK         ;PLUS SIGN?
        BEQ     LSTTOK2
        CMP     #ECASTK         ;ENDCASE: TWO LEVELS LESS (*)
        BNE     LSTTOK1
        DEC     INDENT
        JMP     LSTTOK2
LSTTOK1 CMP     #DOTK           ;NO INDENT FOR DO, :=, TAB( AND UP (*)
        BEQ     LSTTOK4
        CMP     #ASSGTK
        BEQ     LSTTOK4
        CMP     #TABTK
        BCS     LSTTOK4
        BCC     LSTTOK3
LSTTOK2 DEC     INDENT
LSTTOK3 JSR     INDNT           ;INDENT, AS FIRST STATEMENT OF THE LINE ONLY? (PRINTS SPACES) (*)
LSTTOK4 PLA                     ;THE TOKEN (*)
        PHA
        SEC
        SBC     #$7F            ;KEYWORD NUMBER (*)
        JSR     LSTSP2          ;SPACE BEFORE IT? (*)
        JSR     LSTKW           ;PRINT THE KEYWORD (*)
        PLA
        CMP     #FORTK          ;BLOCK STARTS (*)
        BEQ     LSTTOK5         ;NEGATE.
        CMP     #ELSETK         ;MINUS SIGN?
        BEQ     LSTTOK5
        CMP     #IFTK           ;PLUS?
        BEQ     LSTTOK5
        CMP     #WHILTK         ;PLUS SIGN?
        BEQ     LSTTOK5
        CMP     #PROCTK         ;PLUS SIGN?
        BEQ     LSTTOK5
        CMP     #REPTTK         ;PLUS SIGN?
        BEQ     LSTTOK5
        CMP     #WHENTK         ;PLUS SIGN?
        BEQ     LSTTOK5
        CMP     #OTHRTK         ;PLUS SIGN?
        BEQ     LSTTOK5
        CMP     #CASETK         ;A QUOTE? A STRING?
        BNE     LSTTOK6
        INC     INDENT          ;CASE: TWO LEVELS MORE (*)
LSTTOK5 INC     INDENT
LSTTOK6 JSR     LSTSP1          ;SPACE AFTER IT? (*)
        LDA     #$80            ;CONTINUE WITH THE LINE (*)
        JMP     PRIT4
;
;LIST: indentation 0, get the character
;
LSTINI  LDA     #$00
        STA     INDENT
        JMP     CHRGOT
;
;Print INDENT+1 spaces
;
INDNT   LDA     #BLANK
        LDX     INDENT
INDNT1  JSR     OUTDO
        DEX
        BPL     INDNT1
        RTS
;
;LIST: print the line number, indent unless the line starts
;with a token
;
LSTLIN  JSR     LINPRT          ;PRINT THE LINE NUMBER (*)
        LDY     FORPNT
        INY
        LDA     (LOWTR),Y       ;FIRST CHARACTER OF THE LINE (*)
        BMI     LSTLIN1         ;A TOKEN (*)
        JSR     INDNT
LSTLIN1 RTS
;
;Space after a keyword, not after CLEAR and ENDIF
;
LSTSP1  PHA
        LDA     LASTCH
        CMP     #CLRTK
        BEQ     LSTSP4
        CMP     #EIFTK
        BEQ     LSTSP4
        PLA
;
;Space before a keyword, not after DATA, :=, operators except
;AND and OR, and not after a space
;
LSTSP2  PHA
        LDA     WRKPTR+1
        CMP     #DATATK
        BEQ     LSTSP4
        CMP     #ASSGTK
        BEQ     LSTSP4
        CMP     #PLUSTK
        BCC     LSTSP3
        CMP     #ANDTK
        BEQ     LSTSP3
        CMP     #ORTK
        BNE     LSTSP4
LSTSP3  LDA     #BLANK
        CMP     LASTCH
        BEQ     LSTSP4
        JSR     OUTDO
LSTSP4  PLA
        RTS
;
;RUN: link the first line and the PROC and LABEL: lines into
;a chain (each link points to the next PROC/LABEL line), so
;FINDPR only visits those lines; then the Microsoft RUN.
;END relinks the program (LNKPRG), an error does not: LIST
;then shows only the chain until a line is entered.
;
CRUN    PHP
        LDA     TXTPTR
        PHA
        LDA     TXTPTR+1
        PHA
        LDA     TXTTAB          ;FROM THE FIRST LINE (*)
        STA     TXTPTR
        STA     WRKPTR
        LDA     TXTTAB+1
        STA     TXTPTR+1
        STA     WRKPTR+1
CRUN1   JSR     LINTOK          ;TOKEN OF THE LINE (*)
        CMP     #PROCTK
        BEQ     CRUN2
        CMP     #LABLTK
        BNE     CRUN3
CRUN2   LDY     #$00            ;STORE THIS LINE IN THE PREVIOUS ONE (*)
        LDA     TXTPTR
        STA     (WRKPTR),Y
        PHA
        INY
        LDA     TXTPTR+1
        STA     (WRKPTR),Y
        STA     WRKPTR+1
        PLA
        STA     WRKPTR
CRUN3   JSR     NXTLIN          ;NEXT LINE (*)
        BNE     CRUN1
        PLA
        STA     TXTPTR+1
        PLA
        STA     TXTPTR
        PLP
        JMP     RUN
;
;Character from BUF-1+X; $80 becomes $A0 (a space)
;
FIXCHR  LDA     BUF-1,X
        CMP     #$80
        BNE     FIXCHR1
        LDA     #$A0
FIXCHR1 RTS
;
;Assignment: var := value [; var := value ...]
;
LETLST  JSR     LET             ;LET (*)
        JSR     CHRGOT
        CMP     #$3B            ;MORE? (*)
        BNE     LETLST1
        JSR     CHRGET
        JMP     LETLST
LETLST1 RTS
;
;Name: WRKPTR, NAMLEN := string in the FAC
;
GETNAM  JSR     FRESTR
        STA     CASPTR+1
        LDA     INDEX1
        STA     WRKPTR
        LDA     INDEX1+1
        STA     WRKPTR+1
        RTS
;
;RES("name",var...) function: EXEC the procedure, value is
;the last variable
;
RES     JSR     FRESTR
        LDA     FORPNT
        PHA
        LDA     FORPNT+1
        PHA
        JSR     EXEC1           ;EVALUATE INDICE INTO FACMO&LO.
        PLA                     ;GET BACK ALL... WE'RE HOME.
        STA     FORPNT+1
        PLA
        STA     FORPNT
        RTS
;
;Swap TXTPTR and PARPTR
;
SWPTXT  LDA     TXTPTR
        PHA
        LDA     TXTPTR+1
        PHA
        LDA     PARPTR
        STA     TXTPTR
        LDA     PARPTR+1
        STA     TXTPTR+1
        PLA
        STA     PARPTR+1
        PLA
        STA     PARPTR
        RTS
;
;Pass the parameters: for each ",var" at TXTPTR the value of
;the ",expression" at PARPTR is assigned
;
PARAMS  JSR     CHRGOT
        BEQ     PARAMS1         ;END OF THE LIST (*)
        CMP     #$80            ;A TOKEN (*)
        BCS     PARAMS1
        LDA     #','
        JSR     SYNCHR
        JSR     PTRGET          ;THE VARIABLE (*)
        STA     FORPNT
        STY     FORPNT+1
        JSR     SWPTXT          ;TO THE OTHER LIST (*)
        LDA     #','
        JSR     SYNCHR
        JSR     COPYVL          ;ASSIGN THE VALUE (*)
        JSR     SWPTXT
        JMP     PARAMS
PARAMS1 RTS
;
;Assign the expression at TXTPTR to the variable at FORPNT
;(the second half of LET)
;
COPYVL  LDA     INTFLG
        PHA
        LDA     VALTYP
        PHA
        JSR     ISVAR
        JMP     LET1
;
;Keep the terminal position for a character to print
;
TRMUPD  STA     LASTCH          ;LAST CHARACTER (*)
        CMP     #CR             ;CR: COLUMN 0 (*)
        BNE     TRMUPD1
        LDA     #$00
        STA     TRMPOS
        BEQ     TRMUPD3
TRMUPD1 CMP     BSCHR           ;BACKSPACE: ONE BACK (*)
        BNE     TRMUPD2
        LDA     TRMPOS
        BEQ     TRMUPD3
        DEC     TRMPOS
        JMP     TRMUPD3
TRMUPD2 CMP     #BLANK          ;PRINTABLE: ONE ON (*)
        BCC     TRMUPD3
        INC     TRMPOS
TRMUPD3 LDA     LASTCH
        NOP
        NOP
        CMP     #BLANK
        RTS
;
;Console, new line if not in column 0
;
CRIF    JSR     IORST           ;CONSOLE (*)
CRIF0   NOP
        LDA     TRMPOS
        BEQ     CRIF1
        JSR     CRDO
CRIF1   RTS
COLDV   .WORD   INIT            ;COLD START VECTOR (JMP (COLDV) AT $3000)
;
;LIST: new line if needed and a space
;
LSTNL   JSR     CRIF0
        LDA     #BLANK
        JMP     OUTDO
        .BYTE   $8A             ;TXA  UNUSED: START OF GETLIN, NOW IN AUTOIN
        .BYTE   $20,$5C,$2B     ;JSR $2B5C
        .BYTE   $A2,$FF         ;LDX #$FF
;
;GETLIN without its start (now in AUTOIN): read a line into BUF
;
GETLN1  JSR     GETCH           ;GET A CHARACTER FROM THE CHANNEL (*)
GETLN2  CMP     BSCHR           ;BACKSPACE? (*)
        BNE     GETLN3
        INX                     ;AT THE START? (*)
        DEX
        BMI     GETLN1
        DEX
        JMP     GETLN1
GETLN3  INX
        STA     BUF,X           ;STORE THE CHARACTER (*)
        CMP     #CR             ;UNTIL CR (*)
        BNE     GETLN1
        RTS
;
;Print A, CR as CR LF
;
;
;Print A on the current channel, CR as LF CR (console, printer)
;
OUTCHR  PHA
        CMP     #CR
        BNE     OUTCH1
        JSR     PUTCR
        PLA
        RTS
OUTCH1  JSR     PUTCH
        PLA
        RTS
        .BYTE   $00             ;UNUSED
;
;****************************************************************
;DOS65 additions
;****************************************************************
;
;Comma in PRINT: to a file (IOCHN = handle 1-8) write a CR, return
;C = 1, A = 0; else C = 0
;
FILCOM  PHA
        LDA     IOCHN
        BEQ     FILCM1
        CMP     #$09
        BPL     FILCM1
        LDA     #CR
        JSR     PUTCH
        PLA
        LDA     #$00
        SEC
        BCS     FILCM2
FILCM1  CLC
        PLA
FILCM2  RTS
;
;Error hook: console, then ONERR?
;
ERRHK   JSR     IORST
        BIT     ERRFLG
        BPL     ERRHK1
        JMP     ONERRX
ERRHK1  RTS
;
;AUTO [start][,step]  (default 10,10)
;
AUTO    BCC     AUTO1
        BEQ     AUTO4
        RTS
AUTO4   LDA     #$00            ;START 10, STEP 10 (*)
        STA     AUTLIN+1
        STA     AUTSTP+1
        LDA     #$0A
        STA     AUTLIN
        STA     AUTSTP
        LDA     #$81            ;AUTO STARTS (*)
        STA     AUTFL
        BNE     AUTO5
AUTO1   JSR     LINGET          ;START LINE (*)
        LDA     LINNUM
        LDX     LINNUM+1
        STA     AUTLIN
        STX     AUTLIN+1
        JSR     LSTINI
        CMP     #','            ;STEP FOLLOWS? (*)
        BEQ     AUTO2
        LDX     #$00            ;STEP 10 (*)
        LDA     #$0A
        BNE     AUTO3
AUTO2   JSR     CHRGET
        JSR     LINGET          ;STEP (*)
        LDA     LINNUM
        LDX     LINNUM+1
AUTO3   STA     AUTSTP
        STX     AUTSTP+1
        LDA     #$81
        STA     AUTFL
        CLC
AUTO5   RTS
;
;Read a line, X = prompt. With AUTO on the line number is
;printed and put into BUF first; ^A ends AUTO.
;
AUTOIN  TXA                     ;PROMPT (*)
        JSR     OUTDO
        PHA
        LDX     #$FF
        LDY     AUTFL           ;AUTO? (*)
        BEQ     AUTOI5
        CPY     #$81            ;FIRST LINE? (*)
        BNE     AUTOI1
        DEY                     ;AUTFL := $80 (*)
        STY     AUTFL
        BNE     AUTOI2
AUTOI1  CLC                     ;NEXT LINE NUMBER (*)
        LDA     AUTLIN
        ADC     AUTSTP
        STA     AUTLIN
        LDA     AUTLIN+1
        ADC     AUTSTP+1
        STA     AUTLIN+1
AUTOI2  LDA     AUTLIN+1        ;PRINT IT (*)
        LDX     AUTLIN
        JSR     LSTLIN
        LDX     #$00            ;COPY THE DIGITS INTO BUF (*)
AUTOI3  INX
        .BYTE   $BD,$FF,$00     ;LDA LOFBUF,X: THE DIGITS FROM FOUT (*)
        BEQ     AUTOI4
        STA     BUF-1,X
        BNE     AUTOI3
AUTOI4  JSR     DOSC32          ;? (*)
        DEX
        DEX
AUTOI5  CLC                     ;THE READ LOOP OF GETLIN (*)
        PLA
        JSR     GETCH
        CMP     #$01            ;^A? (*)
        BNE     AUTOI6
        PHA
        LDA     #$00            ;AUTO OFF (*)
        STA     AUTFL
        JSR     DOSC2F
        PLA
        JMP     READY
AUTOI6  JMP     GETLN2
;
;Get a key from the console, echo if printable
;
INKEY   JSR     KEYIN
        CMP     #BLANK
        BMI     INKEY1
        JMP     CONOUT
INKEY1  RTS
;
;CLS: form feed
;
CLS     LDA     #$0C
        JMP     CONOUT
;
;INVERSE [OFF]
;
INVERS  BEQ     INVON
        CMP     #OFFTK
        BEQ     INVOFF
        JMP     SNERR
INVON   LDA     #$05
INVSET  JMP     VIDATT
INVOFF  JSR     CHRGET
        LDA     #$04
        BNE     INVSET
;
;New line on the current channel: LF CR to console and
;printer, CR to a sequential file, nothing in a record
;
PUTCR   PHA
        LDA     IOCHN
        CMP     #CONCH
        BEQ     PUTCR1
        CMP     #PRTCH
        BNE     PUTCR4
PUTCR1  LDA     #$0A
        JSR     PUTCH
PUTCR2  LDA     #CR
        JSR     PUTCH
PUTCR3  PLA
        RTS
PUTCR4  LDA     RECLEN
        CLC
        ADC     RECLEN+1
        BNE     PUTCR3
        BEQ     PUTCR2
;
;INPUT [#n[,record];] var$
;
INPCH   JSR     IORST
        JSR     LSTINI          ;"#"? (*)
        CMP     #'#'
        BEQ     INPCH1          ;NO: NORMAL INPUT (*)
        JMP     INPUT
INPCH1  LDA     IOMODE          ;MODE MUST BE 0 OR 2 (*)
        BEQ     INPCH2
        CMP     #$02
        BEQ     INPCH2
        LDX     #$89            ;ERROR $89 (*)
        BNE     INPCH3
INPCH2  LDA     #$02
        STA     IOMODE
        JSR     CHRGET          ;CHANNEL AND RECORD (*)
        JSR     GETCHN
        BCC     INPCH5
INPCH3  JMP     DOSERR
INPCH4  JMP     DOSERA
INPCH5  LDA     RECLEN          ;RECORD FILE? (*)
        CLC
        ADC     RECLEN+1
        BEQ     INPCH6
        LDA     IOCHN
        TAX
        LDY     #IOBUFP         ;YES: READ THE RECORD INTO IOBUF (*)
        LDA     #IOBUFP/256
        JSR     FREAD
        BCS     INPCH4
INPCH6  JSR     INPUT           ;INPUT VARIABLES (*)
        JSR     LSTINI
        BEQ     INPCH7
        JSR     CHRGET
        BNE     INPCH6
INPCH7  JSR     IORST           ;BACK TO THE CONSOLE (*)
        RTS
;
;PRINT [#n[,record];] ...
;
PRNCH   PHP
        JSR     IORST
        JSR     LSTINI
        CMP     #'#'            ;"#"? (*)
        BEQ     PRNCH2
PRNCH1  PLP
        JMP     PRINT           ;NO: NORMAL PRINT (*)
PRNCH2  JSR     ERRDIR
        LDA     IOMODE          ;MODE MUST BE 0 OR 1 (*)
        BEQ     PRNCH3
        CMP     #$01
        BEQ     PRNCH3
        LDX     #$88            ;ERROR $88 (*)
        BNE     PRNCH4
PRNCH3  LDA     #$01
        STA     IOMODE
        JSR     CHRGET
        JSR     GETCHN
        BCC     PRNCH5
PRNCH4  PLP
        JMP     DOSERR
PRNCH5  LDA     RECLEN          ;RECORD FILE? (*)
        CLC
        ADC     RECLEN+1
        BEQ     PRNCH1
        PLP
        JSR     PRINT           ;PRINT INTO IOBUF (*)
        CLC
        LDA     IOBUFP          ;END OF THE RECORD IN TMPD0+3 (*)
        ADC     RECLEN
        STA     TMPD0+3
        LDA     IOBUFP+1
        ADC     RECLEN+1
        STA     TMPD0+4
        LDY     #$00
        LDA     #CR             ;CR AFTER THE DATA (*)
        LDX     #$01
PRNCH6  STA     (IOPTR),Y
        INC     IOPTR
        BNE     PRNCH7
        INC     IOPTR+1
PRNCH7  LDA     #RECEND         ;FILL WITH RECEND (*)
        DEX
        BEQ     PRNCH6
PRNCH8  LDA     TMPD0+3
        CMP     IOPTR
        LDA     TMPD0+4
        SBC     IOPTR+1
        BCC     PRNCH9
        LDY     #$00
        TYA
        TAX
        LDA     #CR
        STA     (IOPTR),Y
        INC     IOPTR
        BNE     PRNCH8
        INC     IOPTR+1
        BNE     PRNCH8
PRNCH9  CPX     #$00            ;RECORD TOO LONG? (*)
        BEQ     PRNCHA
        LDX     #$95            ;ERROR $95 (*)
        JMP     DOSERR
PRNCHA  LDA     IOCHN           ;WRITE THE RECORD (*)
        TAX
        LDY     #IOBUFP
        LDA     #IOBUFP/256
        JSR     FWRITE
        BCS     PRNCHB
        JSR     IORST
        RTS
PRNCHB  JMP     DOSERA
;
;Put A on the current channel
;
PUTCH   PHA
        LDA     IOCHN
        CMP     #CONCH          ;CONSOLE? (*)
        BNE     PUTCH1
        PLA
        JMP     CONOUT
PUTCH1  CMP     #PRTCH          ;PRINTER? (*)
        BNE     PUTCH2
        PLA
        JMP     PRTOUT
PUTCH2  STY     TMPD0+2
        LDA     RECLEN          ;RECORD FILE? (*)
        CLC
        ADC     RECLEN+1
        BNE     PUTCH3
        LDY     IOMODE          ;SEQUENTIAL INPUT FILE: IGNORE (*)
        CPY     #$02
        BNE     PUTCH5
        PLA
        JMP     PUTCH4
PUTCH3  LDY     #$00            ;RECORD: INTO IOBUF (*)
        PLA
        BEQ     PUTCH4
        STA     (IOPTR),Y
        INC     IOPTR
        BNE     PUTCH4
        INC     IOPTR+1
PUTCH4  LDY     TMPD0+2
        RTS
PUTCH5  STX     TMPD0+1         ;SEQUENTIAL FILE: WRITE THE BYTE (*)
        LDX     IOCHN
        PLA
        JSR     FPUTC
        BCS     GETCH6
        LDX     TMPD0+1
        BCC     PUTCH4
;
;Get a character from the current channel
;
GETCH   LDA     IOCHN
        CMP     #CONCH          ;CONSOLE? (*)
        BNE     GETCH1
        JMP     GETKEY
GETCH1  STY     TMPD0+2
        LDA     RECLEN          ;RECORD FILE? (*)
        CLC
        ADC     RECLEN+1
        BEQ     GETCH4
        LDY     #$00            ;FROM IOBUF (*)
        LDA     (IOPTR),Y
        CMP     #RECEND
        BNE     GETCH2
        LDX     #$96            ;END OF RECORD: ERROR $96 (*)
        BNE     GETCH7
GETCH2  INC     IOPTR
        BNE     GETCH3
        INC     IOPTR+1
GETCH3  LDY     TMPD0+2
        RTS
GETCH4  STX     TMPD0+1         ;SEQUENTIAL FILE: READ A BYTE (*)
        LDX     IOCHN
        JSR     FGETC
        BCS     GETCH6
        CMP     #EOFCH          ;END OF FILE: ERROR $91 (*)
        BNE     GETCH5
        LDX     #$91
        BNE     GETCH7
GETCH5  LDX     TMPD0+1
        CLC
        BCC     GETCH3
GETCH6  JMP     DOSERA
GETCH7  JMP     DOSERR
;
;I/O to the console, no record, IOPTR := IOBUF
;
IORST   LDA     #CONCH
        STA     IOCHN
IORST1  LDA     #$00
        STA     RECLEN
        STA     RECLEN+1
        STA     IOMODE
        LDA     #IOBUF&$FF
        LDY     #IOBUF/256
        STA     IOPTR
        STY     IOPTR+1
        RTS
;
;Channel after "#": n[,record]; sets the channel; C = 1 and
;X = error on errors
;
GETCHN  JSR     GETBYT
        TXA
        JSR     FINDCH          ;FIND THE CHANNEL (*)
        BCS     GETCN2
        JSR     LSTINI
        CMP     #','            ;RECORD NUMBER? (*)
        BEQ     GETCN3
        CMP     #$3B            ;";"? (*)
        BEQ     GETCN6
        LDX     #$83            ;ERROR $83 ... $82 (*)
        .BYTE   $2C             ;BIT $82A2: SKIP THE NEXT 2 BYTES (*)
GETCN1  LDX     #$82
        SEC
GETCN2  RTS
GETCN3  LDA     RECLEN          ;RECORD FILE? (*)
        CLC
        ADC     RECLEN+1
        BNE     GETCN4
        LDX     #$93            ;NO: ERROR $93 (*)
        JMP     DOSERR
GETCN4  JSR     CHRGET
        JSR     SETREC          ;POSITION THE FILE (*)
        BCS     GETCN2
        JSR     LSTINI
        CMP     #$3B
        BNE     GETCN1
GETCN5  JSR     CHRGET
        CLC
        RTS
GETCN6  LDA     RECLEN
        CLC
        ADC     RECLEN+1
        BEQ     GETCN5
        LDX     #$94            ;";" NOT ALLOWED FOR A RECORD FILE: ERROR $94 (*)
        JMP     DOSERR
        .BYTE   $60             ;UNUSED
;
;Position the file at record n: position = (n-1) * RECLEN
;
SETREC  JSR     FRMNUM
        JSR     GETADR
        LDA     LINNUM
        LDX     LINNUM+1
        STA     RECNUM          ;RECNUM := n (*)
        STX     RECNUM+1
        LDA     #$00            ;POSITION := 0 (*)
        STA     SEEKPB+1
        STA     $0326
        STA     $0327
        LDA     RECLEN+1        ;RECCNT := RECLEN (*)
        STA     RECCNT+1
        LDA     RECLEN
        STA     RECCNT
        BEQ     SETRC2
SETRC1  DEC     RECCNT          ;COUNT RECLEN TIMES ... (*)
        BNE     SETRC3
SETRC2  DEC     RECCNT+1
        BMI     SETRC5
SETRC3  CLC                     ;... POSITION := POSITION + n (*)
        LDA     $0326
        ADC     RECNUM
        BCC     SETRC4
SETRC4  STA     $0326
        LDA     $0327
        ADC     RECNUM+1
        STA     $0327
        LDA     #$00
        ADC     SEEKPB+1
        STA     SEEKPB+1
        JMP     SETRC1
SETRC5  LDY     #$01            ;POSITION THE FILE (*)
        STY     SEEKPB
        LDA     IOCHN
        TAX
        LDY     #SEEKPB&$FF
        LDA     #SEEKPB/256
        JSR     FSEEK
        BCC     SETRC6
        TAX
SETRC6  RTS
;
;DOS ["command"]
;
DOS     BEQ     DOS1
        JSR     GETFN           ;THE COMMAND (*)
        JMP     DOSCMD
DOS1    JMP     DOSRET          ;NO COMMAND: BACK TO DOS (*)
;
;SAVE "name": TXTTAB..VARTAB
;
SAVE    LDX     VARTAB
        LDY     VARTAB+1
        JSR     FILPAR
        BEQ     SAVE1
        LDX     #$E3            ;CREATE (*)
        JSR     FCREAT
        BCS     SAVE2
        LDY     #POINTL         ;WRITE THE PROGRAM (*)
        LDA     #POINTL/256
        JSR     FWRITE
        BCS     SAVE2
        JSR     FCLOSE          ;CLOSE (*)
        BCS     SAVE2
SAVE1   RTS
SAVE2   JMP     DOSERA
;
;LOAD "name"
;
LOAD    JSR     LOADF
        PLA
        PLA
        JMP     READY
;
;CHAIN "name": load and run
;
CHAIN   JSR     LOADF
        JSR     RUNC
        JMP     NOTOL3
;
;Load the program at TXTTAB, at most up to MEMSIZ
;
LOADF   LDX     MEMSIZ
        LDY     MEMSIZ+1
        JSR     FILPAR
        BEQ     LOADF3
        LDX     #$83            ;OPEN (*)
        JSR     FOPEN
        BCS     LOADF3
        LDY     #POINTL         ;READ IT (*)
        LDA     #POINTL/256
        JSR     FREAD
        JSR     FCLOSE          ;CLOSE (*)
        CLC                     ;END = TXTTAB + LENGTH READ (*)
        LDA     POINTL
        ADC     FLEN
        STA     FLEN
        LDA     POINTH
        ADC     FLEN+1
        STA     FLEN+1
        BCC     LOADF1
        BCS     LOADF2
LOADF1  LDX     FLEN
        LDY     FLEN+1
        STX     VARTAB          ;VARTAB := END (*)
        STY     VARTAB+1
LOADF2  JMP     SCRTC1+1        ;CLEAR, RUNC (*)
LOADF3  JMP     DOSERA
;
;FLEN := (Y,X) - TXTTAB, POINTL := TXTTAB, get the name
;
FILPAR  STX     FLEN
        STY     FLEN+1
        LDX     TXTTAB
        LDY     TXTTAB+1
        STX     POINTL
        STY     POINTH
        SEC
        LDA     FLEN
        SBC     POINTL
        STA     FLEN
        LDA     FLEN+1
        SBC     POINTH
        STA     FLEN+1
;
;Get a file name (string or number) into BUF, $00 at the
;end; returns Y = low, A = high of BUF
;
GETFN   JSR     CHRGOT
        JSR     FRMEVL
        BIT     VALTYP
        BMI     GETFN1
        JSR     FOUT
        JSR     STRLIT
GETFN1  JSR     FREFAC
        TAX
        LDY     #$00
GETFN2  LDA     (INDEX1),Y
        INY
        STA     BUF-1,Y
        DEX
        BPL     GETFN2
        LDA     #$00
        STA     BUF-1,Y
        LDY     #BUF&$FF
        LDA     #BUF/256
        RTS
;
;CREATE "name"
;
CREATE  JSR     GETFN
        LDX     #$E1
        JSR     FCREAT
        BCS     OPEN7
        JSR     FCLOSE
        BCS     OPEN7
        LDA     #$C0
        JMP     DOSC65
;
;OPEN #n[,record length];"name"   (n = 1..9)
;
OPEN    CMP     #'#'
        BEQ     OPEN1
        LDX     #$87            ;ERROR $87 (*)
        BNE     OPEN3
OPEN1   JSR     CHRGET
        JSR     GETBYT
        BEQ     OPEN2
        CPX     #$01            ;CHANNEL 1-9 (*)
        BMI     OPEN9
        CPX     #$0A
        BPL     OPEN9
        TXA
        PHA
        JSR     LSTINI
        CMP     #','
        BEQ     OPEN4
        CMP     #$3B
        BNE     OPEN2
        LDA     #$00            ;NO RECORD LENGTH (*)
        STA     TMPD0
        STA     TMPD0+2
        BEQ     OPEN6
OPEN2   PLA
        LDX     #$84            ;ERROR $84 (*)
OPEN3   JMP     DOSERR
OPEN4   JSR     CHRGET
        JSR     FRMNUM
        JSR     GETADR
        LDA     LINNUM
        LDY     LINNUM+1
        CPY     #$10            ;LESS THAN 4096? (*)
        BMI     OPEN5
        LDX     #$92            ;ERROR $92 (*)
        JMP     DOSERR
OPEN5   STA     TMPD0
        STY     TMPD0+2
OPEN6   JSR     CHRGET
        JSR     GETFN
        LDX     #$91            ;OPEN (*)
        JSR     FOPEN
        BCC     OPEN8
        TAX
        PLA
        TXA
OPEN7   JMP     DOSERA
OPEN8   PLA
        ASL     A               ;FILTAB+4*N := HANDLE, RECORD LENGTH (*)
        ASL     A
        TAY
        TXA
        STA     FILTAB,Y
        LDA     TMPD0+2
        STA     FILTAB+1,Y
        LDA     TMPD0
        STA     $0302,Y
        LDA     #$00
        STA     IOMODE
        RTS
OPEN9   JMP     FCERR
;
;CLOSE [#n]
;
CLOSE   BEQ     CLOSE5          ;ALL (*)
        CMP     #'#'
        BEQ     CLOSE1
        LDX     #$87            ;ERROR $87 (*)
        BNE     CLOSE2
CLOSE1  JSR     CHRGET
        JSR     GETBYT
        TXA
        JSR     FINDCH
        BCC     CLOSE3
CLOSE2  JMP     DOSERR
CLOSE3  STY     TMPD0+2
        STA     TMPD0+1
        TAX
        LDA     IOMODE          ;PRINT# TO A SEQUENTIAL FILE? (*)
        CMP     #$01
        BNE     CLOSE4
        LDA     RECLEN
        CLC
        ADC     RECLEN+1
        BNE     CLOSE4
        LDA     #$00            ;WRITE A $00 AT THE END (*)
        JSR     FPUTC
        BCS     DEL1
CLOSE4  LDX     TMPD0+1         ;CLOSE (*)
        JSR     FCLOSE
        BCS     DEL1
        LDY     TMPD0+2
        LDA     #$00            ;FREE THE CHANNEL (*)
        STA     FILTAB,Y
        STA     IOMODE
        JMP     IORST
CLOSE5  JMP     CLOALL
;
;DEL "name": delete a file
;
DEL     JSR     GETFN
        LDX     #$21
        JSR     FOPEN
        BCS     DEL1
        JSR     FDEL
        BCS     DEL1
        RTS
DEL1    JMP     DOSERA
;
;Find channel A: sets IOCHN and RECLEN; C = 1, X = $30 if the
;channel is not open
;
FINDCH  CMP     #CONCH
        BEQ     FINDC5
        CMP     #PRTCH
        BEQ     FINDC5
        ASL     A
        ASL     A
        TAY
        LDA     FILTAB,Y
        BNE     FINDC1
        LDX     #$30            ;ERROR $30 (*)
        SEC
        BCS     FINDC3
FINDC1  STA     IOCHN
        BEQ     FINDC4
        PHA
        LDA     FILTAB+1,Y
        STA     RECLEN+1
        LDA     $0302,Y
        STA     RECLEN
        PLA
FINDC2  CLC
FINDC3  RTS
FINDC4  JMP     IORST1
FINDC5  STA     IOCHN
        LDA     #$00
        STA     RECLEN
        STA     RECLEN+1
        STA     IOMODE
        BEQ     FINDC2
;
;unused: hexadecimal digit conversion
;
        .BYTE   $49,$30         ;EOR #$30
        .BYTE   $C9,$0A         ;CMP #$0A
        .BYTE   $90,$06         ;BCC $4D06
        .BYTE   $69,$88         ;ADC #$88
        .BYTE   $C9,$FA         ;CMP #$FA
        .BYTE   $90,$04         ;BCC $4D0A
FINDC6  .BYTE   $29,$0F         ;AND #$0F
        .BYTE   $38             ;SEC
        .BYTE   $60             ;RTS
FINDC7  .BYTE   $E9,$88         ;SBC #$88
        .BYTE   $49,$30         ;EOR #$30
        .BYTE   $18             ;CLC
        .BYTE   $60             ;RTS
;
;RESUME ["label"]: without a label continue with the line
;after the error
;
RESUM   BEQ     RESUM1
        JMP     GOTO            ;RESUME "label" (*)
RESUM1  JSR     RESUME          ;STACK AS IT WAS (*)
        STX     STKSAV
        LDA     TXTPTR          ;SKIP THE LINE OF THE ERROR (*)
        ADC     #$04
        STA     TXTPTR
RESUM2  JSR     CHRGET
        BNE     RESUM2
        JMP     NOTOL3          ;CONTINUE (*)
;
;Close all files, clear the channel table
;
CLOALL  JSR     CLSALL
CLRTAB  LDY     #$00            ;ONLY CLEARS FILTAB (Y = 0, DEY, BPL) (*)
CLRTB1  STA     FILTAB,Y
        DEY
        BPL     CLRTB1
        RTS
;
;DOS65 error X: to ONERR, or print "Error " and the DOS65
;message, close all files
;
DOSERR  BIT     ERRFLG
        BPL     DOSER1
        TXA
        JSR     DOSC47
        TAX
        JMP     ONERRX          ;ONERR (*)
DOSER1  TXA
        PHA
        JSR     IORST           ;CONSOLE (*)
        LDA     #ERRTXT&$FF
        LDY     #ERRTXT/256
        JSR     STROUT
        PLA
        JSR     PRTERR          ;DOS65 MESSAGE (*)
        JSR     CLOALL
        JMP     ERRFIN1         ;" IN" LINE, READY (*)
ERRTXT  .TEXT   "Error "
        .BYTE   $00
;
;DOS65 error in A
;
DOSERA  TAX
        JMP     DOSERR
;
;unused: remains of the source text of this version
;
        .TEXT   "ile=console"
        .BYTE   $0D,$09
        .TEXT   "lda"
        .BYTE   $09
        .TEXT   "#0"
        .BYTE   $0D,$09
        .TEXT   "sta"
        .BYTE   $09
        .TEXT   "autfl"
        .BYTE   $09,$09,$3B
        .TEXT   "reset autonumber flag"
        .BYTE   $0D,$09
        .TEXT   "jsr"
        .BYTE   $09
        .TEXT   "cloall"
        .BYTE   $09,$09,$3B
        .TEXT   "close all files"
        .BYTE   $0D,$09
        .TEXT   "lda"
        .BYTE   $09
        .TEXT   "#iobuf&255"
        .BYTE   $0D,$09
        .TEXT   "ldy"
        .BYTE   $09
        .TEXT   "#iobu"
;
;Echo a key; backspace erases the character on the screen
;
ECHO    CMP     BSCHR           ;BACKSPACE? (*)
        BEQ     ECHO1
        JMP     CONOUT
ECHO1   TXA                     ;NOTHING TO ERASE (*)
        BPL     ECHO2
        LDA     BSCHR
        RTS
ECHO2   LDA     #$08            ;BACKSPACE, SPACE, BACKSPACE (*)
        JSR     CONOUT
        LDA     #$20
        JSR     CONOUT
        LDA     #$08
        JSR     CONOUT
        LDA     BSCHR
        RTS
;
;unused: remains of the source text
;
        .TEXT   "o buffer klaar"
        .BYTE   $0D,$09
        .TEXT   "s"
        .END
