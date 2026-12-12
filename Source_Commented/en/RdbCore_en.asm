; =====================================================================
;  RdbCore.asm - the storage core of the Window_tabs DB, file format v1
;  (specification: the document "Window_tabs DB File Format v1")
;  A separate module. Build: jwasm -q -e500 -Cp -zt0 -omf -FoRdbCore.obj RdbCore.asm
;  and add RdbCore.obj to the link (the kernel32 import is shared with Window_tabs).
;  All procedures are stdcall; EBX/ESI/EDI are preserved; the result is returned in EAX.
;  Error codes: 0=OK 1=memory 2=file creation 3=read 4=write 5=format
;   6=CRC 7=file newer than the program 8=no file 9=write verification 10=rename
;   11=argument.  The file size in this version of the module is up to 2 GB.
;
;  LIFE CYCLE
;   DbInit()                    - once at startup
;   DbSetPath(pszPath)          - the full path of the working file (.tmp .bak next to it)
;   DbLoad()                    - load the best of .rdb/.tmp/.bak; 8 = no file
;   DbSave(bClean)              - a safe save (tmp + verification + .bak);
;                                 bClean=1 on a normal exit
;   DbReset()                   - clear memory (a new empty DB; then DbSave)
;   DbLoadedFrom()              - 0=.rdb 1=.tmp 2=.bak -1=not loaded
;  TABLES AND RECORD STREAMS
;   DbCreateTable(tid,pszName,ver,pTail,tailLen) -> index or -1
;   DbFindTable(tid) -> index or -1;  DbTableCount();  DbTblInfo(idx,pTid,pVer)
;   DbTblSetTail(idx,ver,pTail,tailLen)  - the description of fields/indexes (migrations)
;   DbTblAppend(idx,pRec,len) -> the offset of the record in the stream or -1
;                                (the first 4 bytes of the record = len)
;   DbTblTail(idx)/DbTblTailLen(idx) - the pointer and the length of the table schema "tail"
;   DbTblPtr/DbTblLen/DbTblCount/DbTblDead(idx)
;   DbTblNext(idx,off) -> the offset of the next record or -1
;   DbTblKill(idx,off)          - mark a record as deleted (0=ok 1=already deleted)
;   DbTblCompact(idx) -> the number of discarded records; THE OFFSETS OF LIVE RECORDS
;                        CHANGE - the caller rebuilds the indexes
;   DbNextId(idx) -> a new ID (node<<24 | number) or 0 when exhausted
;   DbSetNode(n)  DbGetNode()  DbSetSchemaVer(v)  DbGetSchemaVer()
;   DbGetGeneration() DbGetFlags()  DbCrc32(p,n)
; =====================================================================
.386
.model flat, stdcall
option casemap:none
option noscoped

extrn GetProcessHeap:proc
extrn HeapAlloc:proc
extrn HeapReAlloc:proc
extrn HeapFree:proc
extrn CreateFileA:proc
extrn ReadFile:proc
extrn WriteFile:proc
extrn SetFilePointer:proc
extrn GetFileSize:proc
extrn CloseHandle:proc
extrn FlushFileBuffers:proc
extrn MoveFileExA:proc
extrn GetFileAttributesA:proc
extrn GetSystemTimeAsFileTime:proc



public DbInit, DbReset, DbSetPath, DbSetNode, DbSetSchemaVer, DbGetGeneration
public DbGetNode, DbGetFlags, DbGetSchemaVer, DbLoadedFrom
public DbCreateTable, DbFindTable, DbTableCount, DbTblInfo, DbTblSetTail
public DbTblAppend, DbTblPtr, DbTblLen, DbTblCount, DbTblDead, DbTblKill
public DbTblNext, DbTblCompact, DbNextId, DbTblTail, DbTblTailLen
public DbSave, DbLoad, DbCrc32

PAGE_SIZE   equ 4096
PAGE_PAY    equ 4080
FAT_E       equ 1019
PG_FAT      equ 1
PG_CAT      equ 2
PG_DATA     equ 3
FAT_SYS     equ 0FFFFFFFEh
FAT_END     equ 0FFFFFFFFh
WBUF_PAGES  equ 64
TBL_SIZE    equ 308
T_TID       equ 0
T_VER       equ 4
T_FIRST     equ 8
T_NPAGES    equ 12
T_COUNT     equ 16
T_DEAD      equ 20
T_NSEQ      equ 24
T_SPTR      equ 28
T_SLEN      equ 32
T_SCAP      equ 36
T_TAILP     equ 40
T_TAILL     equ 44
T_NAMEL     equ 48
T_NAME      equ 52

E_OK        equ 0
E_MEM       equ 1
E_OPEN      equ 2
E_READ      equ 3
E_WRITE     equ 4
E_FORMAT    equ 5
E_CRC       equ 6
E_NEWER     equ 7
E_NOFILE    equ 8
E_VERIFY    equ 9
E_RENAME    equ 10
E_ARG       equ 11

.data
hHeap       dd 0
tblArr      dd 0
tblCnt      dd 0
tblCap      dd 0
gGenLo      dd 0
gGenHi      dd 0
gNode       db 0
gFlags      db 0
            dw 0
gSchema     dd 1
gCreLo      dd 0
gCreHi      dd 0
gSavLo      dd 0
gSavHi      dd 0
gBuild      dd 10493
gLoadFrom   dd -1
crcReady    dd 0
rdPos       dd -1
wrErr       dd 0
wbuf        dd 0
wbufUsed    dd 0
wbufH       dd 0
pathBase    db 264 dup(0)
pathTmp     db 272 dup(0)
pathBak     db 272 dup(0)
sufTmp      db ".tmp",0
sufBak      db ".bak",0
zero4       dd 0

.data?
crcTab      dd 256 dup(?)

.code

; ---------------------------------------------------------------- memory
; Allocate a zeroed block in the process heap. EAX = pointer or 0.
MemAlloc proc dwSize:dword
    cmp hHeap, 0
    jne MemAlloc_el1
    call GetProcessHeap
        mov hHeap, eax
MemAlloc_el1:
MemAlloc_en1:
    push dwSize
    push 8
    push hHeap
    call HeapAlloc
    ret
MemAlloc endp

; Free a block (a null pointer is allowed).
MemFree proc p:dword
    cmp p, 0
    je MemFree_el2
    push p
    push 0
    push hHeap
    call HeapFree
MemFree_el2:
MemFree_en2:
    ret
MemFree endp

; ---------------------------------------------------------------- CRC32
; Build the CRC32 table (polynomial 0EDB88320h, as in ZIP/PNG).
CrcInit proc uses ebx
    xor ebx, ebx
CrcInit_n:
    mov eax, ebx
    mov ecx, 8
CrcInit_b:
    shr eax, 1
    jnc CrcInit_s
    xor eax, 0EDB88320h
CrcInit_s:
    dec ecx
    jnz CrcInit_b
    mov crcTab[ebx*4], eax
    inc ebx
    cmp ebx, 256
    jb CrcInit_n
    mov crcReady, 1
    ret
CrcInit endp

; Accumulate CRC32: crc - the state (initially -1), p/n - the data. Returns the new state.
CrcUpd proc uses esi, crc:dword, p:dword, n:dword
    mov eax, crc
    mov esi, p
    mov ecx, n
    test ecx, ecx
    jz CrcUpd_e
CrcUpd_l:
    movzx edx, byte ptr [esi]
    xor dl, al
    shr eax, 8
    xor eax, crcTab[edx*4]
    inc esi
    dec ecx
    jnz CrcUpd_l
CrcUpd_e:
    ret
CrcUpd endp

; CRC32 of a block (equivalent to zlib.crc32). Public: used by tests and cross-checks.
DbCrc32 proc p:dword, n:dword
    cmp crcReady, 0
    jne DbCrc32_el3
    call CrcInit
DbCrc32_el3:
DbCrc32_en3:
    push n
    push p
    push -1
    call CrcUpd
    not eax
    ret
DbCrc32 endp

; CRC32 of a page: bytes 0..11, four zeros in place of the CRC field, bytes 16..4095.
PageCrc proc pPage:dword
    local crcv:dword
    push 12
    push pPage
    push -1
    call CrcUpd
    mov crcv, eax
    push 4
    push offset zero4
    push crcv
    call CrcUpd
    mov crcv, eax
    mov edx, pPage
    add edx, 16
    push PAGE_PAY
    push edx
    push crcv
    call CrcUpd
    not eax
    ret
PageCrc endp

; ---------------------------------------------------------------- page building
; Build a page: the header (type, owner, number in the chain, used) + data + CRC.
PageBuild proc uses esi edi, pDst:dword, ptype:dword, tid:dword, seq:dword, pSrc:dword, used:dword
    mov edi, pDst
    xor eax, eax
    mov ecx, 1024
    rep stosd
    mov edi, pDst
    mov eax, ptype
    mov [edi], al
    mov eax, tid
    mov [edi+2], ax
    mov eax, seq
    mov [edi+4], eax
    mov eax, used
    mov [edi+8], eax
    mov esi, pSrc
    test esi, esi
    jz PageBuild_nc
    lea edi, [edi+16]
    mov ecx, used
    rep movsb
PageBuild_nc:
    push pDst
    call PageCrc
    mov edx, pDst
    mov [edx+12], eax
    xor eax, eax
    ret
PageBuild endp

; Build a page of the allocation table: the header, the number of the next FAT page, 1019 cells.
FatPageBuild proc uses esi edi, pDst:dword, idx:dword, nextFat:dword, pEnt:dword
    mov edi, pDst
    xor eax, eax
    mov ecx, 1024
    rep stosd
    mov edi, pDst
    mov byte ptr [edi], PG_FAT
    mov eax, idx
    mov [edi+4], eax
    mov dword ptr [edi+8], PAGE_PAY
    mov eax, nextFat
    mov [edi+16], eax
    lea edi, [edi+20]
    mov esi, pEnt
    mov ecx, FAT_E
    rep movsd
    push pDst
    call PageCrc
    mov edx, pDst
    mov [edx+12], eax
    xor eax, eax
    ret
FatPageBuild endp

; Build a superblock (section 3 of the specification): fields + CRC32 of bytes 0..123.
SbBuild proc uses edi, pDst:dword, total:dword, nfat:dword, catFirst:dword, catLen:dword, flags:dword, genLo:dword, genHi:dword
    mov edi, pDst
    xor eax, eax
    mov ecx, 1024
    rep stosd
    mov edi, pDst
    mov dword ptr [edi], 042444D52h
    mov word ptr [edi+4], 1
    mov word ptr [edi+6], 1
    mov dword ptr [edi+8], PAGE_SIZE
    mov eax, total
    mov [edi+12], eax
    mov eax, genLo
    mov [edi+16], eax
    mov eax, genHi
    mov [edi+20], eax
    mov dword ptr [edi+24], 2
    mov eax, nfat
    mov [edi+28], eax
    mov eax, catFirst
    mov [edi+32], eax
    mov eax, catLen
    mov [edi+36], eax
    mov eax, gSchema
    mov [edi+40], eax
    mov al, gNode
    mov [edi+44], al
    mov eax, flags
    mov [edi+45], al
    mov eax, gCreLo
    mov [edi+48], eax
    mov eax, gCreHi
    mov [edi+52], eax
    mov eax, gSavLo
    mov [edi+56], eax
    mov eax, gSavHi
    mov [edi+60], eax
    mov eax, gBuild
    mov [edi+64], eax
    mov eax, tblCnt
    mov [edi+68], eax
    push 124
    push pDst
    call DbCrc32
    mov edx, pDst
    mov [edx+124], eax
    xor eax, eax
    ret
SbBuild endp

; ---------------------------------------------------------------- tables in memory
; The address of a table descriptor record by index (or 0 if the index is invalid).
TblAddr proc idx:dword
    mov eax, idx
    cmp eax, tblCnt
    jae TblAddr_bad
    imul eax, eax, TBL_SIZE
    add eax, tblArr
    ret
TblAddr_bad:
    xor eax, eax
    ret
TblAddr endp

; Module startup: the process heap, the CRC table, an empty DB.
DbInit proc
    call GetProcessHeap
    mov hHeap, eax
    call CrcInit
    call DbReset
    xor eax, eax
    ret
DbInit endp

; Clear memory: free the streams and the table descriptions, reset the generation, take the creation time.
DbReset proc uses ebx esi
    local ft[2]:dword
    cmp crcReady, 0
    jne DbReset_el4
    call CrcInit
DbReset_el4:
DbReset_en4:
    xor ebx, ebx
DbReset_l:
    cmp ebx, tblCnt
    jae DbReset_d
    push ebx
    call TblAddr
    mov esi, eax
    push dword ptr [esi+T_SPTR]
    call MemFree
    push dword ptr [esi+T_TAILP]
    call MemFree
    inc ebx
    jmp DbReset_l
DbReset_d:
    push tblArr
    call MemFree
    mov tblArr, 0
    mov tblCnt, 0
    mov tblCap, 0
    mov gGenLo, 0
    mov gGenHi, 0
    mov gFlags, 0
    mov gLoadFrom, -1
    lea eax, ft
    push eax
    call GetSystemTimeAsFileTime
    mov eax, ft[0]
    mov gCreLo, eax
    mov eax, ft[4]
    mov gCreHi, eax
    mov gSavLo, 0
    mov gSavHi, 0
    xor eax, eax
    ret
DbReset endp

; Set the full path of the working file; the .tmp and .bak paths are built from it.
DbSetPath proc uses esi edi, pPath:dword
    mov esi, pPath
    xor ecx, ecx
DbSetPath_c:
    cmp byte ptr [esi+ecx], 0
    je DbSetPath_got
    inc ecx
    cmp ecx, 255
    jb DbSetPath_c
    mov eax, E_ARG
    ret
DbSetPath_got:
    test ecx, ecx
    jz DbSetPath_bad
    inc ecx
    mov edi, offset pathBase
    rep movsb
    ; tmp
    mov esi, offset pathBase
    mov edi, offset pathTmp
DbSetPath_t:
    lodsb
    test al, al
    jz DbSetPath_t2
    stosb
    jmp DbSetPath_t
DbSetPath_t2:
    mov esi, offset sufTmp
DbSetPath_t3:
    lodsb
    stosb
    test al, al
    jnz DbSetPath_t3
    mov esi, offset pathBase
    mov edi, offset pathBak
DbSetPath_b:
    lodsb
    test al, al
    jz DbSetPath_b2
    stosb
    jmp DbSetPath_b
DbSetPath_b2:
    mov esi, offset sufBak
DbSetPath_b3:
    lodsb
    stosb
    test al, al
    jnz DbSetPath_b3
    xor eax, eax
    ret
DbSetPath_bad:
    mov eax, E_ARG
    ret
DbSetPath endp

; The node number (the high byte of the ID). 0 - standalone mode.
DbSetNode proc n:dword
    mov eax, n
    mov gNode, al
    xor eax, eax
    ret
DbSetNode endp

; Read the node number.
DbGetNode proc
    movzx eax, gNode
    ret
DbGetNode endp

; The data model version (SchemaVersion in the superblock).
DbSetSchemaVer proc v:dword
    mov eax, v
    mov gSchema, eax
    xor eax, eax
    ret
DbSetSchemaVer endp

; Read the data model version.
DbGetSchemaVer proc
    mov eax, gSchema
    ret
DbGetSchemaVer endp

; The file generation: grows by 1 on every successful save.
DbGetGeneration proc
    mov eax, gGenLo
    ret
DbGetGeneration endp

; The superblock flags: bit 0 - the file was written on a normal exit.
DbGetFlags proc
    movzx eax, gFlags
    ret
DbGetFlags endp

; Where it was loaded from: 0=.rdb 1=.tmp 2=.bak, -1=not loaded.
DbLoadedFrom proc
    mov eax, gLoadFrom
    ret
DbLoadedFrom endp

; The number of tables in memory.
DbTableCount proc
    mov eax, tblCnt
    ret
DbTableCount endp

; DbCreateTable(tid, pName(asciiz), ver, pTail, tailLen) -> idx / -1
; Create a table: tid, name, schema version, the schema "tail" (fields and indexes as in the catalog). The
;   index or -1.
DbCreateTable proc uses ebx esi edi, tid:dword, pName:dword, ver:dword, pTail:dword, tailLen:dword
    mov esi, pName
    xor ecx, ecx
DbCreateTable_c:
    cmp byte ptr [esi+ecx], 0
    je DbCreateTable_got
    inc ecx
    cmp ecx, 255
    jb DbCreateTable_c
    jmp DbCreateTable_bad
DbCreateTable_got:
    mov ebx, ecx
    push tid
    call DbFindTable
    cmp eax, -1
    jne DbCreateTable_bad
    mov eax, tblCnt
    cmp eax, tblCap
    jb DbCreateTable_room
    mov ecx, tblCap
    add ecx, ecx
    cmp ecx, 8
    jae DbCreateTable_el5
        mov ecx, 8
DbCreateTable_el5:
DbCreateTable_en5:
    mov tblCap, ecx
    imul ecx, ecx, TBL_SIZE
    cmp tblArr, 0
    jne DbCreateTable_el6
    push ecx
    call MemAlloc
    jmp DbCreateTable_en6
DbCreateTable_el6:
    push ecx
    push tblArr
    push 8
    push hHeap
    call HeapReAlloc
DbCreateTable_en6:
    test eax, eax
    jz DbCreateTable_bad
    mov tblArr, eax
DbCreateTable_room:
    push tblCnt
    call TblAddr
    cmp eax, 0
    jne DbCreateTable_el7
        mov eax, tblCnt
        imul eax, eax, TBL_SIZE
        add eax, tblArr
DbCreateTable_el7:
DbCreateTable_en7:
    mov edi, eax
    mov eax, tid
    mov [edi+T_TID], eax
    mov eax, ver
    mov [edi+T_VER], eax
    mov dword ptr [edi+T_NSEQ], 1
    mov [edi+T_NAMEL], ebx
    push edi
    lea edi, [edi+T_NAME]
    mov esi, pName
    mov ecx, ebx
    rep movsb
    pop edi
    mov ecx, tailLen
    test ecx, ecx
    jz DbCreateTable_nt
    push ecx
    push ecx
    call MemAlloc
    pop ecx
    test eax, eax
    jz DbCreateTable_bad
    mov [edi+T_TAILP], eax
    mov [edi+T_TAILL], ecx
    push edi
    mov edi, eax
    mov esi, pTail
    rep movsb
    pop edi
DbCreateTable_nt:
    mov eax, tblCnt
    inc tblCnt
    ret
DbCreateTable_bad:
    mov eax, -1
    ret
DbCreateTable endp

; The index of a table by its number tid, or -1.
DbFindTable proc uses ebx esi, tid:dword
    xor ebx, ebx
DbFindTable_l:
    cmp ebx, tblCnt
    jae DbFindTable_no
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    mov eax, [esi+T_TID]
    cmp eax, tid
    je DbFindTable_yes
    inc ebx
    jmp DbFindTable_l
DbFindTable_yes:
    mov eax, ebx
    ret
DbFindTable_no:
    mov eax, -1
    ret
DbFindTable endp

; DbTblInfo(idx, pTid, pVer) : copies the identifier and the schema version of a table
; The number and the schema version of a table by index (either pointer may be 0).
DbTblInfo proc uses esi, idx:dword, pTid:dword, pVer:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblInfo_bad
    mov esi, eax
    mov edx, pTid
    cmp edx, 0
    je DbTblInfo_el8
        mov eax, [esi+T_TID]
        mov [edx], eax
DbTblInfo_el8:
DbTblInfo_en8:
    mov edx, pVer
    cmp edx, 0
    je DbTblInfo_el9
        mov eax, [esi+T_VER]
        mov [edx], eax
DbTblInfo_el9:
DbTblInfo_en9:
    xor eax, eax
    ret
DbTblInfo_bad:
    mov eax, E_ARG
    ret
DbTblInfo endp

; Replace the version and the schema "tail" of a table (for migrations).
DbTblSetTail proc uses esi edi, idx:dword, ver:dword, pTail:dword, tailLen:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblSetTail_bad
    mov esi, eax
    push dword ptr [esi+T_TAILP]
    call MemFree
    mov dword ptr [esi+T_TAILP], 0
    mov dword ptr [esi+T_TAILL], 0
    mov eax, ver
    mov [esi+T_VER], eax
    mov ecx, tailLen
    test ecx, ecx
    jz DbTblSetTail_ok
    push ecx
    push ecx
    call MemAlloc
    pop ecx
    test eax, eax
    jz DbTblSetTail_mem
    mov [esi+T_TAILP], eax
    mov [esi+T_TAILL], ecx
    mov edi, eax
    mov esi, pTail
    rep movsb
DbTblSetTail_ok:
    xor eax, eax
    ret
DbTblSetTail_mem:
    mov eax, E_MEM
    ret
DbTblSetTail_bad:
    mov eax, E_ARG
    ret
DbTblSetTail endp

; A pointer to the schema "tail" of a table (fields and indexes) in memory, or 0.
DbTblTail proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblTail_e
    mov eax, [eax+T_TAILP]
DbTblTail_e:
    ret
DbTblTail endp

; The length of the schema "tail" of a table.
DbTblTailLen proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblTailLen_e
    mov eax, [eax+T_TAILL]
DbTblTailLen_e:
    ret
DbTblTailLen endp

; ---------------------------------------------------------------- record streams
; DbTblAppend(idx, pRec, len) -> the offset in the stream / -1
; Append a record to the end of the table stream. The first 4 bytes of the record = its length; bit 0 of the
;   flag (byte 12) = the record is deleted. The stream grows by doubling.
DbTblAppend proc uses ebx esi edi, idx:dword, pRec:dword, len:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblAppend_bad
    mov esi, eax
    mov ecx, len
    cmp ecx, 13
    jb DbTblAppend_bad
    mov edx, pRec
    cmp [edx], ecx
    jne DbTblAppend_bad
    mov eax, [esi+T_SLEN]
    add eax, ecx
    jc DbTblAppend_bad
    cmp eax, [esi+T_SCAP]
    jbe DbTblAppend_fit
    mov ebx, [esi+T_SCAP]
    add ebx, ebx
    cmp ebx, 4096
    jae DbTblAppend_el10
        mov ebx, 4096
DbTblAppend_el10:
DbTblAppend_en10:
    cmp ebx, eax
    jae DbTblAppend_el11
        mov ebx, eax
DbTblAppend_el11:
DbTblAppend_en11:
    cmp dword ptr [esi+T_SPTR], 0
    jne DbTblAppend_el12
    push ebx
    call MemAlloc
    jmp DbTblAppend_en12
DbTblAppend_el12:
    push ebx
    push dword ptr [esi+T_SPTR]
    push 0
    push hHeap
    call HeapReAlloc
DbTblAppend_en12:
    test eax, eax
    jz DbTblAppend_bad
    mov [esi+T_SPTR], eax
    mov [esi+T_SCAP], ebx
DbTblAppend_fit:
    mov edi, [esi+T_SPTR]
    add edi, [esi+T_SLEN]
    mov eax, [esi+T_SLEN]
    push eax
    mov ecx, len
    add [esi+T_SLEN], ecx
    mov edx, pRec
    test byte ptr [edx+12], 1
    jnz DbTblAppend_dead
    inc dword ptr [esi+T_COUNT]
    jmp DbTblAppend_cp
DbTblAppend_dead:
    inc dword ptr [esi+T_DEAD]
DbTblAppend_cp:
    push esi
    mov esi, pRec
    rep movsb
    pop esi
    pop eax
    ret
DbTblAppend_bad:
    mov eax, -1
    ret
DbTblAppend endp

; A pointer to the table's record stream.
DbTblPtr proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblPtr_e
    mov eax, [eax+T_SPTR]
DbTblPtr_e:
    ret
DbTblPtr endp

; The length of the table stream in bytes.
DbTblLen proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblLen_e
    mov eax, [eax+T_SLEN]
DbTblLen_e:
    ret
DbTblLen endp

; The number of live records.
DbTblCount proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblCount_e
    mov eax, [eax+T_COUNT]
DbTblCount_e:
    ret
DbTblCount endp

; The number of deleted records (the space is returned by DbTblCompact).
DbTblDead proc idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblDead_e
    mov eax, [eax+T_DEAD]
DbTblDead_e:
    ret
DbTblDead endp

; DbTblKill(idx, off): mark a record as deleted. 0=OK, 1=already deleted, otherwise an error
; Mark a record as deleted (by offset): the flag, the counters. 0=ok, 1=already deleted.
DbTblKill proc uses esi edi, idx:dword, off:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblKill_bad
    mov esi, eax
    mov ecx, off
    lea edx, [ecx+13]
    cmp edx, [esi+T_SLEN]
    ja DbTblKill_bad
    mov edi, [esi+T_SPTR]
    add edi, ecx
    test byte ptr [edi+12], 1
    jnz DbTblKill_was
    or byte ptr [edi+12], 1
    dec dword ptr [esi+T_COUNT]
    inc dword ptr [esi+T_DEAD]
    xor eax, eax
    ret
DbTblKill_was:
    mov eax, 1
    ret
DbTblKill_bad:
    mov eax, E_ARG
    ret
DbTblKill endp

; DbTblNext(idx, off) -> the offset of the next record or -1 (the end)
; The offset of the next record by the length of the current one, or -1 at the end of the stream.
DbTblNext proc uses esi, idx:dword, off:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblNext_end
    mov esi, eax
    mov ecx, off
    lea edx, [ecx+13]
    cmp edx, [esi+T_SLEN]
    ja DbTblNext_end
    mov eax, [esi+T_SPTR]
    mov edx, [eax+ecx]
    cmp edx, 13
    jb DbTblNext_end
    add ecx, edx
    jc DbTblNext_end
    cmp ecx, [esi+T_SLEN]
    jae DbTblNext_end
    mov eax, ecx
    ret
DbTblNext_end:
    mov eax, -1
    ret
DbTblNext endp

; DbTblCompact(idx) -> the number of deleted records (the offsets of live records change!)
; Discard the deleted records by shifting the live ones to the beginning. The offsets of live records CHANGE -
;   rebuild the indexes.
DbTblCompact proc uses ebx esi edi, idx:dword
    local rd:dword, wr:dword, removed:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbTblCompact_zero
    mov esi, eax
    mov rd, 0
    mov wr, 0
    mov removed, 0
DbTblCompact_l:
    mov eax, rd
    cmp eax, [esi+T_SLEN]
    jae DbTblCompact_done
    mov edi, [esi+T_SPTR]
    add edi, eax
    mov ebx, [edi]
    cmp ebx, 13
    jb DbTblCompact_done
    test byte ptr [edi+12], 1
    jnz DbTblCompact_skip
    mov eax, wr
    cmp eax, rd
    je DbTblCompact_keep
    push esi
    mov esi, edi
    mov edi, [esp]
    mov edi, [edi+T_SPTR]
    add edi, wr
    mov ecx, ebx
    rep movsb
    pop esi
DbTblCompact_keep:
    add wr, ebx
    jmp DbTblCompact_next
DbTblCompact_skip:
    inc removed
DbTblCompact_next:
    add rd, ebx
    jmp DbTblCompact_l
DbTblCompact_done:
    mov eax, wr
    mov [esi+T_SLEN], eax
    mov dword ptr [esi+T_DEAD], 0
    mov eax, removed
    ret
DbTblCompact_zero:
    xor eax, eax
    ret
DbTblCompact endp

; DbNextId(idx) -> a new ID (node<<24 | sequence) or 0
; Issue a new ID: the node in the high byte, the sequence number in the low 24 bits; 0 when exhausted.
DbNextId proc uses esi, idx:dword
    push idx
    call TblAddr
    test eax, eax
    jz DbNextId_z
    mov esi, eax
    mov eax, [esi+T_NSEQ]
    cmp eax, 0FFFFFFh
    ja DbNextId_z
    inc dword ptr [esi+T_NSEQ]
    movzx edx, gNode
    shl edx, 24
    or eax, edx
    ret
DbNextId_z:
    xor eax, eax
    ret
DbNextId endp

; ---------------------------------------------------------------- catalog
; The size of the schema catalog in bytes (2 + 29 + name + tail for each table).
CatSize proc uses ebx esi
    mov eax, 2
    xor ebx, ebx
CatSize_l:
    cmp ebx, tblCnt
    jae CatSize_d
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    add eax, 29
    add eax, [esi+T_NAMEL]
    add eax, [esi+T_TAILL]
    inc ebx
    jmp CatSize_l
CatSize_d:
    ret
CatSize endp

; Write the schema catalog into a buffer (section 6 of the specification). Returns the length.
CatSerialize proc uses ebx esi edi, pDst:dword
    mov edi, pDst
    mov eax, tblCnt
    stosw
    xor ebx, ebx
CatSerialize_l:
    cmp ebx, tblCnt
    jae CatSerialize_d
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    mov eax, [esi+T_TID]
    stosw
    mov eax, [esi+T_NAMEL]
    stosb
    push esi
    mov ecx, [esi+T_NAMEL]
    lea esi, [esi+T_NAME]
    rep movsb
    pop esi
    mov eax, [esi+T_VER]
    stosw
    mov eax, [esi+T_FIRST]
    stosd
    mov eax, [esi+T_SLEN]
    stosd
    xor eax, eax
    stosd
    mov eax, [esi+T_COUNT]
    stosd
    mov eax, [esi+T_DEAD]
    stosd
    mov eax, [esi+T_NSEQ]
    stosd
    mov ecx, [esi+T_TAILL]
    push esi
    mov esi, [esi+T_TAILP]
    rep movsb
    pop esi
    inc ebx
    jmp CatSerialize_l
CatSerialize_d:
    mov eax, edi
    sub eax, pDst
    ret
CatSerialize endp

; the length of the "tail" (the description of fields and indexes) in p..lim, or -1
; The length of the schema "tail" (fields, indexes) by the catalog format, or -1 if corrupted; the bounds are
;   checked.
CatTailLen proc uses ebx esi edi, p:dword, lim:dword
    mov esi, p
    mov edi, lim
    lea eax, [esi+2]
    cmp eax, edi
    ja CatTailLen_bad
    movzx ebx, word ptr [esi]
    add esi, 2
CatTailLen_f:
    test ebx, ebx
    jz CatTailLen_idx
    lea eax, [esi+3]
    cmp eax, edi
    ja CatTailLen_bad
    movzx eax, byte ptr [esi+2]
    lea esi, [esi+3+eax]
    lea eax, [esi+12]
    cmp eax, edi
    ja CatTailLen_bad
    add esi, 12
    dec ebx
    jmp CatTailLen_f
CatTailLen_idx:
    lea eax, [esi+2]
    cmp eax, edi
    ja CatTailLen_bad
    movzx ebx, word ptr [esi]
    add esi, 2
CatTailLen_i:
    test ebx, ebx
    jz CatTailLen_ok
    lea eax, [esi+3]
    cmp eax, edi
    ja CatTailLen_bad
    movzx eax, byte ptr [esi+2]
    lea esi, [esi+3+eax]
    lea eax, [esi+2]
    cmp eax, edi
    ja CatTailLen_bad
    movzx eax, byte ptr [esi+1]
    lea esi, [esi+2+eax*2]
    cmp esi, edi
    ja CatTailLen_bad
    dec ebx
    jmp CatTailLen_i
CatTailLen_ok:
    mov eax, esi
    sub eax, p
    ret
CatTailLen_bad:
    mov eax, -1
    ret
CatTailLen endp

; ---------------------------------------------------------------- file writing
; Flush the write buffer to the file; on an error it sets wrErr.
Flush proc
    local written:dword
    cmp wrErr, 0
    jne Flush_ret
    cmp wbufUsed, 0
    je Flush_ret
    lea eax, written
    push 0
    push eax
    push wbufUsed
    push wbuf
    push wbufH
    call WriteFile
    test eax, eax
    jz Flush_err
    mov eax, written
    cmp eax, wbufUsed
    jne Flush_err
    jmp Flush_ret
Flush_err:
    mov wrErr, 1
Flush_ret:
    mov wbufUsed, 0
    mov eax, wrErr
    ret
Flush endp

; Put a page into the write buffer (the buffer = 64 pages, flushed when full).
PutPage proc uses esi edi, pPage:dword
    cmp wrErr, 0
    je PutPage_el13
        mov eax, wrErr
        ret
PutPage_el13:
PutPage_en13:
    mov edi, wbuf
    add edi, wbufUsed
    mov esi, pPage
    mov ecx, 1024
    rep movsd
    add wbufUsed, PAGE_SIZE
    cmp wbufUsed, WBUF_PAGES*PAGE_SIZE
    jb PutPage_el14
    call Flush
PutPage_el14:
PutPage_en14:
    mov eax, wrErr
    ret
PutPage endp

; DbSave(bClean) -> the error code
; A safe save: layout -> the .tmp file -> flush to disk -> verification by ParseFile (mode 2) -> .rdb becomes
;   .bak -> .tmp becomes .rdb. On any error the working file stays intact and the generation does not grow.
DbSave proc uses ebx esi edi, bClean:dword
    local ntab:dword, catLen:dword, ncat:dword, nfat:dword, total:dword, sumTab:dword
    local catFirst:dword, catBuf:dword, fatArr:dword, pg:dword, hF:dword, rc:dword
    local newLo:dword, newHi:dword, flg:dword, ft[2]:dword, i:dword, j:dword, nxt:dword
    mov rc, E_MEM
    mov catBuf, 0
    mov fatArr, 0
    mov pg, 0
    mov wbuf, 0
    mov hF, -1
    mov wrErr, 0
    mov wbufUsed, 0
    cmp pathBase, 0
    jne DbSave_pathok
    mov rc, E_ARG
    jmp DbSave_exit
DbSave_pathok:
    mov eax, gGenLo
    mov edx, gGenHi
    add eax, 1
    adc edx, 0
    mov newLo, eax
    mov newHi, edx
    mov flg, 0
    cmp bClean, 0
    je DbSave_nf
    mov flg, 1
DbSave_nf:
    ; --- layout
    mov sumTab, 0
    xor ebx, ebx
DbSave_lt:
    cmp ebx, tblCnt
    jae DbSave_lt2
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    mov eax, [esi+T_SLEN]
    add eax, PAGE_PAY-1
    xor edx, edx
    mov ecx, PAGE_PAY
    div ecx
    test eax, eax
    jnz DbSave_np
    mov eax, 1
DbSave_np:
    mov [esi+T_NPAGES], eax
    add sumTab, eax
    inc ebx
    jmp DbSave_lt
DbSave_lt2:
    call CatSize
    mov catLen, eax
    add eax, PAGE_PAY-1
    xor edx, edx
    mov ecx, PAGE_PAY
    div ecx
    mov ncat, eax
    mov nfat, 1
DbSave_nfl:
    mov eax, nfat
    add eax, 2
    add eax, ncat
    add eax, sumTab
    mov total, eax
    add eax, FAT_E-1
    xor edx, edx
    mov ecx, FAT_E
    div ecx
    cmp eax, nfat
    jbe DbSave_nfd
    mov nfat, eax
    jmp DbSave_nfl
DbSave_nfd:
    mov eax, nfat
    add eax, 2
    mov catFirst, eax
    add eax, ncat
    mov nxt, eax
    xor ebx, ebx
DbSave_ass:
    cmp ebx, tblCnt
    jae DbSave_ass2
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    mov eax, nxt
    mov [esi+T_FIRST], eax
    add eax, [esi+T_NPAGES]
    mov nxt, eax
    inc ebx
    jmp DbSave_ass
DbSave_ass2:
    ; --- buffers
    push catLen
    call MemAlloc
    mov catBuf, eax
    test eax, eax
    jz DbSave_exit
    push catBuf
    call CatSerialize
    mov eax, nfat
    imul eax, eax, FAT_E*4
    push eax
    call MemAlloc
    mov fatArr, eax
    test eax, eax
    jz DbSave_exit
    push PAGE_SIZE
    call MemAlloc
    mov pg, eax
    test eax, eax
    jz DbSave_exit
    push WBUF_PAGES*PAGE_SIZE
    call MemAlloc
    mov wbuf, eax
    test eax, eax
    jz DbSave_exit
    ; --- FAT
    mov edi, fatArr
    mov dword ptr [edi], FAT_SYS
    mov dword ptr [edi+4], FAT_SYS
    xor ebx, ebx
DbSave_fs:
    cmp ebx, nfat
    jae DbSave_fs2
    mov dword ptr [edi+8+ebx*4], FAT_SYS
    inc ebx
    jmp DbSave_fs
DbSave_fs2:
    mov esi, catFirst
    mov ecx, ncat
    call ChainSet
    xor ebx, ebx
DbSave_fc:
    cmp ebx, tblCnt
    jae DbSave_fc2
    imul eax, ebx, TBL_SIZE
    add eax, tblArr
    mov esi, [eax+T_FIRST]
    mov ecx, [eax+T_NPAGES]
    call ChainSet
    inc ebx
    jmp DbSave_fc
DbSave_fc2:
    ; --- time and file
    lea eax, ft
    push eax
    call GetSystemTimeAsFileTime
    mov eax, ft[0]
    mov gSavLo, eax
    mov eax, ft[4]
    mov gSavHi, eax
    push 0
    push 80h
    push 2
    push 0
    push 0
    push 40000000h
    push offset pathTmp
    call CreateFileA
    mov hF, eax
    mov wbufH, eax
    cmp eax, -1
    jne DbSave_opened
    mov rc, E_OPEN
    jmp DbSave_exit
DbSave_opened:
    push newHi
    push newLo
    push flg
    push catLen
    push catFirst
    push nfat
    push total
    push pg
    call SbBuild
    push pg
    call PutPage
    push pg
    call PutPage
    mov i, 0
DbSave_wf:
    mov eax, i
    cmp eax, nfat
    jae DbSave_wc
    mov ecx, FAT_E*4
    imul ecx, eax
    add ecx, fatArr
    mov edx, eax
    inc edx
    cmp edx, nfat
    jb DbSave_hasnx
    mov edx, FAT_END
    jmp DbSave_bf
DbSave_hasnx:
    add edx, 2
DbSave_bf:
    push ecx
    push edx
    push i
    push pg
    call FatPageBuild
    push pg
    call PutPage
    inc i
    jmp DbSave_wf
DbSave_wc:
    mov i, 0
DbSave_wc1:
    mov eax, i
    cmp eax, ncat
    jae DbSave_wt
    imul ecx, eax, PAGE_PAY
    mov edx, catLen
    sub edx, ecx
    cmp edx, PAGE_PAY
    jbe DbSave_c2
    mov edx, PAGE_PAY
DbSave_c2:
    add ecx, catBuf
    push edx
    push ecx
    push i
    push 0
    push PG_CAT
    push pg
    call PageBuild
    push pg
    call PutPage
    inc i
    jmp DbSave_wc1
DbSave_wt:
    xor ebx, ebx
DbSave_wt1:
    cmp ebx, tblCnt
    jae DbSave_wend
    imul esi, ebx, TBL_SIZE
    add esi, tblArr
    mov j, 0
DbSave_wt2:
    mov eax, j
    cmp eax, [esi+T_NPAGES]
    jae DbSave_wt3
    imul ecx, eax, PAGE_PAY
    mov edx, [esi+T_SLEN]
    cmp edx, ecx
    jbe DbSave_empty
    sub edx, ecx
    cmp edx, PAGE_PAY
    jbe DbSave_c3
    mov edx, PAGE_PAY
DbSave_c3:
    add ecx, [esi+T_SPTR]
    jmp DbSave_bp
DbSave_empty:
    xor edx, edx
    xor ecx, ecx
DbSave_bp:
    push edx
    push ecx
    push j
    push dword ptr [esi+T_TID]
    push PG_DATA
    push pg
    call PageBuild
    push pg
    call PutPage
    inc j
    jmp DbSave_wt2
DbSave_wt3:
    inc ebx
    jmp DbSave_wt1
DbSave_wend:
    call Flush
    cmp wrErr, 0
    jne DbSave_werr
    push hF
    call FlushFileBuffers
    test eax, eax
    jz DbSave_werr
    push hF
    call CloseHandle
    mov hF, -1
    ; --- verification of what was written
    push 0
    push 2
    push offset pathTmp
    call ParseFile
    test eax, eax
    jz DbSave_vok
    mov rc, E_VERIFY
    jmp DbSave_exit
DbSave_vok:
    ; --- swap: .rdb -> .bak, .tmp -> .rdb
    push offset pathBase
    call GetFileAttributesA
    cmp eax, -1
    je DbSave_nobase
    push 1
    push offset pathBak
    push offset pathBase
    call MoveFileExA
    test eax, eax
    jnz DbSave_nobase
    mov rc, E_RENAME
    jmp DbSave_exit
DbSave_nobase:
    push 1
    push offset pathBase
    push offset pathTmp
    call MoveFileExA
    test eax, eax
    jnz DbSave_done
    mov rc, E_RENAME
    jmp DbSave_exit
DbSave_done:
    mov eax, newLo
    mov gGenLo, eax
    mov eax, newHi
    mov gGenHi, eax
    mov eax, flg
    mov gFlags, al
    mov rc, E_OK
    jmp DbSave_exit
DbSave_werr:
    mov rc, E_WRITE
DbSave_exit:
    cmp hF, -1
    je DbSave_el15
    push hF
    call CloseHandle
DbSave_el15:
DbSave_en15:
    push catBuf
    call MemFree
    push fatArr
    call MemFree
    push pg
    call MemFree
    push wbuf
    call MemFree
    mov wbuf, 0
    mov eax, rc
    ret
DbSave endp

; a local helper: ESI=the first page, ECX=the count, EDI=fatArr (used by DbSave)
; Write a chain into the FAT: ESI=the first page, ECX=the number of pages, EDI=the FAT array.
ChainSet proc
    push ebx
    xor ebx, ebx
ChainSet_c:
    cmp ebx, ecx
    jae ChainSet_e
    lea eax, [esi+ebx+1]
    lea edx, [ebx+1]
    cmp edx, ecx
    jb ChainSet_s
    mov eax, FAT_END
ChainSet_s:
    lea edx, [esi+ebx]
    mov [edi+edx*4], eax
    inc ebx
    jmp ChainSet_c
ChainSet_e:
    pop ebx
    ret
ChainSet endp

; ---------------------------------------------------------------- file reading
; Read page n of the file (positioning is skipped during sequential reading).
ReadPage proc hF:dword, n:dword, buf:dword
    local got:dword
    mov eax, n
    cmp eax, rdPos
    je ReadPage_rd
    mov edx, eax
    shl edx, 12
    push 0
    push 0
    push edx
    push hF
    call SetFilePointer
    cmp eax, -1
    je ReadPage_err
ReadPage_rd:
    lea eax, got
    push 0
    push eax
    push PAGE_SIZE
    push buf
    push hF
    call ReadFile
    test eax, eax
    jz ReadPage_err
    cmp got, PAGE_SIZE
    jne ReadPage_err
    mov eax, n
    inc eax
    mov rdPos, eax
    xor eax, eax
    ret
ReadPage_err:
    mov rdPos, -1
    mov eax, E_READ
    ret
ReadPage endp

; page check: type, owner, sequence number, CRC. 0 = OK
; Check a page: CRC, type, owner, sequence number, the "used" field <= 4080.
CheckPage proc uses esi, pPage:dword, ptype:dword, tid:dword, seq:dword
    mov esi, pPage
    push esi
    call PageCrc
    cmp eax, [esi+12]
    jne CheckPage_crc
    movzx eax, byte ptr [esi]
    cmp eax, ptype
    jne CheckPage_fmt
    movzx eax, word ptr [esi+2]
    cmp eax, tid
    jne CheckPage_fmt
    mov eax, [esi+4]
    cmp eax, seq
    jne CheckPage_fmt
    cmp dword ptr [esi+8], PAGE_PAY
    ja CheckPage_fmt
    xor eax, eax
    ret
CheckPage_crc:
    mov eax, E_CRC
    ret
CheckPage_fmt:
    mov eax, E_FORMAT
    ret
CheckPage endp

; reading a stream along a FAT chain; dst may be 0 (check only)
; Read a stream along a FAT chain checking every page; dst=0 - check only.
ReadStream proc uses ebx esi edi, hF:dword, fat:dword, total:dword, first:dword, len:dword, ptype:dword, tid:dword, dst:dword, work:dword
    local got:dword, seq:dword, n:dword
    mov got, 0
    mov seq, 0
    mov eax, first
    mov n, eax
ReadStream_l:
    mov eax, n
    cmp eax, 2
    jb ReadStream_fmt
    cmp eax, total
    jae ReadStream_fmt
    push work
    push n
    push hF
    call ReadPage
    test eax, eax
    jnz ReadStream_ret
    push seq
    push tid
    push ptype
    push work
    call CheckPage
    test eax, eax
    jnz ReadStream_ret
    mov esi, work
    mov ecx, [esi+8]
    mov eax, got
    add eax, ecx
    jc ReadStream_fmt
    cmp eax, len
    ja ReadStream_fmt
    cmp dst, 0
    je ReadStream_nocp
    mov edi, dst
    add edi, got
    lea esi, [esi+16]
    rep movsb
ReadStream_nocp:
    mov esi, work
    mov eax, [esi+8]
    add got, eax
    inc seq
    mov eax, seq
    cmp eax, total
    ja ReadStream_fmt
    mov edx, n
    mov eax, fat
    mov eax, [eax+edx*4]
    mov n, eax
    cmp eax, FAT_END
    je ReadStream_end
    cmp dword ptr [esi+8], PAGE_PAY
    jne ReadStream_fmt
    jmp ReadStream_l
ReadStream_end:
    mov eax, got
    cmp eax, len
    jne ReadStream_fmt
    xor eax, eax
    ret
ReadStream_fmt:
    mov eax, E_FORMAT
ReadStream_ret:
    ret
ReadStream endp

; The superblock is valid: the RMDB signature and the CRC. 1/0.
SbOk proc uses esi, p:dword
    mov esi, p
    cmp dword ptr [esi], 042444D52h
    jne SbOk_no
    push 124
    push esi
    call DbCrc32
    cmp eax, [esi+124]
    jne SbOk_no
    mov eax, 1
    ret
SbOk_no:
    xor eax, eax
    ret
SbOk endp

; ParseFile(path, mode, pGenOut): mode 0=probe, 1=load, 2=check against memory
; File parsing: mode 0 - probe, 1 - load into memory, 2 - compare with memory (after writing). The
;   superblocks, the FAT, the catalog, the chains, the CRC, the record bounds and the counters are checked.
ParseFile proc uses ebx esi edi, pPath:dword, mode:dword, pGenOut:dword
    local hF:dword, fsz:dword, total:dword, nfat:dword, bufs:dword, pA:dword, pB:dword, pW:dword, pSb:dword
    local fatArr:dword, catBuf:dword, catLen:dword, catFirst:dword, rc:dword, i:dword, cnt:dword
    local firstFat:dword, tid:dword, nameL:dword, tver:dword, tfirst:dword, tlen:dword, tcount:dword
    local tdead:dword, tnseq:dword, tailL:dword, idx:dword, tp:dword, lim:dword, live:dword, deadc:dword
    mov rc, E_FORMAT
    mov bufs, 0
    mov fatArr, 0
    mov catBuf, 0
    mov hF, -1
    mov rdPos, -1
    push 0
    push 80h
    push 3
    push 0
    push 1
    push 80000000h
    push pPath
    call CreateFileA
    cmp eax, -1
    jne ParseFile_op
    mov rc, E_NOFILE
    jmp ParseFile_exit
ParseFile_op:
    mov hF, eax
    push 0
    push hF
    call GetFileSize
    mov fsz, eax
    cmp eax, 3*PAGE_SIZE
    jb ParseFile_exit
    test eax, PAGE_SIZE-1
    jnz ParseFile_exit
    push 3*PAGE_SIZE
    call MemAlloc
    mov bufs, eax
    test eax, eax
    jnz ParseFile_m1
    mov rc, E_MEM
    jmp ParseFile_exit
ParseFile_m1:
    mov pA, eax
    add eax, PAGE_SIZE
    mov pB, eax
    add eax, PAGE_SIZE
    mov pW, eax
    push pA
    push 0
    push hF
    call ReadPage
    test eax, eax
    jz ParseFile_r1
    mov rc, eax
    jmp ParseFile_exit
ParseFile_r1:
    push pB
    push 1
    push hF
    call ReadPage
    test eax, eax
    jz ParseFile_r2
    mov rc, eax
    jmp ParseFile_exit
ParseFile_r2:
    push pA
    call SbOk
    mov esi, eax
    push pB
    call SbOk
    mov edi, eax
    test esi, esi
    jnz ParseFile_haveA
    test edi, edi
    jz ParseFile_exit
    mov eax, pB
    mov pSb, eax
    jmp ParseFile_sbsel
ParseFile_haveA:
    mov eax, pA
    mov pSb, eax
    test edi, edi
    jz ParseFile_sbsel
    mov edx, pB
    mov ecx, pA
    mov eax, [edx+20]
    cmp eax, [ecx+20]
    ja ParseFile_useB
    jb ParseFile_sbsel
    mov eax, [edx+16]
    cmp eax, [ecx+16]
    jbe ParseFile_sbsel
ParseFile_useB:
    mov pSb, edx
ParseFile_sbsel:
    mov esi, pSb
    movzx eax, word ptr [esi+6]
    cmp eax, 1
    jbe ParseFile_minok
    mov rc, E_NEWER
    jmp ParseFile_exit
ParseFile_minok:
    cmp dword ptr [esi+8], PAGE_SIZE
    jne ParseFile_exit
    mov eax, [esi+12]
    mov total, eax
    cmp eax, 3
    jb ParseFile_exit
    shl eax, 12
    cmp eax, fsz
    jne ParseFile_exit
    mov eax, [esi+24]
    mov firstFat, eax
    mov eax, [esi+28]
    mov nfat, eax
    test eax, eax
    jz ParseFile_exit
    cmp eax, total
    jae ParseFile_exit
    mov eax, [esi+32]
    mov catFirst, eax
    mov eax, [esi+36]
    mov catLen, eax
    cmp eax, 2
    jb ParseFile_exit
    cmp eax, fsz
    ja ParseFile_exit
    ; --- FAT
    mov eax, nfat
    imul eax, eax, FAT_E*4
    push eax
    call MemAlloc
    mov fatArr, eax
    test eax, eax
    jnz ParseFile_f1
    mov rc, E_MEM
    jmp ParseFile_exit
ParseFile_f1:
    mov eax, firstFat
    mov tp, eax
    mov i, 0
ParseFile_fl:
    mov eax, i
    cmp eax, nfat
    jae ParseFile_fend
    mov eax, tp
    cmp eax, 2
    jb ParseFile_exit
    cmp eax, total
    jae ParseFile_exit
    push pW
    push tp
    push hF
    call ReadPage
    test eax, eax
    jz ParseFile_fr
    mov rc, eax
    jmp ParseFile_exit
ParseFile_fr:
    push i
    push 0
    push PG_FAT
    push pW
    call CheckPage
    test eax, eax
    jz ParseFile_fc
    mov rc, eax
    jmp ParseFile_exit
ParseFile_fc:
    mov esi, pW
    mov eax, [esi+16]
    mov tp, eax
    lea esi, [esi+20]
    mov edi, i
    imul edi, edi, FAT_E*4
    add edi, fatArr
    mov ecx, FAT_E
    rep movsd
    inc i
    jmp ParseFile_fl
ParseFile_fend:
    cmp tp, FAT_END
    jne ParseFile_exit
    ; --- catalog
    push catLen
    call MemAlloc
    mov catBuf, eax
    test eax, eax
    jnz ParseFile_c1
    mov rc, E_MEM
    jmp ParseFile_exit
ParseFile_c1:
    push pW
    push catBuf
    push 0
    push PG_CAT
    push catLen
    push catFirst
    push total
    push fatArr
    push hF
    call ReadStream
    test eax, eax
    jz ParseFile_cp
    mov rc, eax
    jmp ParseFile_exit
ParseFile_cp:
    mov esi, catBuf
    mov edi, esi
    add edi, catLen
    mov lim, edi
    lea eax, [esi+2]
    cmp eax, edi
    ja ParseFile_exit
    movzx eax, word ptr [esi]
    mov cnt, eax
    mov edx, pSb
    cmp eax, [edx+68]
    jne ParseFile_exit
    cmp mode, 2
    jne ParseFile_m2ok
    cmp eax, tblCnt
    jne ParseFile_exit
ParseFile_m2ok:
    add esi, 2
    mov i, 0
ParseFile_tl:
    mov eax, i
    cmp eax, cnt
    jae ParseFile_tend
    mov edi, lim
    lea eax, [esi+3]
    cmp eax, edi
    ja ParseFile_exit
    movzx eax, word ptr [esi]
    mov tid, eax
    movzx eax, byte ptr [esi+2]
    mov nameL, eax
    lea eax, [esi+3+eax+26]
    cmp eax, edi
    ja ParseFile_exit
    mov edx, esi
    add edx, 3
    add edx, nameL
    mov tp, edx
    movzx eax, word ptr [edx]
    mov tver, eax
    mov eax, [edx+2]
    mov tfirst, eax
    mov eax, [edx+6]
    mov tlen, eax
    cmp dword ptr [edx+10], 0
    jne ParseFile_exit
    mov eax, [edx+14]
    mov tcount, eax
    mov eax, [edx+18]
    mov tdead, eax
    mov eax, [edx+22]
    mov tnseq, eax
    add edx, 26
    push lim
    push edx
    call CatTailLen
    cmp eax, -1
    je ParseFile_exit
    mov tailL, eax
    mov eax, tfirst
    cmp eax, 2
    jb ParseFile_exit
    cmp eax, total
    jae ParseFile_exit
    cmp mode, 1
    je ParseFile_load
    ; probe / comparison with memory
    cmp mode, 2
    jne ParseFile_stream
    push tid
    call DbFindTable
    cmp eax, -1
    je ParseFile_exit
    push eax
    call TblAddr
    mov edx, eax
    mov eax, tlen
    cmp eax, [edx+T_SLEN]
    jne ParseFile_exit
    mov eax, tcount
    cmp eax, [edx+T_COUNT]
    jne ParseFile_exit
    mov eax, tdead
    cmp eax, [edx+T_DEAD]
    jne ParseFile_exit
    mov eax, tnseq
    cmp eax, [edx+T_NSEQ]
    jne ParseFile_exit
ParseFile_stream:
    push pW
    push 0
    push tid
    push PG_DATA
    push tlen
    push tfirst
    push total
    push fatArr
    push hF
    call ReadStream
    test eax, eax
    jz ParseFile_next
    mov rc, eax
    jmp ParseFile_exit
ParseFile_load:
    mov edi, offset nameTmp
    mov ecx, nameL
    push esi
    lea esi, [esi+3]
    rep movsb
    mov byte ptr [edi], 0
    pop esi
    mov edx, tp
    add edx, 26
    push tailL
    push edx
    push tver
    push offset nameTmp
    push tid
    call DbCreateTable
    cmp eax, -1
    jne ParseFile_mk2
    mov rc, E_MEM
    jmp ParseFile_exit
ParseFile_mk2:
    mov idx, eax
    push eax
    call TblAddr
    mov edi, eax
    mov eax, tfirst
    mov [edi+T_FIRST], eax
    mov eax, tnseq
    mov [edi+T_NSEQ], eax
    mov ecx, tlen
    add ecx, 4095
    and ecx, 0FFFFF000h
    cmp ecx, 0
    jne ParseFile_el16
        mov ecx, 4096
ParseFile_el16:
ParseFile_en16:
    push ecx
    call MemAlloc
    test eax, eax
    jnz ParseFile_mk3
    mov rc, E_MEM
    jmp ParseFile_exit
ParseFile_mk3:
    mov edi, eax
    push idx
    call TblAddr
    mov edx, eax
    mov [edx+T_SPTR], edi
    mov eax, tlen
    add eax, 4095
    and eax, 0FFFFF000h
    cmp eax, 0
    jne ParseFile_el17
        mov eax, 4096
ParseFile_el17:
ParseFile_en17:
    mov [edx+T_SCAP], eax
    mov eax, tlen
    mov [edx+T_SLEN], eax
    push pW
    push edi
    push tid
    push PG_DATA
    push tlen
    push tfirst
    push total
    push fatArr
    push hF
    call ReadStream
    test eax, eax
    jz ParseFile_walk
    mov rc, eax
    jmp ParseFile_exit
ParseFile_walk:
    ; walk the records: bounds, the number of live and deleted
    mov live, 0
    mov deadc, 0
    xor ecx, ecx
ParseFile_wl:
    cmp ecx, tlen
    jae ParseFile_wd
    lea eax, [ecx+13]
    cmp eax, tlen
    ja ParseFile_exit
    mov eax, [edi+ecx]
    cmp eax, 13
    jb ParseFile_exit
    add eax, ecx
    jc ParseFile_exit
    cmp eax, tlen
    ja ParseFile_exit
    test byte ptr [edi+ecx+12], 1
    jnz ParseFile_wdead
    inc live
    jmp ParseFile_wn
ParseFile_wdead:
    inc deadc
ParseFile_wn:
    mov ecx, eax
    jmp ParseFile_wl
ParseFile_wd:
    mov eax, live
    cmp eax, tcount
    jne ParseFile_exit
    mov eax, deadc
    cmp eax, tdead
    jne ParseFile_exit
    push idx
    call TblAddr
    mov edx, eax
    mov eax, tcount
    mov [edx+T_COUNT], eax
    mov eax, tdead
    mov [edx+T_DEAD], eax
ParseFile_next:
    mov esi, tp
    add esi, 26
    add esi, tailL
    inc i
    jmp ParseFile_tl
ParseFile_tend:
    cmp esi, lim
    jne ParseFile_exit
    ; success
    mov edx, pGenOut
    mov esi, pSb
    cmp edx, 0
    je ParseFile_el18
        mov eax, [esi+16]
        mov [edx], eax
        mov eax, [esi+20]
        mov [edx+4], eax
ParseFile_el18:
ParseFile_en18:
    cmp mode, 1
    jne ParseFile_ok
    mov eax, [esi+16]
    mov gGenLo, eax
    mov eax, [esi+20]
    mov gGenHi, eax
    mov al, [esi+44]
    mov gNode, al
    mov al, [esi+45]
    mov gFlags, al
    mov eax, [esi+40]
    mov gSchema, eax
    mov eax, [esi+48]
    mov gCreLo, eax
    mov eax, [esi+52]
    mov gCreHi, eax
    mov eax, [esi+56]
    mov gSavLo, eax
    mov eax, [esi+60]
    mov gSavHi, eax
ParseFile_ok:
    mov rc, E_OK
ParseFile_exit:
    cmp hF, -1
    je ParseFile_el19
    push hF
    call CloseHandle
ParseFile_el19:
ParseFile_en19:
    push bufs
    call MemFree
    push fatArr
    call MemFree
    push catBuf
    call MemFree
    mov eax, rc
    ret
ParseFile endp

; DbLoad() -> the error code; the best of .rdb/.tmp/.bak is selected
; Loading: probe .rdb/.tmp/.bak, select a valid file with the highest generation, load. 8 = no files.
DbLoad proc uses ebx esi edi
    local gen[2]:dword, bestLo:dword, bestHi:dword, best:dword, k:dword, rc:dword, newer:dword, lastErr:dword
    mov best, -1
    mov newer, 0
    mov lastErr, E_NOFILE
    mov k, 0
DbLoad_l:
    cmp k, 3
    jae DbLoad_sel
    mov eax, k
    cmp eax, 0
    jne DbLoad_el20
        mov esi, offset pathBase
    jmp DbLoad_en20
DbLoad_el20:
    cmp eax, 1
    jne DbLoad_el21
        mov esi, offset pathTmp
    jmp DbLoad_en20
DbLoad_el21:
        mov esi, offset pathBak
DbLoad_en20:
    lea eax, gen
    push eax
    push 0
    push esi
    call ParseFile
    test eax, eax
    jz DbLoad_good
    cmp eax, E_NOFILE
    je DbLoad_nx
    mov lastErr, eax
    cmp eax, E_NEWER
    jne DbLoad_nx
    mov newer, 1
    jmp DbLoad_nx
DbLoad_good:
    cmp best, -1
    je DbLoad_take
    mov eax, gen[4]
    cmp eax, bestHi
    ja DbLoad_take
    jb DbLoad_nx
    mov eax, gen[0]
    cmp eax, bestLo
    jbe DbLoad_nx
DbLoad_take:
    mov eax, k
    mov best, eax
    mov eax, gen[0]
    mov bestLo, eax
    mov eax, gen[4]
    mov bestHi, eax
DbLoad_nx:
    inc k
    jmp DbLoad_l
DbLoad_sel:
    cmp best, -1
    jne DbLoad_have
    mov eax, lastErr
    cmp newer, 0
    je DbLoad_r
    mov eax, E_NEWER
DbLoad_r:
    ret
DbLoad_have:
    call DbReset
    mov eax, best
    cmp eax, 0
    jne DbLoad_el22
        mov esi, offset pathBase
    jmp DbLoad_en22
DbLoad_el22:
    cmp eax, 1
    jne DbLoad_el23
        mov esi, offset pathTmp
    jmp DbLoad_en22
DbLoad_el23:
        mov esi, offset pathBak
DbLoad_en22:
    push 0
    push 1
    push esi
    call ParseFile
    mov rc, eax
    test eax, eax
    jz DbLoad_okl
    call DbReset
    mov eax, rc
    ret
DbLoad_okl:
    mov eax, best
    mov gLoadFrom, eax
    xor eax, eax
    ret
DbLoad endp

.data?
nameTmp     db 264 dup(?)

end