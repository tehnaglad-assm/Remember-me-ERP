; =====================================================================
;  RdbData.asm - the record engine of the Window_tabs DB on top of RdbCore.asm
;  A separate module. Build: jwasm -q -e500 -Cp -zt0 -omf -FoRdbData.obj RdbData.asm
;  RdbCore.obj, RdbSchema.obj, RdbData.obj are added to the link (after Window_tabs.obj).
;  All procedures are stdcall; EBX/ESI/EDI/EBP are preserved; the result is in EAX (DbGetQ: EDX:EAX).
;
;  MODEL
;   The table schema is built in (RdbSchema.asm).
;   A table = a stream of records (RdbCore). A field is addressed by its number fid (see RdbIds.inc).
;   All indexes are in memory (hash tables), built on opening and after compaction.
;   Record ID: node<<24 | sequence number; never repeated; 0 = "no record".
;   Changing a record = a new version at the end of the stream + the old one is marked deleted;
;   compaction is done by DbSaveAll before the file is written.
;
;  ERROR CODES (0 = success; core codes 1..11 see RdbCore.asm)
;   20 E_DUP        index uniqueness violated
;   21 E_REFERENCED the record is needed by other records (the restrict rule on deletion)
;   22 E_BADREF     a reference to a non-existent record
;   23 E_NULL       an empty value in a mandatory field
;   24 E_NOREC      there is no record with such an ID
;   25 E_SCHEMA     a wrong table/field/index number or the file schema is newer than the program
;   26 E_STATE      there is no open record (DbNew/DbEdit were not called)
;   27 E_TYPE       the method does not fit the field type
;   28 E_RANGE      the ENUM value is larger than allowed
;   29 E_LEN        the string is longer than allowed for the field
;   30 E_FULL       the ID range of the table is exhausted
;   31 E_BUSY       the database is busy with another copy of the program
;
;  LIFE CYCLE
;   DbOpenAll(pszPath)  - take the lock, load the file (or create an empty DB with the built-in
;                         schema), migrate the schema if necessary, build the indexes.
;                         E_BUSY - the database is already open in another copy of the program (or no rights
;                           to the folder)
;   DbWasCreated()      - 1 if there was no file and a new DB was created (it is "dirty" at once: DbAutoSave
;                         will write the file)
;   DbPrevClean()       - how the previous session ended: 1 normally, 0 ABNORMALLY (everything after the last
;                         autosave is lost - show to the user), -1 there was no file
;   DbAutoSave()        - by timer (for example, every 5 minutes): if there are unsaved changes - write the
;                         file
;   DbDirty()           - the number of unsaved changes (0 - the file is up to date); DbLastSaveErr() - the
;                         code of the last write
;   DbSaveAll(bClean)   - write the file on the "Save" command: compact the tables, rebuild the indexes,
;                         trim the journal; E_STATE if the database is not open
;   DbCloseAll()        - a normal exit: write (if there were changes or the previous session was abnormal),
;                         release the lock. On a write error the database stays open - call again
;   DbFormatAll(pszPath)- the "format" command: an empty DB in memory; then DbAutoSave/DbSaveAll (the previous
;                         file
;                         becomes .bak)
;   Loading from a .tmp/.bak copy counts as a change (the file will be rewritten). After any file write
;   the read cursor (DbRead/DbFirst/DbNext/DbKeyFind) is invalid.
;  CHANGE JOURNAL (table 904, written automatically; tables 900 and 904 are not journaled)
;   DbSetJournal(on, userId)  - switch on/off, the user number for the journal rows
;   DbSetJournalLimit(n)      - keep no more than the last n rows (100000 by default; 0 - no limit)
;   A row: Stamp (FILETIME), UserId, TableId, RecId, Op (0 created, 1 edited, 2 deleted)
;  WRITING (a builder of one record; only one is open at a time)
;   DbNew(tid)  DbEdit(tid,id)                 - begin a new record / an edit of an existing one
;   DbPutInt(fid,v)   INT DATE TIME FLAG ENUM REF (for REF the value 0 = no reference)
;   DbPutQ(fid,lo,hi) MONEY QTY STAMP (64 bits; QTY - a number multiplied by 10^param)
;   DbPutStr(fid,psz) DbPutBin(fid,p,len)     STR TEXT (CP1251)
;   DbPutNull(fid)                             only for fields that allow empty
;   DbCommit()  - check and write; the record number is then in DbLastId()
;   DbCancel()  - give up; after a DbCommit error the record stays open
;   DbDelete(tid,id) - delete taking references into account (restrict / cascade / setnull)
;  READING (the current record; valid until the next change of the table)
;   DbRead(tid,id)  DbFirst(tid)  DbNext()  DbKeyFind()   - select the current record
;   DbGetId() DbGetRev() DbGetInt(fid) DbGetQ(fid)->EDX:EAX DbIsNull(fid)
;   DbGetStr(fid,pDst,cap)->length  DbGetPtr(fid,pLen)->pointer  DbCount(tid)  DbExists(tid,id)
;  KEY SEARCH (the indexes IX_* and the reference ones IXR_* from RdbIds.inc)
;   DbKeyBegin(tid,ixid) then, in the order of the index fields, DbKeyInt / DbKeyQ / DbKeyStr / DbKeyNull,
;   then DbKeyFind()->ID or 0, or DbKeyAll(pBuf,cap)->the number of IDs (ascending)
;  SERVICE
;   DbNextNumber(kind) - the next document number (table 900); DbSingleton(tid)->the ID of the only record
; =====================================================================
.386
.model flat, stdcall
option casemap:none

GetProcessHeap          proto
HeapAlloc               proto :dword,:dword,:dword
HeapReAlloc             proto :dword,:dword,:dword,:dword
HeapFree                proto :dword,:dword,:dword
CreateFileA             proto :dword,:dword,:dword,:dword,:dword,:dword,:dword
CloseHandle             proto :dword
DeleteFileA             proto :dword
GetFileAttributesA      proto :dword
GetSystemTimeAsFileTime proto :dword

DbInit          proto
DbReset         proto
DbSetPath       proto :dword
DbSetSchemaVer  proto :dword
DbGetSchemaVer  proto
DbLoad          proto
DbLoadedFrom    proto
DbSave          proto :dword
DbCreateTable   proto :dword,:dword,:dword,:dword,:dword
DbFindTable     proto :dword
DbTblInfo       proto :dword,:dword,:dword
DbTblSetTail    proto :dword,:dword,:dword,:dword
DbTblAppend     proto :dword,:dword,:dword
DbTblPtr        proto :dword
DbTblLen        proto :dword
DbTblCount      proto :dword
DbTblDead       proto :dword
DbTblKill       proto :dword,:dword
DbTblNext       proto :dword,:dword
DbTblCompact    proto :dword
DbNextId        proto :dword
DbTblTail       proto :dword
DbTblTailLen    proto :dword

extrn DbSchemaCnt:dword
extrn DbSchemaVer:dword
extrn DbSchemaTab:dword
extrn DbSingTab:dword

public DbOpenAll, DbWasCreated, DbFormatAll, DbSaveAll
public DbNew, DbEdit, DbPutInt, DbPutQ, DbPutStr, DbPutBin, DbPutNull
public DbCommit, DbCancel, DbLastId, DbDelete
public DbRead, DbFirst, DbNext, DbGetId, DbGetRev, DbGetInt, DbGetQ, DbIsNull
public DbGetStr, DbGetPtr, DbCount, DbExists
public DbKeyBegin, DbKeyInt, DbKeyQ, DbKeyStr, DbKeyNull, DbKeyFind, DbKeyAll
public DbNextNumber, DbSingleton
public DbSetJournal, DbSetJournalLimit, DbPrevClean, DbDirty, DbLastSaveErr, DbAutoSave, DbCloseAll

MAXF        equ 64
FD_SZ       equ 24
IX_SZ       equ 48
TX_SZ       equ 32
RL_SZ       equ 20
KEYMAX      equ 2048

; --- field types
TY_INT      equ 1
TY_MONEY    equ 2
TY_QTY      equ 3
TY_DATE     equ 4
TY_TIME     equ 5
TY_FLAG     equ 6
TY_ENUM     equ 7
TY_REF      equ 8
TY_STR      equ 9
TY_TEXT     equ 10
TY_STAMP    equ 11

; --- the table descriptor TX
X_TID       equ 0
X_CIDX      equ 4
X_NF        equ 8
X_NB        equ 12
X_FD        equ 16
X_NIX       equ 20
X_IX        equ 24
; --- the field descriptor FD
D_FID       equ 0
D_TYP       equ 4
D_FLG       equ 8
D_PAR       equ 12
D_DLO       equ 16
D_DHI       equ 20
; --- the index descriptor IX
I_ID        equ 0
I_FLG       equ 4
I_NK        equ 8
I_KF        equ 12
I_HT        equ 28
I_CAP       equ 32
I_USED      equ 36
I_LIVE      equ 40
IXF_UNIQ    equ 1
IXF_ICASE   equ 2
IXF_HID     equ 4
IXF_ID      equ 80h
; --- the reference list RL
L_SRC       equ 0
L_FPOS      equ 4
L_TGT       equ 8
L_RULE      equ 12
L_IX        equ 16

E_OK        equ 0
E_MEM       equ 1
E_NOFILE    equ 8
E_DUP       equ 20
E_REFERENCED equ 21
E_BADREF    equ 22
E_NULL      equ 23
E_NOREC     equ 24
E_SCHEMA    equ 25
E_STATE     equ 26
E_TYPE      equ 27
E_RANGE     equ 28
E_LEN       equ 29
E_FULL      equ 30
E_BUSY      equ 31

.data
hHeap       dd 0
initDone    dd 0
openOk      dd 0
chg         dd 0
hLock       dd 0
lockExisted dd 0
prevClean   dd -1
lastSaveErr dd 0
jrnOn       dd 1
jrnUser     dd 0
jrnLimit    dd 100000
runPath     db 288 dup(0)
sufRun      db ".run", 0
created     dd 0
txMap       dd 1024 dup(0)
txArr       dd 0
txCnt       dd 0
rlArr       dd 0
rlCnt       dd 0
bTx         dd 0
bId         dd 0
arena       dd 0
arenaCap    dd 0
arenaLen    dd 0
rb          dd 0
rbCap       dd 0
lastId      dd 0
curTx       dd 0
curOff      dd -1
keyTx       dd 0
keyIx       dd 0
keyPos      dd 0
keyLen      dd 0
keyErr      dd 0
TySz        db 0, 4, 8, 8, 4, 4, 1, 2, 4, 0, 0, 8
            db 0
foldTab     db 256 dup(0)
bSlots      dd MAXF*4 dup(0)
curFoff     dd MAXF+1 dup(0)
keyBuf      db KEYMAX dup(0)

.code
; ---------------------------------------------------------------- memory
RdMemAlloc proc dwSize:dword
    push dwSize
    push 8
    push hHeap
    call HeapAlloc
    ret
RdMemAlloc endp

; Free a block (a null pointer is allowed).
RdMemFree proc p:dword
    cmp p, 0
    je MemFree_e
    push p
    push 0
    push hHeap
    call HeapFree
MemFree_e:
    ret
RdMemFree endp

; Change the size of a block (a null pointer - allocate a new one); the new part is zeroed. EAX = pointer or
;   0.
MemRealloc proc p:dword, n:dword
    cmp p, 0
    jne MemRealloc_re
    push n
    call RdMemAlloc
    ret
MemRealloc_re:
    push n
    push p
    push 8
    push hHeap
    call HeapReAlloc
    ret
MemRealloc endp

; ---------------------------------------------------------------- module startup
DataInit proc uses ebx
    cmp initDone, 0
    jne DataInit_e
    call GetProcessHeap
    mov hHeap, eax
    xor ebx, ebx
DataInit_l:
    mov foldTab[ebx], bl
    inc ebx
    cmp ebx, 256
    jb DataInit_l
    mov ebx, 61h
DataInit_a:
    lea eax, [ebx-32]
    mov foldTab[ebx], al
    inc ebx
    cmp ebx, 7Bh
    jb DataInit_a
    mov ebx, 0E0h
DataInit_b:
    lea eax, [ebx-32]
    mov foldTab[ebx], al
    inc ebx
    cmp ebx, 100h
    jb DataInit_b
    mov foldTab[0B8h], 0A8h
    mov foldTab[0B3h], 0B2h
    mov foldTab[0BFh], 0AFh
    mov foldTab[0BAh], 0AAh
    mov foldTab[0B4h], 0A5h
    mov foldTab[0A2h], 0A1h
    mov initDone, 1
DataInit_e:
    ret
DataInit endp

; ---------------------------------------------------------------- hash and varint
; Fnv(p,n): FNV-1a, 32 bits
Fnv proc uses esi, p:dword, n:dword
    mov esi, p
    mov ecx, n
    mov eax, 811C9DC5h
Fnv_l:
    test ecx, ecx
    jz Fnv_e
    movzx edx, byte ptr [esi]
    xor eax, edx
    imul eax, eax, 01000193h
    inc esi
    dec ecx
    jmp Fnv_l
Fnv_e:
    ret
Fnv endp

; VarGet(p): EAX = the value, EDX = the pointer past the varint
VarGet proc uses esi, p:dword
    mov esi, p
    xor eax, eax
    xor ecx, ecx
VarGet_l:
    movzx edx, byte ptr [esi]
    inc esi
    push edx
    and edx, 7Fh
    shl edx, cl
    or eax, edx
    pop edx
    add ecx, 7
    test edx, 80h
    jnz VarGet_l
    mov edx, esi
    ret
VarGet endp

; VarPut(pDst,val): write a varint, EAX = the pointer past it
VarPut proc uses edi, pDst:dword, val:dword
    mov edi, pDst
    mov eax, val
VarPut_l:
    mov edx, eax
    and edx, 7Fh
    shr eax, 7
    jz VarPut_last
    or edx, 80h
    mov [edi], dl
    inc edi
    jmp VarPut_l
VarPut_last:
    mov [edi], dl
    inc edi
    mov eax, edi
    ret
VarPut endp

; StrLen(p): the string length up to the zero
StrLen proc uses edi, p:dword
    mov edi, p
    xor eax, eax
    cmp edi, 0
    je StrLen_e
StrLen_l:
    cmp byte ptr [edi+eax], 0
    je StrLen_e
    inc eax
    jmp StrLen_l
StrLen_e:
    ret
StrLen endp

; ---------------------------------------------------------------- index hash tables
; an 8-byte entry: the hash, the record offset; free = FFFFFFFF, deleted = FFFFFFFE
; HtAlloc(cap): an array filled with "free"
HtAlloc proc uses ebx, cap:dword
    mov eax, cap
    shl eax, 3
    push eax
    call RdMemAlloc
    test eax, eax
    jz HtAlloc_e
    xor ecx, ecx
HtAlloc_l:
    mov dword ptr [eax+ecx*8+4], -1
    inc ecx
    cmp ecx, cap
    jb HtAlloc_l
HtAlloc_e:
    ret
HtAlloc endp

; HtReset(pIx, cap): an empty table of the given capacity (a power of two)
HtReset proc uses esi, pIx:dword, cap:dword
    mov esi, pIx
    push dword ptr [esi+I_HT]
    call RdMemFree
    push cap
    call HtAlloc
    mov [esi+I_HT], eax
    mov dword ptr [esi+I_USED], 0
    mov dword ptr [esi+I_LIVE], 0
    mov ecx, cap
    test eax, eax
    jnz HtReset_ok
    xor ecx, ecx
HtReset_ok:
    mov [esi+I_CAP], ecx
    xor eax, eax
    test ecx, ecx
    jnz HtReset_e
    mov eax, E_MEM
HtReset_e:
    ret
HtReset endp

; HtPlace(pIx, hash, off): put into the first free/deleted cell (without a growth check)
HtPlace proc uses esi edi, pIx:dword, hash:dword, off:dword
    mov esi, pIx
    mov ecx, [esi+I_CAP]
    dec ecx
    mov edx, hash
    and edx, ecx
    mov edi, [esi+I_HT]
HtPlace_l:
    mov eax, [edi+edx*8+4]
    cmp eax, -2
    jae HtPlace_hit
    inc edx
    and edx, ecx
    jmp HtPlace_l
HtPlace_hit:
    cmp eax, -1
    jne HtPlace_tomb
    inc dword ptr [esi+I_USED]
HtPlace_tomb:
    mov eax, hash
    mov [edi+edx*8], eax
    mov eax, off
    mov [edi+edx*8+4], eax
    inc dword ptr [esi+I_LIVE]
    ret
HtPlace endp

; HtGrow(pIx): rebuild the table: capacity >= 2*(live+1), deleted ones are discarded
HtGrow proc uses ebx esi edi, pIx:dword
    local ncap:dword, oldp:dword, oldc:dword
    mov esi, pIx
    mov eax, [esi+I_LIVE]
    inc eax
    add eax, eax
    mov ncap, 16
HtGrow_c:
    mov ecx, ncap
    cmp ecx, eax
    jae HtGrow_go
    add ncap, ecx
    jmp HtGrow_c
HtGrow_go:
    mov eax, [esi+I_HT]
    mov oldp, eax
    mov eax, [esi+I_CAP]
    mov oldc, eax
    push ncap
    call HtAlloc
    test eax, eax
    jz HtGrow_mem
    mov [esi+I_HT], eax
    mov eax, ncap
    mov [esi+I_CAP], eax
    mov dword ptr [esi+I_USED], 0
    mov dword ptr [esi+I_LIVE], 0
    xor ebx, ebx
HtGrow_l:
    cmp ebx, oldc
    jae HtGrow_done
    mov edi, oldp
    mov eax, [edi+ebx*8+4]
    cmp eax, -2
    jae HtGrow_n
    push eax
    push dword ptr [edi+ebx*8]
    push esi
    call HtPlace
HtGrow_n:
    inc ebx
    jmp HtGrow_l
HtGrow_done:
    push oldp
    call RdMemFree
    xor eax, eax
    ret
HtGrow_mem:
    mov eax, E_MEM
    ret
HtGrow endp

; HtInsert(pIx, hash, off)
HtInsert proc uses esi, pIx:dword, hash:dword, off:dword
    mov esi, pIx
    mov eax, [esi+I_USED]
    inc eax
    shl eax, 2
    mov ecx, [esi+I_CAP]
    lea ecx, [ecx+ecx*2]
    cmp eax, ecx
    jbe HtInsert_go
    push esi
    call HtGrow
    test eax, eax
    jnz HtInsert_e
HtInsert_go:
    push off
    push hash
    push esi
    call HtPlace
    xor eax, eax
HtInsert_e:
    ret
HtInsert endp

; HtScan(pIx, hash, pCur): the next record with this hash or -1; *pCur = the next cell (start: -1)
HtScan proc uses ebx esi edi, pIx:dword, hash:dword, pCur:dword
    mov esi, pIx
    mov ebx, [esi+I_CAP]
    dec ebx
    mov edi, [esi+I_HT]
    mov ecx, pCur
    mov edx, [ecx]
    cmp edx, -1
    jne HtScan_l
    mov edx, hash
    and edx, ebx
HtScan_l:
    mov eax, [edi+edx*8+4]
    cmp eax, -1
    je HtScan_end
    lea ecx, [edx+1]
    and ecx, ebx
    cmp eax, -2
    je HtScan_n
    push eax
    mov eax, hash
    cmp [edi+edx*8], eax
    pop eax
    jne HtScan_n
    mov edx, pCur
    mov [edx], ecx
    ret
HtScan_n:
    mov edx, ecx
    jmp HtScan_l
HtScan_end:
    mov eax, -1
    ret
HtScan endp

; HtDelAt(pIx, slot): mark a cell as deleted
HtDelAt proc uses esi, pIx:dword, slot:dword
    mov esi, pIx
    mov ecx, slot
    mov eax, [esi+I_HT]
    mov dword ptr [eax+ecx*8+4], -2
    dec dword ptr [esi+I_LIVE]
    ret
HtDelAt endp

; ---------------------------------------------------------------- table descriptors (TX)
; TxFree(pTx): free the arrays of fields and indexes
TxFree proc uses ebx esi, pTx:dword
    mov esi, pTx
    mov ebx, [esi+X_NIX]
    xor ecx, ecx
TxFree_l:
    cmp ecx, ebx
    jae TxFree_d
    imul eax, ecx, IX_SZ
    add eax, [esi+X_IX]
    push ecx
    push dword ptr [eax+I_HT]
    call RdMemFree
    pop ecx
    inc ecx
    jmp TxFree_l
TxFree_d:
    push dword ptr [esi+X_IX]
    call RdMemFree
    push dword ptr [esi+X_FD]
    call RdMemFree
    mov dword ptr [esi+X_IX], 0
    mov dword ptr [esi+X_FD], 0
    mov dword ptr [esi+X_NIX], 0
    mov dword ptr [esi+X_NF], 0
    ret
TxFree endp

; TxBuild(pTx, cidx, pTail, tailLen, bIdx): parse the schema "tail"; bIdx=1 - create empty hash tables
TxBuild proc uses ebx esi edi, pTx:dword, cidx:dword, pTail:dword, tailLen:dword, bIdx:dword
    local lim:dword, nf:dword, nix:dword
    mov edi, pTx
    mov dword ptr [edi+X_FD], 0
    mov dword ptr [edi+X_IX], 0
    mov dword ptr [edi+X_NIX], 0
    mov dword ptr [edi+X_NF], 0
    mov eax, cidx
    mov [edi+X_CIDX], eax
    mov esi, pTail
    mov eax, esi
    add eax, tailLen
    mov lim, eax
    lea eax, [esi+2]
    cmp eax, lim
    ja TxBuild_bad
    movzx eax, word ptr [esi]
    add esi, 2
    cmp eax, 1
    jb TxBuild_bad
    cmp eax, MAXF
    ja TxBuild_bad
    mov nf, eax
    mov [edi+X_NF], eax
    add eax, 7
    shr eax, 3
    mov [edi+X_NB], eax
    imul eax, nf, FD_SZ
    push eax
    call RdMemAlloc
    test eax, eax
    jz TxBuild_mem
    mov [edi+X_FD], eax
    xor ebx, ebx
TxBuild_f:
    cmp ebx, nf
    jae TxBuild_fd
    lea eax, [esi+3]
    cmp eax, lim
    ja TxBuild_bad
    movzx eax, word ptr [esi]
    lea ecx, [ebx+1]
    cmp eax, ecx
    jne TxBuild_bad
    movzx ecx, byte ptr [esi+2]
    lea esi, [esi+3+ecx]
    lea eax, [esi+12]
    cmp eax, lim
    ja TxBuild_bad
    imul edx, ebx, FD_SZ
    add edx, [edi+X_FD]
    lea eax, [ebx+1]
    mov [edx+D_FID], eax
    movzx eax, byte ptr [esi]
    cmp eax, 1
    jb TxBuild_bad
    cmp eax, 11
    ja TxBuild_bad
    mov [edx+D_TYP], eax
    movzx eax, byte ptr [esi+1]
    mov [edx+D_FLG], eax
    movzx eax, word ptr [esi+2]
    mov [edx+D_PAR], eax
    mov eax, [esi+4]
    mov [edx+D_DLO], eax
    mov eax, [esi+8]
    mov [edx+D_DHI], eax
    add esi, 12
    inc ebx
    jmp TxBuild_f
TxBuild_fd:
    lea eax, [esi+2]
    cmp eax, lim
    ja TxBuild_bad
    movzx eax, word ptr [esi]
    add esi, 2
    inc eax
    mov nix, eax
    imul eax, eax, IX_SZ
    push eax
    call RdMemAlloc
    test eax, eax
    jz TxBuild_mem
    mov [edi+X_IX], eax
    mov ecx, nix
    mov [edi+X_NIX], ecx
    mov dword ptr [eax+I_ID], 0
    mov dword ptr [eax+I_FLG], IXF_ID
    mov ebx, 1
TxBuild_i:
    cmp ebx, nix
    jae TxBuild_idone
    lea eax, [esi+3]
    cmp eax, lim
    ja TxBuild_bad
    imul edx, ebx, IX_SZ
    add edx, [edi+X_IX]
    movzx eax, word ptr [esi]
    mov [edx+I_ID], eax
    movzx ecx, byte ptr [esi+2]
    lea esi, [esi+3+ecx]
    lea eax, [esi+2]
    cmp eax, lim
    ja TxBuild_bad
    movzx eax, byte ptr [esi]
    and eax, 7
    mov [edx+I_FLG], eax
    movzx ecx, byte ptr [esi+1]
    add esi, 2
    cmp ecx, 1
    jb TxBuild_bad
    cmp ecx, 4
    ja TxBuild_bad
    mov [edx+I_NK], ecx
    lea eax, [ecx*2+esi]
    cmp eax, lim
    ja TxBuild_bad
    xor eax, eax
TxBuild_k:
    push eax
    movzx eax, word ptr [esi]
    add esi, 2
    cmp eax, 1
    jb TxBuild_badp
    cmp eax, nf
    ja TxBuild_badp
    dec eax
    mov ecx, [esp]
    mov [edx+ecx*4+I_KF], eax
    pop eax
    inc eax
    cmp eax, [edx+I_NK]
    jb TxBuild_k
    inc ebx
    jmp TxBuild_i
TxBuild_idone:
    cmp bIdx, 0
    je TxBuild_ok
    xor ebx, ebx
TxBuild_h:
    cmp ebx, nix
    jae TxBuild_ok
    imul eax, ebx, IX_SZ
    add eax, [edi+X_IX]
    push 16
    push eax
    call HtReset
    test eax, eax
    jnz TxBuild_mem
    inc ebx
    jmp TxBuild_h
TxBuild_ok:
    xor eax, eax
    ret
TxBuild_badp:
    pop eax
TxBuild_bad:
    push edi
    call TxFree
    mov eax, E_SCHEMA
    ret
TxBuild_mem:
    push edi
    call TxFree
    mov eax, E_MEM
    ret
TxBuild endp

; ---------------------------------------------------------------- record parsing
; RecOffsets(pTx, pRec, pOffs): the offsets of the field values from the start of the record; [nf] = the end.
;   EAX = the end
RecOffsets proc uses ebx esi edi, pTx:dword, pRec:dword, pOffs:dword
    mov esi, pTx
    mov edi, pOffs
    mov ecx, [esi+X_NB]
    add ecx, 13
    xor ebx, ebx
RecOffsets_l:
    cmp ebx, [esi+X_NF]
    jae RecOffsets_e
    mov [edi+ebx*4], ecx
    imul eax, ebx, FD_SZ
    add eax, [esi+X_FD]
    mov eax, [eax+D_TYP]
    movzx eax, byte ptr TySz[eax]
    test eax, eax
    jz RecOffsets_v
    add ecx, eax
    inc ebx
    jmp RecOffsets_l
RecOffsets_v:
    mov edx, pRec
    add edx, ecx
    push ecx
    push edx
    call VarGet
    pop ecx
    sub edx, pRec
    add eax, edx
    mov ecx, eax
    inc ebx
    jmp RecOffsets_l
RecOffsets_e:
    mov [edi+ebx*4], ecx
    mov eax, ecx
    ret
RecOffsets endp

; ---------------------------------------------------------------- index keys
; KeyField(pDst, typ, icase, isnull, pData, dataLen): add a key component; EAX = the new pointer
;   null: byte 0; otherwise byte 1 + the value (numbers - as in the record; strings - the bytes (converted to
;     upper
;   case for icase) + a terminating byte 1; strings longer than 400 bytes are counted by their first 400)
KeyField proc uses esi edi, pDst:dword, typ:dword, icase:dword, isnull:dword, pData:dword, dataLen:dword
    mov edi, pDst
    cmp isnull, 0
    je KeyField_v
    mov byte ptr [edi], 0
    lea eax, [edi+1]
    ret
KeyField_v:
    mov byte ptr [edi], 1
    inc edi
    mov esi, pData
    mov eax, typ
    movzx ecx, byte ptr TySz[eax]
    test ecx, ecx
    jz KeyField_s
    rep movsb
    mov eax, edi
    ret
KeyField_s:
    mov ecx, dataLen
    cmp ecx, 400
    jbe KeyField_n
    mov ecx, 400
KeyField_n:
    cmp icase, 0
    jne KeyField_f
    rep movsb
    jmp KeyField_t
KeyField_f:
    test ecx, ecx
    jz KeyField_t
    movzx eax, byte ptr [esi]
    mov al, foldTab[eax]
    mov [edi], al
    inc esi
    inc edi
    dec ecx
    jmp KeyField_f
KeyField_t:
    mov byte ptr [edi], 1
    inc edi
    mov eax, edi
    ret
KeyField endp

; KeyFromRec(pTx, pIx, pRec, pOffs, pOut): the index key for a record; EAX = the length
KeyFromRec proc uses ebx esi edi, pTx:dword, pIx:dword, pRec:dword, pOffs:dword, pOut:dword
    local k:dword, dlen:dword, dptr:dword, ftyp:dword, isn:dword
    mov esi, pIx
    mov edi, pOut
    test dword ptr [esi+I_FLG], IXF_ID
    jz KeyFromRec_g
    mov edx, pRec
    mov eax, [edx+4]
    mov [edi], eax
    mov eax, 4
    ret
KeyFromRec_g:
    mov k, 0
KeyFromRec_l:
    mov eax, k
    cmp eax, [esi+I_NK]
    jae KeyFromRec_e
    mov ebx, [esi+eax*4+I_KF]
    imul ecx, ebx, FD_SZ
    mov edx, pTx
    add ecx, [edx+X_FD]
    mov eax, [ecx+D_TYP]
    mov ftyp, eax
    mov edx, pRec
    mov ecx, ebx
    shr ecx, 3
    movzx ecx, byte ptr [edx+ecx+13]
    mov eax, ebx
    and eax, 7
    bt ecx, eax
    setc al
    movzx eax, al
    mov isn, eax
    mov eax, pOffs
    mov eax, [eax+ebx*4]
    add eax, edx
    mov dptr, eax
    mov dlen, 0
    mov eax, ftyp
    cmp eax, TY_STR
    jb KeyFromRec_p
    cmp eax, TY_TEXT
    ja KeyFromRec_p
    push dptr
    call VarGet
    mov dlen, eax
    mov dptr, edx
KeyFromRec_p:
    mov eax, [esi+I_FLG]
    shr eax, 1
    and eax, 1
    push dlen
    push dptr
    push isn
    push eax
    push ftyp
    push edi
    call KeyField
    mov edi, eax
    inc k
    jmp KeyFromRec_l
KeyFromRec_e:
    mov eax, edi
    sub eax, pOut
    ret
KeyFromRec endp

; ---------------------------------------------------------------- working with record indexes
; RecPtr(pTx, off): a pointer to a record by offset
RecPtr proc pTx:dword, off:dword
    mov eax, pTx
    push dword ptr [eax+X_CIDX]
    call DbTblPtr
    add eax, off
    ret
RecPtr endp

; GetTx(tid): the table descriptor or 0
GetTx proc tid:dword
    mov eax, tid
    cmp eax, 1024
    jae GetTx_no
    mov eax, txMap[eax*4]
    ret
GetTx_no:
    xor eax, eax
    ret
GetTx endp

; FindIx(pTx, ixid): the index descriptor or 0
FindIx proc uses ebx esi, pTx:dword, ixid:dword
    mov esi, pTx
    mov ebx, 1
FindIx_l:
    cmp ebx, [esi+X_NIX]
    jae FindIx_no
    imul eax, ebx, IX_SZ
    add eax, [esi+X_IX]
    mov ecx, [eax+I_ID]
    cmp ecx, ixid
    je FindIx_e
    inc ebx
    jmp FindIx_l
FindIx_no:
    xor eax, eax
FindIx_e:
    ret
FindIx endp

; IxSkip(pTx, pIx, pRec): 1 if it is a hidden reference index and the reference is empty (it is not put into
;   the index)
IxSkip proc uses esi, pTx:dword, pIx:dword, pRec:dword
    mov esi, pIx
    xor eax, eax
    test dword ptr [esi+I_FLG], IXF_HID
    jz IxSkip_e
    mov ecx, [esi+I_KF]
    mov edx, ecx
    shr edx, 3
    mov eax, pRec
    movzx edx, byte ptr [eax+edx+13]
    and ecx, 7
    bt edx, ecx
    setc al
    movzx eax, al
IxSkip_e:
    ret
IxSkip endp

; IxInsertRec(pTx, off): put a record into all the indexes of the table
IxInsertRec proc uses ebx esi edi, pTx:dword, off:dword
    local offs[65]:dword, kb[2048]:byte, rec:dword
    push off
    push pTx
    call RecPtr
    mov rec, eax
    lea eax, offs
    push eax
    push rec
    push pTx
    call RecOffsets
    mov esi, pTx
    xor ebx, ebx
IxInsertRec_l:
    cmp ebx, [esi+X_NIX]
    jae IxInsertRec_e
    imul edi, ebx, IX_SZ
    add edi, [esi+X_IX]
    push rec
    push edi
    push esi
    call IxSkip
    test eax, eax
    jnz IxInsertRec_n
    lea eax, kb
    push eax
    lea eax, offs
    push eax
    push rec
    push edi
    push esi
    call KeyFromRec
    lea ecx, kb
    push eax
    push ecx
    call Fnv
    push off
    push eax
    push edi
    call HtInsert
IxInsertRec_n:
    inc ebx
    jmp IxInsertRec_l
IxInsertRec_e:
    xor eax, eax
    ret
IxInsertRec endp

; IxRemoveRec(pTx, off): remove a record from all the indexes (before it is removed from the stream)
IxRemoveRec proc uses ebx esi edi, pTx:dword, off:dword
    local offs[65]:dword, kb[2048]:byte, rec:dword, cur:dword, hsh:dword
    push off
    push pTx
    call RecPtr
    mov rec, eax
    lea eax, offs
    push eax
    push rec
    push pTx
    call RecOffsets
    mov esi, pTx
    xor ebx, ebx
IxRemoveRec_l:
    cmp ebx, [esi+X_NIX]
    jae IxRemoveRec_e
    imul edi, ebx, IX_SZ
    add edi, [esi+X_IX]
    push rec
    push edi
    push esi
    call IxSkip
    test eax, eax
    jnz IxRemoveRec_n
    lea eax, kb
    push eax
    lea eax, offs
    push eax
    push rec
    push edi
    push esi
    call KeyFromRec
    lea ecx, kb
    push eax
    push ecx
    call Fnv
    mov hsh, eax
    mov cur, -1
IxRemoveRec_s:
    lea eax, cur
    push eax
    push hsh
    push edi
    call HtScan
    cmp eax, -1
    je IxRemoveRec_n
    cmp eax, off
    jne IxRemoveRec_s
    mov eax, cur
    dec eax
    mov ecx, [edi+I_CAP]
    dec ecx
    and eax, ecx
    push eax
    push edi
    call HtDelAt
IxRemoveRec_n:
    inc ebx
    jmp IxRemoveRec_l
IxRemoveRec_e:
    xor eax, eax
    ret
IxRemoveRec endp

; IxFind(pTx, pIx, pKey, keyLen, hash, pCur, exclOff): the next record with an equal key or -1
;   pCur: the search cursor (-1 before the first call); the record with the offset exclOff is skipped
IxFind proc uses ebx esi edi, pTx:dword, pIx:dword, pKey:dword, kLen:dword, hash:dword, pCur:dword, exclOff:dword
    local offs[65]:dword, kb[2048]:byte, base:dword
    mov esi, pTx
    push dword ptr [esi+X_CIDX]
    call DbTblPtr
    mov base, eax
IxFind_l:
    push pCur
    push hash
    push pIx
    call HtScan
    cmp eax, -1
    je IxFind_e
    mov ebx, eax
    cmp ebx, exclOff
    je IxFind_l
    mov edi, base
    add edi, ebx
    mov eax, pIx
    test dword ptr [eax+I_FLG], IXF_ID
    jnz IxFind_k
    lea eax, offs
    push eax
    push edi
    push esi
    call RecOffsets
IxFind_k:
    lea eax, kb
    push eax
    lea eax, offs
    push eax
    push edi
    push pIx
    push esi
    call KeyFromRec
    cmp eax, kLen
    jne IxFind_l
    mov ecx, eax
    push esi
    push edi
    lea esi, kb
    mov edi, pKey
    repe cmpsb
    pop edi
    pop esi
    jne IxFind_l
    mov eax, ebx
IxFind_e:
    ret
IxFind endp

; IdFind(pTx, id): the offset of the live record with this ID or -1
IdFind proc uses esi, pTx:dword, id:dword
    local cur:dword, kb:dword
    mov eax, id
    mov kb, eax
    test eax, eax
    jz IdFind_no
    mov cur, -1
    lea eax, kb
    push 4
    push eax
    call Fnv
    mov ecx, eax
    mov esi, pTx
    push -1
    lea eax, cur
    push eax
    push ecx
    push 4
    lea eax, kb
    push eax
    push dword ptr [esi+X_IX]
    push esi
    call IxFind
    ret
IdFind_no:
    mov eax, -1
    ret
IdFind endp

; ---------------------------------------------------------------- record builder
; ArenaAdd(p, n): copy bytes into the string arena; EAX = the offset or -1
ArenaAdd proc uses esi edi, p:dword, n:dword
    local need:dword, newcap:dword
    mov eax, arenaLen
    add eax, n
    inc eax
    mov need, eax
    cmp eax, arenaCap
    jbe ArenaAdd_ok
    mov ecx, arenaCap
    add ecx, ecx
    cmp ecx, 4096
    jae ArenaAdd_g1
    mov ecx, 4096
ArenaAdd_g1:
    cmp ecx, need
    jae ArenaAdd_g2
    mov ecx, need
ArenaAdd_g2:
    mov newcap, ecx
    push newcap
    push arena
    call MemRealloc
    test eax, eax
    jz ArenaAdd_bad
    mov arena, eax
    mov eax, newcap
    mov arenaCap, eax
ArenaAdd_ok:
    mov eax, arenaLen
    push eax
    mov edi, arena
    add edi, eax
    mov esi, p
    mov ecx, n
    rep movsb
    mov ecx, n
    add arenaLen, ecx
    pop eax
    ret
ArenaAdd_bad:
    mov eax, -1
    ret
ArenaAdd endp

; FdOf(fid): the descriptor of a field of the open record or 0
FdOf proc fid:dword
    mov edx, bTx
    test edx, edx
    jz FdOf_no
    mov eax, fid
    cmp eax, 1
    jb FdOf_no
    cmp eax, [edx+X_NF]
    ja FdOf_no
    dec eax
    imul eax, eax, FD_SZ
    add eax, [edx+X_FD]
    ret
FdOf_no:
    xor eax, eax
    ret
FdOf endp

; Slot(fid): the address of the field value slot (16 bytes: kind 0 value/1 empty/2 string, lo, hi)
Slot proc fid:dword
    mov eax, fid
    dec eax
    shl eax, 4
    add eax, offset bSlots
    ret
Slot endp

; BldReset(pTx): clear the builder and write the default values
BldReset proc uses ebx esi edi, pTx:dword
    mov esi, pTx
    mov bTx, esi
    mov bId, 0
    mov arenaLen, 0
    xor ebx, ebx
BldReset_l:
    cmp ebx, [esi+X_NF]
    jae BldReset_e
    imul edi, ebx, FD_SZ
    add edi, [esi+X_FD]
    mov eax, ebx
    shl eax, 4
    add eax, offset bSlots
    mov dword ptr [eax+4], 0
    mov dword ptr [eax+8], 0
    mov ecx, [edi+D_TYP]
    cmp ecx, TY_REF
    je BldReset_null
    test dword ptr [edi+D_FLG], 1
    jnz BldReset_null
    cmp ecx, TY_STR
    jb BldReset_val
    cmp ecx, TY_TEXT
    ja BldReset_val
    mov dword ptr [eax], 2
    jmp BldReset_n
BldReset_val:
    mov dword ptr [eax], 0
    mov edx, [edi+D_DLO]
    mov [eax+4], edx
    mov edx, [edi+D_DHI]
    mov [eax+8], edx
    jmp BldReset_n
BldReset_null:
    mov dword ptr [eax], 1
BldReset_n:
    inc ebx
    jmp BldReset_l
BldReset_e:
    ret
BldReset endp

; Begin a new record of table tid: all fields get default values. 0 or E_SCHEMA.
DbNew proc tid:dword
    push tid
    call GetTx
    test eax, eax
    jz DbNew_no
    push eax
    call BldReset
    xor eax, eax
    ret
DbNew_no:
    mov eax, E_SCHEMA
    ret
DbNew endp

; Give up the open record.
DbCancel proc
    mov bTx, 0
    xor eax, eax
    ret
DbCancel endp

; The ID of the record last successfully written by DbCommit.
DbLastId proc
    mov eax, lastId
    ret
DbLastId endp

; DbEdit(tid, id): open an existing record for editing
DbEdit proc uses ebx esi edi, tid:dword, id:dword
    local rec:dword, off:dword, offs[65]:dword, dp:dword, dlen:dword, slotp:dword
    push tid
    call GetTx
    test eax, eax
    jz DbEdit_sch
    mov esi, eax
    push id
    push esi
    call IdFind
    cmp eax, -1
    je DbEdit_nor
    mov off, eax
    push esi
    call BldReset
    push off
    push esi
    call RecPtr
    mov rec, eax
    lea eax, offs
    push eax
    push rec
    push esi
    call RecOffsets
    xor ebx, ebx
DbEdit_l:
    cmp ebx, [esi+X_NF]
    jae DbEdit_ok
    imul edi, ebx, FD_SZ
    add edi, [esi+X_FD]
    mov eax, ebx
    shl eax, 4
    add eax, offset bSlots
    mov slotp, eax
    mov ecx, rec
    mov eax, ebx
    shr eax, 3
    movzx eax, byte ptr [ecx+eax+13]
    mov ecx, ebx
    and ecx, 7
    bt eax, ecx
    jc DbEdit_null
    mov eax, [edi+D_TYP]
    mov ecx, offs[ebx*4]
    add ecx, rec
    mov dp, ecx
    cmp eax, TY_STR
    jb DbEdit_num
    cmp eax, TY_TEXT
    ja DbEdit_num
    push dp
    call VarGet
    mov dlen, eax
    push dlen
    push edx
    call ArenaAdd
    cmp eax, -1
    je DbEdit_mem
    mov edx, slotp
    mov dword ptr [edx], 2
    mov [edx+4], eax
    mov ecx, dlen
    mov [edx+8], ecx
    jmp DbEdit_n
DbEdit_num:
    movzx ecx, byte ptr TySz[eax]
    mov edx, slotp
    mov dword ptr [edx], 0
    mov dword ptr [edx+4], 0
    mov dword ptr [edx+8], 0
    push esi
    push edi
    mov esi, dp
    lea edi, [edx+4]
    rep movsb
    pop edi
    pop esi
    jmp DbEdit_n
DbEdit_null:
    mov edx, slotp
    mov dword ptr [edx], 1
    mov dword ptr [edx+4], 0
    mov dword ptr [edx+8], 0
DbEdit_n:
    inc ebx
    jmp DbEdit_l
DbEdit_ok:
    mov eax, id
    mov bId, eax
    xor eax, eax
    ret
DbEdit_sch:
    mov eax, E_SCHEMA
    ret
DbEdit_nor:
    mov eax, E_NOREC
    ret
DbEdit_mem:
    mov bTx, 0
    mov eax, E_MEM
    ret
DbEdit endp

; ---------------------------------------------------------------- filling fields
; DbPutInt(fid, v): INT DATE TIME FLAG ENUM REF
DbPutInt proc uses esi edi, fid:dword, v:dword
    cmp bTx, 0
    je DbPutInt_st
    push fid
    call FdOf
    test eax, eax
    jz DbPutInt_sch
    mov esi, eax
    mov ecx, [esi+D_TYP]
    cmp ecx, TY_INT
    je DbPutInt_ok
    cmp ecx, TY_DATE
    jb DbPutInt_ty
    cmp ecx, TY_REF
    ja DbPutInt_ty
DbPutInt_ok:
    push fid
    call Slot
    mov edi, eax
    mov ecx, [esi+D_TYP]
    mov eax, v
    cmp ecx, TY_ENUM
    jne DbPutInt_n1
    cmp eax, [esi+D_PAR]
    ja DbPutInt_rng
DbPutInt_n1:
    cmp ecx, TY_FLAG
    jne DbPutInt_n2
    test eax, eax
    setnz al
    movzx eax, al
DbPutInt_n2:
    cmp ecx, TY_REF
    jne DbPutInt_val
    test eax, eax
    jz DbPutInt_null
DbPutInt_val:
    mov dword ptr [edi], 0
    mov [edi+4], eax
    mov dword ptr [edi+8], 0
    xor eax, eax
    ret
DbPutInt_null:
    mov dword ptr [edi], 1
    mov dword ptr [edi+4], 0
    mov dword ptr [edi+8], 0
    xor eax, eax
    ret
DbPutInt_st:
    mov eax, E_STATE
    ret
DbPutInt_sch:
    mov eax, E_SCHEMA
    ret
DbPutInt_ty:
    mov eax, E_TYPE
    ret
DbPutInt_rng:
    mov eax, E_RANGE
    ret
DbPutInt endp

; DbPutQ(fid, lo, hi): MONEY QTY STAMP (64 bits)
DbPutQ proc uses esi edi, fid:dword, lo:dword, hi:dword
    cmp bTx, 0
    je DbPutQ_st
    push fid
    call FdOf
    test eax, eax
    jz DbPutQ_sch
    mov ecx, [eax+D_TYP]
    cmp ecx, TY_MONEY
    je DbPutQ_ok
    cmp ecx, TY_QTY
    je DbPutQ_ok
    cmp ecx, TY_STAMP
    jne DbPutQ_ty
DbPutQ_ok:
    push fid
    call Slot
    mov dword ptr [eax], 0
    mov ecx, lo
    mov [eax+4], ecx
    mov ecx, hi
    mov [eax+8], ecx
    xor eax, eax
    ret
DbPutQ_st:
    mov eax, E_STATE
    ret
DbPutQ_sch:
    mov eax, E_SCHEMA
    ret
DbPutQ_ty:
    mov eax, E_TYPE
    ret
DbPutQ endp

; DbPutBin(fid, p, len): STR TEXT (STR - not longer than param, 255 by default)
DbPutBin proc uses esi edi, fid:dword, p:dword, len:dword
    cmp bTx, 0
    je DbPutBin_st
    push fid
    call FdOf
    test eax, eax
    jz DbPutBin_sch
    mov esi, eax
    mov ecx, [esi+D_TYP]
    cmp ecx, TY_STR
    je DbPutBin_s
    cmp ecx, TY_TEXT
    jne DbPutBin_ty
    jmp DbPutBin_ok
DbPutBin_s:
    mov eax, [esi+D_PAR]
    test eax, eax
    jnz DbPutBin_m
    mov eax, 255
DbPutBin_m:
    cmp len, eax
    ja DbPutBin_len
DbPutBin_ok:
    push len
    push p
    call ArenaAdd
    cmp eax, -1
    je DbPutBin_mem
    mov esi, eax
    push fid
    call Slot
    mov dword ptr [eax], 2
    mov [eax+4], esi
    mov ecx, len
    mov [eax+8], ecx
    xor eax, eax
    ret
DbPutBin_st:
    mov eax, E_STATE
    ret
DbPutBin_sch:
    mov eax, E_SCHEMA
    ret
DbPutBin_ty:
    mov eax, E_TYPE
    ret
DbPutBin_len:
    mov eax, E_LEN
    ret
DbPutBin_mem:
    mov eax, E_MEM
    ret
DbPutBin endp

; DbPutStr(fid, psz)
DbPutStr proc fid:dword, psz:dword
    push psz
    call StrLen
    push eax
    push psz
    push fid
    call DbPutBin
    ret
DbPutStr endp

; DbPutNull(fid)
DbPutNull proc uses esi, fid:dword
    cmp bTx, 0
    je DbPutNull_st
    push fid
    call FdOf
    test eax, eax
    jz DbPutNull_sch
    test dword ptr [eax+D_FLG], 1
    jz DbPutNull_nul
    push fid
    call Slot
    mov dword ptr [eax], 1
    mov dword ptr [eax+4], 0
    mov dword ptr [eax+8], 0
    xor eax, eax
    ret
DbPutNull_st:
    mov eax, E_STATE
    ret
DbPutNull_sch:
    mov eax, E_SCHEMA
    ret
DbPutNull_nul:
    mov eax, E_NULL
    ret
DbPutNull endp

; ---------------------------------------------------------------- writing the builder to the table
; EncodeSlots(id, rev): assemble a record into the buffer rb; EAX = the length or 0 (no memory)
EncodeSlots proc uses ebx esi edi, id:dword, rev:dword
    local bnd:dword, nbyt:dword, sz:dword, slotp:dword, slen:dword
    mov esi, bTx
    mov eax, [esi+X_NB]
    mov nbyt, eax
    add eax, 13
    mov bnd, eax
    xor ebx, ebx
EncodeSlots_b:
    cmp ebx, [esi+X_NF]
    jae EncodeSlots_g
    imul edi, ebx, FD_SZ
    add edi, [esi+X_FD]
    mov eax, [edi+D_TYP]
    movzx eax, byte ptr TySz[eax]
    test eax, eax
    jnz EncodeSlots_a
    mov eax, 5
    mov edx, ebx
    shl edx, 4
    cmp dword ptr bSlots[edx], 2
    jne EncodeSlots_a
    add eax, dword ptr bSlots[edx+8]
EncodeSlots_a:
    add bnd, eax
    inc ebx
    jmp EncodeSlots_b
EncodeSlots_g:
    mov eax, bnd
    add eax, 16
    cmp eax, rbCap
    jbe EncodeSlots_w
    mov ecx, rbCap
    add ecx, ecx
    cmp ecx, 1024
    jae EncodeSlots_g1
    mov ecx, 1024
EncodeSlots_g1:
    cmp ecx, eax
    jae EncodeSlots_g2
    mov ecx, eax
EncodeSlots_g2:
    mov bnd, ecx
    push bnd
    push rb
    call MemRealloc
    test eax, eax
    jz EncodeSlots_mem
    mov rb, eax
    mov eax, bnd
    mov rbCap, eax
EncodeSlots_w:
    mov edi, rb
    mov dword ptr [edi], 0
    mov eax, id
    mov [edi+4], eax
    mov eax, rev
    mov [edi+8], eax
    mov dword ptr [edi+12], 0
    mov ecx, nbyt
    add edi, 13
    xor eax, eax
    rep stosb
    xor ebx, ebx
EncodeSlots_f:
    cmp ebx, [esi+X_NF]
    jae EncodeSlots_done
    imul edx, ebx, FD_SZ
    add edx, [esi+X_FD]
    mov eax, [edx+D_TYP]
    movzx eax, byte ptr TySz[eax]
    mov sz, eax
    mov edx, ebx
    shl edx, 4
    add edx, offset bSlots
    mov slotp, edx
    mov eax, [edx]
    cmp eax, 1
    je EncodeSlots_nul
    cmp eax, 2
    je EncodeSlots_str
    mov ecx, sz
    push esi
    mov esi, slotp
    add esi, 4
    rep movsb
    pop esi
    jmp EncodeSlots_n
EncodeSlots_nul:
    mov ecx, ebx
    and ecx, 7
    mov eax, 1
    shl eax, cl
    mov edx, ebx
    shr edx, 3
    add edx, rb
    or [edx+13], al
    mov ecx, sz
    test ecx, ecx
    jnz EncodeSlots_z
    mov ecx, 1
EncodeSlots_z:
    xor eax, eax
    rep stosb
    jmp EncodeSlots_n
EncodeSlots_str:
    mov edx, slotp
    mov eax, [edx+8]
    mov slen, eax
    push slen
    push edi
    call VarPut
    mov edi, eax
    mov edx, slotp
    mov ecx, slen
    push esi
    mov esi, arena
    add esi, [edx+4]
    rep movsb
    pop esi
EncodeSlots_n:
    inc ebx
    jmp EncodeSlots_f
EncodeSlots_done:
    mov eax, edi
    sub eax, rb
    mov edx, rb
    mov [edx], eax
    ret
EncodeSlots_mem:
    xor eax, eax
    ret
EncodeSlots endp

; DbCommit(): check the open record and write it to the table
;   order of checks: E_NOREC (the record to be edited has disappeared) -> E_NULL -> E_BADREF -> E_DUP
DbCommit proc uses ebx esi edi
    local oldOff:dword, rlen:dword, cur:dword, hsh:dword, klen:dword, newOff:dword, idv:dword, revv:dword
    local offs[65]:dword, kb[2048]:byte
    mov esi, bTx
    test esi, esi
    jz DbCommit_st
    mov oldOff, -1
    cmp bId, 0
    je DbCommit_nul
    push bId
    push esi
    call IdFind
    cmp eax, -1
    je DbCommit_nor
    mov oldOff, eax
DbCommit_nul:
    xor ebx, ebx
DbCommit_n1:
    cmp ebx, [esi+X_NF]
    jae DbCommit_ref0
    mov edx, ebx
    shl edx, 4
    cmp dword ptr bSlots[edx], 1
    jne DbCommit_n2
    imul edi, ebx, FD_SZ
    add edi, [esi+X_FD]
    test dword ptr [edi+D_FLG], 1
    jz DbCommit_isnull
DbCommit_n2:
    inc ebx
    jmp DbCommit_n1
DbCommit_ref0:
    xor ebx, ebx
DbCommit_r1:
    cmp ebx, [esi+X_NF]
    jae DbCommit_enc
    imul edi, ebx, FD_SZ
    add edi, [esi+X_FD]
    cmp dword ptr [edi+D_TYP], TY_REF
    jne DbCommit_r2
    mov edx, ebx
    shl edx, 4
    cmp dword ptr bSlots[edx], 0
    jne DbCommit_r2
    push dword ptr [edi+D_PAR]
    call GetTx
    test eax, eax
    jz DbCommit_sch
    mov edx, ebx
    shl edx, 4
    push dword ptr bSlots[edx+4]
    push eax
    call IdFind
    cmp eax, -1
    je DbCommit_badref
DbCommit_r2:
    inc ebx
    jmp DbCommit_r1
DbCommit_enc:
    push 0
    push 0
    call EncodeSlots
    test eax, eax
    jz DbCommit_mem
    mov rlen, eax
    mov ebx, 1
DbCommit_u1:
    cmp ebx, [esi+X_NIX]
    jae DbCommit_ids
    imul edi, ebx, IX_SZ
    add edi, [esi+X_IX]
    mov eax, [edi+I_FLG]
    test eax, IXF_UNIQ
    jz DbCommit_u2
    test eax, IXF_HID
    jnz DbCommit_u2
    lea eax, offs
    push eax
    push rb
    push esi
    call RecOffsets
    lea eax, kb
    push eax
    lea eax, offs
    push eax
    push rb
    push edi
    push esi
    call KeyFromRec
    mov klen, eax
    lea ecx, kb
    push eax
    push ecx
    call Fnv
    mov hsh, eax
    mov cur, -1
    push oldOff
    lea eax, cur
    push eax
    push hsh
    push klen
    lea eax, kb
    push eax
    push edi
    push esi
    call IxFind
    cmp eax, -1
    jne DbCommit_dup
DbCommit_u2:
    inc ebx
    jmp DbCommit_u1
DbCommit_ids:
    cmp oldOff, -1
    je DbCommit_newid
    push oldOff
    push esi
    call RecPtr
    mov ecx, [eax+8]
    inc ecx
    mov revv, ecx
    mov eax, bId
    mov idv, eax
    jmp DbCommit_app
DbCommit_newid:
    push dword ptr [esi+X_CIDX]
    call DbNextId
    test eax, eax
    jz DbCommit_full
    mov idv, eax
    mov revv, 1
DbCommit_app:
    mov edx, rb
    mov eax, idv
    mov [edx+4], eax
    mov eax, revv
    mov [edx+8], eax
    push rlen
    push rb
    push dword ptr [esi+X_CIDX]
    call DbTblAppend
    cmp eax, -1
    je DbCommit_mem
    mov newOff, eax
    cmp oldOff, -1
    je DbCommit_ins
    push oldOff
    push esi
    call IxRemoveRec
    push oldOff
    push dword ptr [esi+X_CIDX]
    call DbTblKill
DbCommit_ins:
    push newOff
    push esi
    call IxInsertRec
    mov eax, idv
    mov lastId, eax
    mov bTx, 0
    inc chg
    mov eax, [esi+X_TID]
    cmp eax, 904
    je DbCommit_ok
    cmp eax, 900
    je DbCommit_ok
    cmp jrnOn, 0
    je DbCommit_ok
    xor ecx, ecx
    cmp oldOff, -1
    je DbCommit_op
    mov ecx, 1
DbCommit_op:
    push ecx
    push idv
    push eax
    call JrnAdd
DbCommit_ok:
    xor eax, eax
    ret
DbCommit_st:
    mov eax, E_STATE
    ret
DbCommit_nor:
    mov eax, E_NOREC
    ret
DbCommit_isnull:
    mov eax, E_NULL
    ret
DbCommit_sch:
    mov eax, E_SCHEMA
    ret
DbCommit_badref:
    mov eax, E_BADREF
    ret
DbCommit_dup:
    mov eax, E_DUP
    ret
DbCommit_full:
    mov eax, E_FULL
    ret
DbCommit_mem:
    mov eax, E_MEM
    ret
DbCommit endp

; ---------------------------------------------------------------- reading
; SetCur(pTx, off): make a record current and parse the offsets of its fields
SetCur proc uses esi, pTx:dword, off:dword
    mov eax, pTx
    mov curTx, eax
    mov ecx, off
    mov curOff, ecx
    push off
    push pTx
    call RecPtr
    mov esi, eax
    push offset curFoff
    push esi
    push pTx
    call RecOffsets
    mov eax, [esi+4]
    ret
SetCur endp

; ScanLive(pTx, off): the offset of the first live record starting from off, or -1
ScanLive proc uses ebx esi edi, pTx:dword, off:dword
    mov esi, pTx
    push dword ptr [esi+X_CIDX]
    call DbTblLen
    mov ebx, eax
    push dword ptr [esi+X_CIDX]
    call DbTblPtr
    mov edi, eax
    mov eax, off
ScanLive_l:
    lea ecx, [eax+13]
    cmp ecx, ebx
    ja ScanLive_no
    mov edx, [edi+eax]
    cmp edx, 13
    jb ScanLive_no
    test byte ptr [edi+eax+12], 1
    jz ScanLive_e
    add eax, edx
    jmp ScanLive_l
ScanLive_no:
    mov eax, -1
ScanLive_e:
    ret
ScanLive endp

; DbRead(tid, id): select the current record. 0 or E_NOREC / E_SCHEMA
DbRead proc uses esi, tid:dword, id:dword
    push tid
    call GetTx
    test eax, eax
    jz DbRead_sch
    mov esi, eax
    push id
    push esi
    call IdFind
    cmp eax, -1
    je DbRead_nor
    push eax
    push esi
    call SetCur
    xor eax, eax
    ret
DbRead_sch:
    mov eax, E_SCHEMA
    ret
DbRead_nor:
    mov eax, E_NOREC
    ret
DbRead endp

; DbFirst(tid) -> the ID of the first record of the table (in stream order) or 0
DbFirst proc uses esi, tid:dword
    mov curTx, 0
    push tid
    call GetTx
    test eax, eax
    jz DbFirst_no
    mov esi, eax
    push 0
    push esi
    call ScanLive
    cmp eax, -1
    je DbFirst_no
    push eax
    push esi
    call SetCur
    ret
DbFirst_no:
    xor eax, eax
    ret
DbFirst endp

; DbNext() -> the ID of the next record or 0 (after that there is no current record)
DbNext proc uses esi
    mov esi, curTx
    test esi, esi
    jz DbNext_no
    push curOff
    push esi
    call RecPtr
    mov ecx, curOff
    add ecx, [eax]
    push ecx
    push esi
    call ScanLive
    cmp eax, -1
    je DbNext_end
    push eax
    push esi
    call SetCur
    ret
DbNext_end:
    mov curTx, 0
DbNext_no:
    xor eax, eax
    ret
DbNext endp

; CurLoc(fid): EAX = the field descriptor, EDX = the pointer to the value in the record, ECX = 1 if empty;
;   EAX=0 on an error
CurLoc proc uses ebx, fid:dword
    mov edx, curTx
    test edx, edx
    jz CurLoc_no
    mov eax, fid
    cmp eax, 1
    jb CurLoc_no
    cmp eax, [edx+X_NF]
    ja CurLoc_no
    mov ebx, eax
    dec ebx
    imul eax, ebx, FD_SZ
    add eax, [edx+X_FD]
    push eax
    push curOff
    push edx
    call RecPtr
    mov edx, eax
    mov ecx, ebx
    shr ecx, 3
    movzx ecx, byte ptr [edx+ecx+13]
    mov eax, ebx
    and eax, 7
    bt ecx, eax
    setc cl
    movzx ecx, cl
    add edx, curFoff[ebx*4]
    pop eax
    ret
CurLoc_no:
    xor eax, eax
    xor ecx, ecx
    xor edx, edx
    ret
CurLoc endp

; The ID of the current record (0 - there is none).
DbGetId proc
    xor eax, eax
    cmp curTx, 0
    je DbGetId_e
    push curOff
    push curTx
    call RecPtr
    mov eax, [eax+4]
DbGetId_e:
    ret
DbGetId endp

; The version number of the current record (1 on creation, grows by 1 with every edit).
DbGetRev proc
    xor eax, eax
    cmp curTx, 0
    je DbGetRev_e
    push curOff
    push curTx
    call RecPtr
    mov eax, [eax+8]
DbGetRev_e:
    ret
DbGetRev endp

; DbGetInt(fid): the value of INT DATE TIME FLAG ENUM REF (empty or a wrong type - 0)
DbGetInt proc fid:dword
    push fid
    call CurLoc
    test eax, eax
    jz DbGetInt_z
    test ecx, ecx
    jnz DbGetInt_z
    mov eax, [eax+D_TYP]
    cmp eax, TY_FLAG
    je DbGetInt_b
    cmp eax, TY_ENUM
    je DbGetInt_w
    cmp eax, TY_INT
    je DbGetInt_d
    cmp eax, TY_DATE
    je DbGetInt_d
    cmp eax, TY_TIME
    je DbGetInt_d
    cmp eax, TY_REF
    je DbGetInt_d
DbGetInt_z:
    xor eax, eax
    ret
DbGetInt_b:
    movzx eax, byte ptr [edx]
    ret
DbGetInt_w:
    movzx eax, word ptr [edx]
    ret
DbGetInt_d:
    mov eax, [edx]
    ret
DbGetInt endp

; DbGetQ(fid): EDX:EAX the value of MONEY QTY STAMP
DbGetQ proc fid:dword
    push fid
    call CurLoc
    test eax, eax
    jz DbGetQ_z
    test ecx, ecx
    jnz DbGetQ_z
    mov eax, [eax+D_TYP]
    cmp eax, TY_MONEY
    je DbGetQ_g
    cmp eax, TY_QTY
    je DbGetQ_g
    cmp eax, TY_STAMP
    je DbGetQ_g
DbGetQ_z:
    xor eax, eax
    xor edx, edx
    ret
DbGetQ_g:
    mov eax, [edx]
    mov edx, [edx+4]
    ret
DbGetQ endp

; DbIsNull(fid): 1 if the value is empty (or the field is not found)
DbIsNull proc fid:dword
    push fid
    call CurLoc
    test eax, eax
    jnz DbIsNull_e
    mov ecx, 1
DbIsNull_e:
    mov eax, ecx
    ret
DbIsNull endp

; DbGetPtr(fid, pLen): a pointer to the string bytes inside the record (until the next change) and the length
DbGetPtr proc fid:dword, pLen:dword
    push fid
    call CurLoc
    test eax, eax
    jz DbGetPtr_z
    test ecx, ecx
    jnz DbGetPtr_z
    mov eax, [eax+D_TYP]
    cmp eax, TY_STR
    jb DbGetPtr_z
    cmp eax, TY_TEXT
    ja DbGetPtr_z
    push edx
    call VarGet
    mov ecx, pLen
    test ecx, ecx
    jz DbGetPtr_p
    mov [ecx], eax
DbGetPtr_p:
    mov eax, edx
    ret
DbGetPtr_z:
    mov ecx, pLen
    test ecx, ecx
    jz DbGetPtr_n
    mov dword ptr [ecx], 0
DbGetPtr_n:
    xor eax, eax
    ret
DbGetPtr endp

; DbGetStr(fid, pDst, cap): a copy of the string with a terminating zero (at most cap-1 bytes); EAX = the full
;   length
DbGetStr proc uses esi edi, fid:dword, pDst:dword, cap:dword
    local n:dword
    lea eax, n
    push eax
    push fid
    call DbGetPtr
    mov esi, eax
    mov edi, pDst
    mov ecx, cap
    test ecx, ecx
    jz DbGetStr_e
    dec ecx
    cmp ecx, n
    jbe DbGetStr_c
    mov ecx, n
DbGetStr_c:
    test esi, esi
    jnz DbGetStr_m
    xor ecx, ecx
DbGetStr_m:
    rep movsb
    mov byte ptr [edi], 0
DbGetStr_e:
    mov eax, n
    ret
DbGetStr endp

; DbCount(tid): the number of live records
DbCount proc tid:dword
    push tid
    call GetTx
    test eax, eax
    jz DbCount_e
    push dword ptr [eax+X_CIDX]
    call DbTblCount
DbCount_e:
    ret
DbCount endp

; DbExists(tid, id): 1/0
DbExists proc tid:dword, id:dword
    push tid
    call GetTx
    test eax, eax
    jz DbExists_no
    push id
    push eax
    call IdFind
    cmp eax, -1
    je DbExists_no
    mov eax, 1
    ret
DbExists_no:
    xor eax, eax
    ret
DbExists endp

; ---------------------------------------------------------------- key search
DbKeyBegin proc uses esi, tid:dword, ixid:dword
    mov keyTx, 0
    push tid
    call GetTx
    test eax, eax
    jz DbKeyBegin_sch
    mov esi, eax
    push ixid
    push esi
    call FindIx
    test eax, eax
    jz DbKeyBegin_sch
    mov keyIx, eax
    mov keyTx, esi
    mov keyPos, 0
    mov keyLen, 0
    mov keyErr, 0
    xor eax, eax
    ret
DbKeyBegin_sch:
    mov eax, E_SCHEMA
    ret
DbKeyBegin endp

; KeyFd(): the descriptor of the next key field or 0 (the error is in keyErr; E_STATE if the key was not
;   begun)
KeyFd proc
    cmp keyTx, 0
    je KeyFd_st
    cmp keyErr, 0
    jne KeyFd_no
    mov ecx, keyIx
    mov eax, keyPos
    cmp eax, [ecx+I_NK]
    jae KeyFd_bad
    mov eax, [ecx+eax*4+I_KF]
    imul eax, eax, FD_SZ
    mov edx, keyTx
    add eax, [edx+X_FD]
    ret
KeyFd_bad:
    mov keyErr, E_TYPE
KeyFd_no:
    xor eax, eax
    ret
KeyFd_st:
    xor eax, eax
    ret
KeyFd endp

; KeyErrRet(): the error code for the caller when KeyFd=0
KeyErrRet proc
    mov eax, E_STATE
    cmp keyTx, 0
    je KeyErrRet_e
    mov eax, keyErr
KeyErrRet_e:
    ret
KeyErrRet endp

; KeyAdd(typ, isnull, pData, dataLen): add a component
KeyAdd proc uses esi, typ:dword, isnull:dword, pData:dword, dataLen:dword
    mov ecx, keyIx
    mov eax, [ecx+I_FLG]
    shr eax, 1
    and eax, 1
    lea edx, keyBuf
    add edx, keyLen
    push dataLen
    push pData
    push isnull
    push eax
    push typ
    push edx
    call KeyField
    sub eax, offset keyBuf
    mov keyLen, eax
    inc keyPos
    xor eax, eax
    ret
KeyAdd endp

; The next key component is a number (INT DATE TIME FLAG ENUM REF; for REF the value 0 means "no reference").
DbKeyInt proc uses esi, v:dword
    local val:dword
    call KeyFd
    test eax, eax
    jz DbKeyInt_er
    mov esi, eax
    mov ecx, [esi+D_TYP]
    cmp ecx, TY_INT
    je DbKeyInt_ok
    cmp ecx, TY_DATE
    jb DbKeyInt_ty
    cmp ecx, TY_REF
    ja DbKeyInt_ty
DbKeyInt_ok:
    mov eax, v
    cmp ecx, TY_FLAG
    jne DbKeyInt_a
    test eax, eax
    setnz al
    movzx eax, al
DbKeyInt_a:
    mov val, eax
    xor edx, edx
    cmp ecx, TY_REF
    jne DbKeyInt_b
    test eax, eax
    setz dl
DbKeyInt_b:
    push 0
    lea eax, val
    push eax
    push edx
    push ecx
    call KeyAdd
    ret
DbKeyInt_ty:
    mov keyErr, E_TYPE
    mov eax, E_TYPE
    ret
DbKeyInt_er:
    call KeyErrRet
    ret
DbKeyInt endp

; The next key component is a 64-bit number (MONEY QTY STAMP).
DbKeyQ proc uses esi, lo:dword, hi:dword
    local val[2]:dword
    call KeyFd
    test eax, eax
    jz DbKeyQ_er
    mov ecx, [eax+D_TYP]
    cmp ecx, TY_MONEY
    je DbKeyQ_ok
    cmp ecx, TY_QTY
    je DbKeyQ_ok
    cmp ecx, TY_STAMP
    jne DbKeyQ_ty
DbKeyQ_ok:
    mov eax, lo
    mov val, eax
    mov eax, hi
    mov val[4], eax
    push 0
    lea eax, val
    push eax
    push 0
    push ecx
    call KeyAdd
    ret
DbKeyQ_ty:
    mov keyErr, E_TYPE
    mov eax, E_TYPE
    ret
DbKeyQ_er:
    call KeyErrRet
    ret
DbKeyQ endp

; The next key component is a CP1251 string (for case-insensitive indexes the comparison is by upper case).
DbKeyStr proc uses esi, psz:dword
    call KeyFd
    test eax, eax
    jz DbKeyStr_er
    mov ecx, [eax+D_TYP]
    cmp ecx, TY_STR
    jb DbKeyStr_ty
    cmp ecx, TY_TEXT
    ja DbKeyStr_ty
    push ecx
    push psz
    call StrLen
    pop ecx
    push eax
    push psz
    push 0
    push ecx
    call KeyAdd
    ret
DbKeyStr_ty:
    mov keyErr, E_TYPE
    mov eax, E_TYPE
    ret
DbKeyStr_er:
    call KeyErrRet
    ret
DbKeyStr endp

; The next key component is "empty".
DbKeyNull proc
    call KeyFd
    test eax, eax
    jz DbKeyNull_er
    mov ecx, [eax+D_TYP]
    push 0
    push 0
    push 1
    push ecx
    call KeyAdd
    ret
DbKeyNull_er:
    call KeyErrRet
    ret
DbKeyNull endp

; KeyReady(): 1 if the key has been begun, has no errors and is completely filled
KeyReady proc
    xor eax, eax
    cmp keyTx, 0
    je KeyReady_e
    cmp keyErr, 0
    jne KeyReady_e
    mov ecx, keyIx
    mov edx, keyPos
    cmp edx, [ecx+I_NK]
    jne KeyReady_e
    mov eax, 1
KeyReady_e:
    ret
KeyReady endp

; DbKeyFind() -> the ID of the first record with this key (it becomes the current one) or 0
DbKeyFind proc uses esi
    local cur:dword, hsh:dword
    call KeyReady
    test eax, eax
    jz DbKeyFind_no
    push keyLen
    push offset keyBuf
    call Fnv
    mov hsh, eax
    mov cur, -1
    push -1
    lea eax, cur
    push eax
    push hsh
    push keyLen
    push offset keyBuf
    push keyIx
    push keyTx
    call IxFind
    cmp eax, -1
    je DbKeyFind_no
    push eax
    push keyTx
    call SetCur
    ret
DbKeyFind_no:
    xor eax, eax
    ret
DbKeyFind endp

; SortIds(p, n): ascending sort (the Shell method)
SortIds proc uses ebx esi edi, p:dword, n:dword
    mov esi, p
    mov ebx, n
    shr ebx, 1
SortIds_g:
    test ebx, ebx
    jz SortIds_e
    mov edi, ebx
SortIds_i:
    cmp edi, n
    jae SortIds_gn
    mov eax, [esi+edi*4]
    mov ecx, edi
SortIds_j:
    cmp ecx, ebx
    jb SortIds_pl
    mov edx, ecx
    sub edx, ebx
    mov edx, [esi+edx*4]
    cmp edx, eax
    jbe SortIds_pl
    mov [esi+ecx*4], edx
    sub ecx, ebx
    jmp SortIds_j
SortIds_pl:
    mov [esi+ecx*4], eax
    inc edi
    jmp SortIds_i
SortIds_gn:
    shr ebx, 1
    jmp SortIds_g
SortIds_e:
    ret
SortIds endp

; DbKeyAll(pBuf, cap) -> the number of IDs written (ascending); IDs beyond cap are dropped
DbKeyAll proc uses ebx esi edi, pBuf:dword, cap:dword
    local cur:dword, hsh:dword, cnt:dword
    mov cnt, 0
    call KeyReady
    test eax, eax
    jz DbKeyAll_e
    push keyLen
    push offset keyBuf
    call Fnv
    mov hsh, eax
    mov cur, -1
DbKeyAll_l:
    push -1
    lea eax, cur
    push eax
    push hsh
    push keyLen
    push offset keyBuf
    push keyIx
    push keyTx
    call IxFind
    cmp eax, -1
    je DbKeyAll_s
    mov ecx, cnt
    cmp ecx, cap
    jae DbKeyAll_l
    push eax
    push keyTx
    call RecPtr
    mov edx, [eax+4]
    mov ecx, cnt
    mov eax, pBuf
    mov [eax+ecx*4], edx
    inc cnt
    jmp DbKeyAll_l
DbKeyAll_s:
    push cnt
    push pBuf
    call SortIds
DbKeyAll_e:
    mov eax, cnt
    ret
DbKeyAll endp

; ---------------------------------------------------------------- deletion taking references into account
; LstNew(pLst, stride): room for a new list entry {ptr,cnt,cap}; EAX = the address or 0
LstNew proc uses ebx, pLst:dword, stride:dword
    mov ebx, pLst
    mov eax, [ebx+4]
    cmp eax, [ebx+8]
    jb LstNew_ok
    mov ecx, [ebx+8]
    add ecx, ecx
    cmp ecx, 64
    jae LstNew_g
    mov ecx, 64
LstNew_g:
    push ecx
    mov eax, ecx
    imul eax, stride
    push eax
    push dword ptr [ebx]
    call MemRealloc
    pop ecx
    test eax, eax
    jz LstNew_bad
    mov [ebx], eax
    mov [ebx+8], ecx
LstNew_ok:
    mov eax, [ebx+4]
    imul eax, stride
    add eax, [ebx]
    inc dword ptr [ebx+4]
    ret
LstNew_bad:
    xor eax, eax
    ret
LstNew endp

; Free a list {pointer, count, capacity}.
LstFree proc uses ebx, pLst:dword
    mov ebx, pLst
    push dword ptr [ebx]
    call RdMemFree
    mov dword ptr [ebx], 0
    mov dword ptr [ebx+4], 0
    mov dword ptr [ebx+8], 0
    ret
LstFree endp

; SetMark(pTx, off, on): a temporary mark "in the deletion set" (bit 2 of the record flags)
SetMark proc pTx:dword, off:dword, on_:dword
    push off
    push pTx
    call RecPtr
    cmp on_, 0
    je SetMark_off
    or byte ptr [eax+12], 4
    ret
SetMark_off:
    and byte ptr [eax+12], 0FBh
    ret
SetMark endp

; 1 if the record is marked as belonging to the deletion set.
IsMarked proc pTx:dword, off:dword
    push off
    push pTx
    call RecPtr
    movzx eax, byte ptr [eax+12]
    shr eax, 2
    and eax, 1
    ret
IsMarked endp

; DbDelete(tid, id): delete a record; the reference rules: restrict - refusal (E_REFERENCED),
; cascade - delete the dependent ones, setnull - clear the reference. The open builder record is cancelled.
DbDelete proc uses ebx esi edi, tid:dword, id:dword
    local dlst[3]:dword, ck[3]:dword, i:dword, sid:dword, stx:dword, soff:dword, cur:dword, hsh:dword
    local kb[8]:byte, child:dword, blocked:dword, rc:dword
    push tid
    call GetTx
    test eax, eax
    jz DbDelete_sch
    mov esi, eax
    push id
    push esi
    call IdFind
    cmp eax, -1
    je DbDelete_nor
    mov soff, eax
    mov bTx, 0
    mov dword ptr dlst, 0
    mov dword ptr dlst[4], 0
    mov dword ptr dlst[8], 0
    mov dword ptr ck, 0
    mov dword ptr ck[4], 0
    mov dword ptr ck[8], 0
    mov blocked, 0
    push 8
    lea eax, dlst
    push eax
    call LstNew
    test eax, eax
    jz DbDelete_mem
    mov [eax], esi
    mov ecx, soff
    mov [eax+4], ecx
    push 1
    push soff
    push esi
    call SetMark
    mov i, 0
DbDelete_m:
    mov ecx, i
    cmp ecx, dlst[4]
    jae DbDelete_chk
    mov eax, dlst
    mov edx, [eax+ecx*8]
    mov stx, edx
    mov edx, [eax+ecx*8+4]
    mov soff, edx
    push soff
    push stx
    call RecPtr
    mov eax, [eax+4]
    mov sid, eax
    xor ebx, ebx
DbDelete_r:
    cmp ebx, rlCnt
    jae DbDelete_mn
    imul edi, ebx, RL_SZ
    add edi, rlArr
    mov ecx, stx
    mov eax, [edi+L_TGT]
    cmp eax, [ecx+X_TID]
    jne DbDelete_rn
    mov byte ptr kb, 1
    mov eax, sid
    mov dword ptr kb[1], eax
    lea eax, kb
    push 5
    push eax
    call Fnv
    mov hsh, eax
    mov cur, -1
DbDelete_c:
    push -1
    lea eax, cur
    push eax
    push hsh
    push 5
    lea eax, kb
    push eax
    push dword ptr [edi+L_IX]
    push dword ptr [edi+L_SRC]
    call IxFind
    cmp eax, -1
    je DbDelete_rn
    mov child, eax
    cmp dword ptr [edi+L_RULE], 1
    jne DbDelete_ck
    push child
    push dword ptr [edi+L_SRC]
    call IsMarked
    test eax, eax
    jnz DbDelete_c
    push 8
    lea eax, dlst
    push eax
    call LstNew
    test eax, eax
    jz DbDelete_mem
    mov ecx, [edi+L_SRC]
    mov [eax], ecx
    mov ecx, child
    mov [eax+4], ecx
    push 1
    push child
    push dword ptr [edi+L_SRC]
    call SetMark
    jmp DbDelete_c
DbDelete_ck:
    push 16
    lea eax, ck
    push eax
    call LstNew
    test eax, eax
    jz DbDelete_mem
    mov rc, eax
    mov ecx, [edi+L_RULE]
    mov [eax], ecx
    mov ecx, [edi+L_SRC]
    mov [eax+4], ecx
    mov ecx, [edi+L_FPOS]
    mov [eax+12], ecx
    mov ecx, child
    cmp dword ptr [edi+L_RULE], 0
    je DbDelete_ckv
    push child
    push dword ptr [edi+L_SRC]
    call RecPtr
    mov ecx, [eax+4]
DbDelete_ckv:
    mov eax, rc
    mov [eax+8], ecx
    jmp DbDelete_c
DbDelete_rn:
    inc ebx
    jmp DbDelete_r
DbDelete_mn:
    inc i
    jmp DbDelete_m
DbDelete_chk:
    xor ebx, ebx
DbDelete_k1:
    cmp ebx, ck[4]
    jae DbDelete_k9
    mov edx, ck
    mov eax, ebx
    shl eax, 4
    add edx, eax
    cmp dword ptr [edx], 0
    jne DbDelete_k2
    push dword ptr [edx+8]
    push dword ptr [edx+4]
    call IsMarked
    test eax, eax
    jnz DbDelete_k2
    mov blocked, 1
    jmp DbDelete_k9
DbDelete_k2:
    inc ebx
    jmp DbDelete_k1
DbDelete_k9:
    cmp blocked, 0
    jne DbDelete_blk
    xor ebx, ebx
DbDelete_s1:
    cmp ebx, ck[4]
    jae DbDelete_s9
    mov edx, ck
    mov eax, ebx
    shl eax, 4
    add edx, eax
    cmp dword ptr [edx], 2
    jne DbDelete_s2
    mov edi, [edx+4]
    mov eax, [edx+8]
    mov sid, eax
    mov eax, [edx+12]
    mov child, eax
    push sid
    push edi
    call IdFind
    cmp eax, -1
    je DbDelete_s2
    push eax
    push edi
    call IsMarked
    test eax, eax
    jnz DbDelete_s2
    push sid
    push dword ptr [edi+X_TID]
    call DbEdit
    test eax, eax
    jnz DbDelete_s2
    mov eax, child
    inc eax
    push eax
    call DbPutNull
    call DbCommit
    call DbCancel
DbDelete_s2:
    inc ebx
    jmp DbDelete_s1
DbDelete_s9:
    xor ebx, ebx
DbDelete_d1:
    cmp ebx, dlst[4]
    jae DbDelete_ok
    mov edx, dlst
    mov esi, [edx+ebx*8]
    mov edi, [edx+ebx*8+4]
    push 0
    push edi
    push esi
    call SetMark
    push edi
    push esi
    call RecPtr
    mov eax, [eax+4]
    mov sid, eax
    push edi
    push esi
    call IxRemoveRec
    push edi
    push dword ptr [esi+X_CIDX]
    call DbTblKill
    inc chg
    mov eax, [esi+X_TID]
    cmp eax, 904
    je DbDelete_d2
    cmp eax, 900
    je DbDelete_d2
    cmp jrnOn, 0
    je DbDelete_d2
    push 2
    push sid
    push eax
    call JrnAdd
DbDelete_d2:
    inc ebx
    jmp DbDelete_d1
DbDelete_ok:
    lea eax, dlst
    push eax
    call LstFree
    lea eax, ck
    push eax
    call LstFree
    xor eax, eax
    ret
DbDelete_blk:
    xor ebx, ebx
DbDelete_u1:
    cmp ebx, dlst[4]
    jae DbDelete_u9
    mov edx, dlst
    push 0
    push dword ptr [edx+ebx*8+4]
    push dword ptr [edx+ebx*8]
    call SetMark
    inc ebx
    jmp DbDelete_u1
DbDelete_u9:
    lea eax, dlst
    push eax
    call LstFree
    lea eax, ck
    push eax
    call LstFree
    mov eax, E_REFERENCED
    ret
DbDelete_sch:
    mov eax, E_SCHEMA
    ret
DbDelete_nor:
    mov eax, E_NOREC
    ret
DbDelete_mem:
    mov eax, E_MEM
    ret
DbDelete endp

; ---------------------------------------------------------------- runtime: tables, references, indexes
; RebuildIndexes(pTx): rebuild all the indexes of the table from the live records
RebuildIndexes proc uses ebx esi edi, pTx:dword
    local cap:dword
    mov esi, pTx
    push dword ptr [esi+X_CIDX]
    call DbTblCount
    add eax, eax
    mov cap, 16
RebuildIndexes_c:
    mov ecx, cap
    cmp ecx, eax
    jae RebuildIndexes_r
    add cap, ecx
    jmp RebuildIndexes_c
RebuildIndexes_r:
    xor ebx, ebx
RebuildIndexes_l:
    cmp ebx, [esi+X_NIX]
    jae RebuildIndexes_i
    imul eax, ebx, IX_SZ
    add eax, [esi+X_IX]
    push cap
    push eax
    call HtReset
    inc ebx
    jmp RebuildIndexes_l
RebuildIndexes_i:
    push 0
    push esi
    call ScanLive
RebuildIndexes_n:
    cmp eax, -1
    je RebuildIndexes_e
    mov edi, eax
    push edi
    push esi
    call IxInsertRec
    push edi
    push esi
    call RecPtr
    mov ecx, edi
    add ecx, [eax]
    push ecx
    push esi
    call ScanLive
    jmp RebuildIndexes_n
RebuildIndexes_e:
    xor eax, eax
    ret
RebuildIndexes endp

; RtFree(): free all the table descriptors and the reference list
RtFree proc uses ebx esi
    xor ebx, ebx
RtFree_l:
    cmp ebx, txCnt
    jae RtFree_d
    imul esi, ebx, TX_SZ
    add esi, txArr
    push esi
    call TxFree
    inc ebx
    jmp RtFree_l
RtFree_d:
    push txArr
    call RdMemFree
    push rlArr
    call RdMemFree
    mov txArr, 0
    mov txCnt, 0
    mov rlArr, 0
    mov rlCnt, 0
    xor ebx, ebx
RtFree_m:
    mov txMap[ebx*4], 0
    inc ebx
    cmp ebx, 1024
    jb RtFree_m
    mov curTx, 0
    mov bTx, 0
    mov keyTx, 0
    ret
RtFree endp

; RtBuild(): the descriptors of all tables of the built-in schema from the data in memory, the reference list,
;   the indexes
RtBuild proc uses ebx esi edi
    local n:dword, nref:dword, ent:dword, cidx:dword
    call RtFree
    mov eax, DbSchemaCnt
    mov n, eax
    imul eax, eax, TX_SZ
    push eax
    call RdMemAlloc
    test eax, eax
    jz RtBuild_mem
    mov txArr, eax
    xor ebx, ebx
RtBuild_t:
    cmp ebx, n
    jae RtBuild_rl
    imul edi, ebx, 20
    add edi, offset DbSchemaTab
    mov ent, edi
    push dword ptr [edi]
    call DbFindTable
    cmp eax, -1
    je RtBuild_sch
    mov cidx, eax
    push eax
    call DbTblTailLen
    mov esi, eax
    push cidx
    call DbTblTail
    imul edx, ebx, TX_SZ
    add edx, txArr
    push 1
    push esi
    push eax
    push cidx
    push edx
    call TxBuild
    test eax, eax
    jnz RtBuild_e
    imul edx, ebx, TX_SZ
    add edx, txArr
    mov edi, ent
    mov eax, [edi]
    mov [edx+X_TID], eax
    mov txMap[eax*4], edx
    inc ebx
    mov txCnt, ebx
    jmp RtBuild_t
RtBuild_rl:
    mov nref, 0
    xor ebx, ebx
RtBuild_c1:
    cmp ebx, n
    jae RtBuild_ra
    imul esi, ebx, TX_SZ
    add esi, txArr
    xor edi, edi
RtBuild_c2:
    cmp edi, [esi+X_NF]
    jae RtBuild_c3
    imul eax, edi, FD_SZ
    add eax, [esi+X_FD]
    cmp dword ptr [eax+D_TYP], TY_REF
    jne RtBuild_c4
    inc nref
RtBuild_c4:
    inc edi
    jmp RtBuild_c2
RtBuild_c3:
    inc ebx
    jmp RtBuild_c1
RtBuild_ra:
    mov eax, nref
    inc eax
    imul eax, eax, RL_SZ
    push eax
    call RdMemAlloc
    test eax, eax
    jz RtBuild_mem
    mov rlArr, eax
    xor ebx, ebx
RtBuild_f1:
    cmp ebx, n
    jae RtBuild_ix
    imul esi, ebx, TX_SZ
    add esi, txArr
    xor edi, edi
RtBuild_f2:
    cmp edi, [esi+X_NF]
    jae RtBuild_f3
    imul edx, edi, FD_SZ
    add edx, [esi+X_FD]
    cmp dword ptr [edx+D_TYP], TY_REF
    jne RtBuild_f4
    mov ecx, edi
    add ecx, 101
    push edx
    push ecx
    push esi
    call FindIx
    pop edx
    test eax, eax
    jz RtBuild_sch
    imul ecx, rlCnt, RL_SZ
    add ecx, rlArr
    mov [ecx+L_SRC], esi
    mov [ecx+L_FPOS], edi
    mov [ecx+L_IX], eax
    mov eax, [edx+D_PAR]
    mov [ecx+L_TGT], eax
    mov eax, [edx+D_FLG]
    shr eax, 2
    and eax, 3
    mov [ecx+L_RULE], eax
    inc rlCnt
RtBuild_f4:
    inc edi
    jmp RtBuild_f2
RtBuild_f3:
    inc ebx
    jmp RtBuild_f1
RtBuild_ix:
    xor ebx, ebx
RtBuild_i1:
    cmp ebx, n
    jae RtBuild_ok
    imul esi, ebx, TX_SZ
    add esi, txArr
    push esi
    call RebuildIndexes
    inc ebx
    jmp RtBuild_i1
RtBuild_ok:
    xor eax, eax
    ret
RtBuild_sch:
    mov eax, E_SCHEMA
RtBuild_e:
    ret
RtBuild_mem:
    mov eax, E_MEM
    ret
RtBuild endp

; ---------------------------------------------------------------- schema creation and migration
; CreateTables(): create in the core all the tables of the built-in schema
CreateTables proc uses ebx esi
    xor ebx, ebx
CreateTables_l:
    cmp ebx, DbSchemaCnt
    jae CreateTables_ok
    imul esi, ebx, 20
    add esi, offset DbSchemaTab
    push dword ptr [esi+16]
    push dword ptr [esi+12]
    push dword ptr [esi+8]
    push dword ptr [esi+4]
    push dword ptr [esi]
    call DbCreateTable
    cmp eax, -1
    je CreateTables_mem
    inc ebx
    jmp CreateTables_l
CreateTables_ok:
    xor eax, eax
    ret
CreateTables_mem:
    mov eax, E_MEM
    ret
CreateTables endp

; MigEncode(pOld, pNew, rec, offs): write into rb a record in the new field layout. EAX = the length or 0
;   a field is carried over if the old and the new schema have a field with the same number and the same type;
;   otherwise: a mandatory one - the default value, one that allows empty and references - empty
MigEncode proc uses ebx esi edi, pOld:dword, pNew:dword, rec:dword, offs:dword
    local bnd:dword, nbn:dword, fd:dword, sz:dword
    mov esi, pNew
    mov eax, [esi+X_NB]
    mov nbn, eax
    add eax, 13
    add eax, 16
    mov edx, rec
    add eax, [edx]
    mov bnd, eax
    xor ebx, ebx
MigEncode_b:
    cmp ebx, [esi+X_NF]
    jae MigEncode_g
    add bnd, 8
    inc ebx
    jmp MigEncode_b
MigEncode_g:
    mov eax, bnd
    cmp eax, rbCap
    jbe MigEncode_w
    mov ecx, rbCap
    add ecx, ecx
    cmp ecx, 1024
    jae MigEncode_g1
    mov ecx, 1024
MigEncode_g1:
    cmp ecx, eax
    jae MigEncode_g2
    mov ecx, eax
MigEncode_g2:
    mov bnd, ecx
    push bnd
    push rb
    call MemRealloc
    test eax, eax
    jz MigEncode_mem
    mov rb, eax
    mov eax, bnd
    mov rbCap, eax
MigEncode_w:
    mov edi, rb
    mov edx, rec
    mov dword ptr [edi], 0
    mov eax, [edx+4]
    mov [edi+4], eax
    mov eax, [edx+8]
    mov [edi+8], eax
    mov dword ptr [edi+12], 0
    mov ecx, nbn
    add edi, 13
    xor eax, eax
    rep stosb
    xor ebx, ebx
MigEncode_f:
    cmp ebx, [esi+X_NF]
    jae MigEncode_done
    imul eax, ebx, FD_SZ
    add eax, [esi+X_FD]
    mov fd, eax
    mov eax, [eax+D_TYP]
    movzx eax, byte ptr TySz[eax]
    mov sz, eax
    mov edx, pOld
    cmp ebx, [edx+X_NF]
    jae MigEncode_def
    imul eax, ebx, FD_SZ
    add eax, [edx+X_FD]
    mov eax, [eax+D_TYP]
    mov ecx, fd
    cmp eax, [ecx+D_TYP]
    jne MigEncode_def
    mov edx, rec
    mov ecx, ebx
    shr ecx, 3
    movzx eax, byte ptr [edx+ecx+13]
    mov ecx, ebx
    and ecx, 7
    bt eax, ecx
    jnc MigEncode_cp
    mov eax, 1
    shl eax, cl
    mov edx, ebx
    shr edx, 3
    add edx, rb
    or [edx+13], al
MigEncode_cp:
    mov edx, offs
    mov ecx, [edx+ebx*4+4]
    sub ecx, [edx+ebx*4]
    push esi
    mov esi, rec
    add esi, [edx+ebx*4]
    rep movsb
    pop esi
    jmp MigEncode_n
MigEncode_def:
    mov edx, fd
    mov eax, [edx+D_TYP]
    cmp eax, TY_REF
    je MigEncode_null
    test dword ptr [edx+D_FLG], 1
    jnz MigEncode_null
    mov ecx, sz
    test ecx, ecx
    jnz MigEncode_dv
    mov byte ptr [edi], 0
    inc edi
    jmp MigEncode_n
MigEncode_dv:
    push esi
    lea esi, [edx+D_DLO]
    rep movsb
    pop esi
    jmp MigEncode_n
MigEncode_null:
    mov ecx, ebx
    and ecx, 7
    mov eax, 1
    shl eax, cl
    mov edx, ebx
    shr edx, 3
    add edx, rb
    or [edx+13], al
    mov ecx, sz
    test ecx, ecx
    jnz MigEncode_nz
    mov ecx, 1
MigEncode_nz:
    xor eax, eax
    rep stosb
MigEncode_n:
    inc ebx
    jmp MigEncode_f
MigEncode_done:
    mov eax, edi
    sub eax, rb
    mov edx, rb
    mov [edx], eax
    ret
MigEncode_mem:
    xor eax, eax
    ret
MigEncode endp

; MigrateTable(pEnt, cidx): rewrite the records of a table for the built-in schema and replace the tail
MigrateTable proc uses ebx esi edi, pEnt:dword, cidx:dword
    local oldTx[8]:dword, newTx[8]:dword, origLen:dword, off:dword, rec:dword, rl:dword, offs[65]:dword, rc:dword
    mov rc, 0
    push cidx
    call DbTblTailLen
    mov esi, eax
    push cidx
    call DbTblTail
    push 0
    push esi
    push eax
    push cidx
    lea eax, oldTx
    push eax
    call TxBuild
    test eax, eax
    jnz MigrateTable_e
    mov esi, pEnt
    push 0
    push dword ptr [esi+16]
    push dword ptr [esi+12]
    push cidx
    lea eax, newTx
    push eax
    call TxBuild
    test eax, eax
    jnz MigrateTable_f1
    push cidx
    call DbTblLen
    mov origLen, eax
    mov off, 0
MigrateTable_l:
    mov eax, off
    add eax, 13
    cmp eax, origLen
    ja MigrateTable_end
    push cidx
    call DbTblPtr
    add eax, off
    mov rec, eax
    mov ecx, [eax]
    cmp ecx, 13
    jb MigrateTable_end
    mov rl, ecx
    test byte ptr [eax+12], 1
    jnz MigrateTable_n
    lea eax, offs
    push eax
    push rec
    lea eax, oldTx
    push eax
    call RecOffsets
    lea eax, offs
    push eax
    push rec
    lea eax, newTx
    push eax
    lea eax, oldTx
    push eax
    call MigEncode
    test eax, eax
    jz MigrateTable_mem
    push eax
    push rb
    push cidx
    call DbTblAppend
    cmp eax, -1
    je MigrateTable_mem
    push off
    push cidx
    call DbTblKill
MigrateTable_n:
    mov eax, rl
    add off, eax
    jmp MigrateTable_l
MigrateTable_end:
    inc chg
    push cidx
    call DbTblCompact
    push dword ptr [esi+16]
    push dword ptr [esi+12]
    push dword ptr [esi+8]
    push cidx
    call DbTblSetTail
    mov rc, eax
    jmp MigrateTable_f2
MigrateTable_mem:
    mov rc, E_MEM
    jmp MigrateTable_f2
MigrateTable_f1:
    mov rc, eax
    jmp MigrateTable_f3
MigrateTable_f2:
    lea eax, newTx
    push eax
    call TxFree
MigrateTable_f3:
    lea eax, oldTx
    push eax
    call TxFree
    mov eax, rc
MigrateTable_e:
    ret
MigrateTable endp

; MigrateAll(): bring all the tables of the file to the built-in schema; create the missing ones
MigrateAll proc uses ebx esi edi
    local cidx:dword, fver:dword
    xor ebx, ebx
MigrateAll_l:
    cmp ebx, DbSchemaCnt
    jae MigrateAll_ok
    imul esi, ebx, 20
    add esi, offset DbSchemaTab
    push dword ptr [esi]
    call DbFindTable
    cmp eax, -1
    jne MigrateAll_have
    push dword ptr [esi+16]
    push dword ptr [esi+12]
    push dword ptr [esi+8]
    push dword ptr [esi+4]
    push dword ptr [esi]
    call DbCreateTable
    cmp eax, -1
    je MigrateAll_mem
    inc chg
    jmp MigrateAll_n
MigrateAll_have:
    mov cidx, eax
    lea ecx, fver
    push ecx
    push 0
    push cidx
    call DbTblInfo
    mov eax, fver
    cmp eax, [esi+8]
    ja MigrateAll_sch
    push cidx
    call DbTblTailLen
    mov edi, eax
    cmp edi, [esi+16]
    jne MigrateAll_mig
    mov eax, fver
    cmp eax, [esi+8]
    jne MigrateAll_mig
    push cidx
    call DbTblTail
    push esi
    mov edx, esi
    mov esi, eax
    mov edi, [edx+12]
    mov ecx, [edx+16]
    repe cmpsb
    pop esi
    je MigrateAll_n
MigrateAll_mig:
    push cidx
    push esi
    call MigrateTable
    test eax, eax
    jnz MigrateAll_e
MigrateAll_n:
    inc ebx
    jmp MigrateAll_l
MigrateAll_ok:
    xor eax, eax
    ret
MigrateAll_sch:
    mov eax, E_SCHEMA
    ret
MigrateAll_mem:
    mov eax, E_MEM
MigrateAll_e:
    ret
MigrateAll endp

; EnsureSingletons(): create the records of the singleton tables (settings) with default values
EnsureSingletons proc uses ebx esi edi
    mov edi, jrnOn
    mov jrnOn, 0
    xor ebx, ebx
EnsureSingletons_l:
    mov eax, DbSingTab[ebx*4]
    test eax, eax
    jz EnsureSingletons_e
    push eax
    call GetTx
    test eax, eax
    jz EnsureSingletons_n
    mov esi, eax
    push dword ptr [esi+X_CIDX]
    call DbTblCount
    test eax, eax
    jnz EnsureSingletons_n
    push dword ptr [esi+X_TID]
    call DbNew
    call DbCommit
    call DbCancel
EnsureSingletons_n:
    inc ebx
    jmp EnsureSingletons_l
EnsureSingletons_e:
    mov jrnOn, edi
    xor eax, eax
    ret
EnsureSingletons endp

; ---------------------------------------------------------------- life cycle
DbWasCreated proc
    mov eax, created
    ret
DbWasCreated endp

; OpenCore(pszPath): load the file (or create an empty DB), migrate the schema, build the indexes
OpenCore proc uses ebx, pszPath:dword
    call DataInit
    call RtFree
    mov openOk, 0
    call DbInit
    push pszPath
    call DbSetPath
    test eax, eax
    jnz OpenCore_e
    call DbLoad
    cmp eax, E_NOFILE
    je OpenCore_new
    test eax, eax
    jnz OpenCore_e
    mov created, 0
    call DbLoadedFrom
    test eax, eax
    jz OpenCore_main
    inc chg
OpenCore_main:
    call DbGetSchemaVer
    cmp eax, DbSchemaVer
    ja OpenCore_sch
    call MigrateAll
    test eax, eax
    jnz OpenCore_e
    jmp OpenCore_rt
OpenCore_new:
    mov created, 1
    call CreateTables
    test eax, eax
    jnz OpenCore_e
OpenCore_rt:
    push DbSchemaVer
    call DbSetSchemaVer
    call RtBuild
    test eax, eax
    jnz OpenCore_e
    call EnsureSingletons
    mov openOk, 1
    xor eax, eax
    ret
OpenCore_sch:
    mov eax, E_SCHEMA
OpenCore_e:
    ret
OpenCore endp

; FormatCore(pszPath): clear memory and create an empty DB ("format"); then DbSaveAll
FormatCore proc uses ebx, pszPath:dword
    call DataInit
    call RtFree
    mov openOk, 0
    call DbInit
    push pszPath
    call DbSetPath
    test eax, eax
    jnz FormatCore_e
    mov created, 1
    call CreateTables
    test eax, eax
    jnz FormatCore_e
    push DbSchemaVer
    call DbSetSchemaVer
    call RtBuild
    test eax, eax
    jnz FormatCore_e
    call EnsureSingletons
    mov openOk, 1
    xor eax, eax
FormatCore_e:
    ret
FormatCore endp

; DbSaveAll(bClean): compact the tables with deleted records, rebuild their indexes, save the file
DbSaveAll proc uses ebx esi, bClean:dword
    cmp openOk, 0
    je DbSaveAll_st
    call JrnTrim
    xor ebx, ebx
DbSaveAll_l:
    cmp ebx, txCnt
    jae DbSaveAll_s
    imul esi, ebx, TX_SZ
    add esi, txArr
    push dword ptr [esi+X_CIDX]
    call DbTblDead
    test eax, eax
    jz DbSaveAll_n
    push dword ptr [esi+X_CIDX]
    call DbTblCompact
    push esi
    call RebuildIndexes
DbSaveAll_n:
    inc ebx
    jmp DbSaveAll_l
DbSaveAll_s:
    mov curTx, 0
    push bClean
    call DbSave
    mov lastSaveErr, eax
    test eax, eax
    jnz DbSaveAll_e
    mov chg, 0
DbSaveAll_e:
    ret
DbSaveAll_st:
    mov eax, E_STATE
    ret
DbSaveAll endp

; ---------------------------------------------------------------- service
CTR_TID     equ 900
CTR_VALUE   equ 2
CTR_IXKIND  equ 1

; DbNextNumber(kind): the next sequence number for a document kind (the counter in table 900); 0 on an error
DbNextNumber proc uses ebx, kind:dword
    local id:dword
    push CTR_IXKIND
    push CTR_TID
    call DbKeyBegin
    test eax, eax
    jnz DbNextNumber_err
    push kind
    call DbKeyInt
    call DbKeyFind
    test eax, eax
    jnz DbNextNumber_have
    push CTR_TID
    call DbNew
    push kind
    push 1
    call DbPutInt
    push 1
    push 2
    call DbPutInt
    call DbCommit
    test eax, eax
    jnz DbNextNumber_err
    mov eax, 1
    ret
DbNextNumber_have:
    mov id, eax
    push CTR_VALUE
    call DbGetInt
    inc eax
    mov ebx, eax
    push id
    push CTR_TID
    call DbEdit
    test eax, eax
    jnz DbNextNumber_err
    push ebx
    push CTR_VALUE
    call DbPutInt
    call DbCommit
    test eax, eax
    jnz DbNextNumber_err
    mov eax, ebx
    ret
DbNextNumber_err:
    call DbCancel
    xor eax, eax
    ret
DbNextNumber endp

; DbSingleton(tid): the ID of the only record of a table (it becomes the current one) or 0
DbSingleton proc tid:dword
    push tid
    call DbFirst
    ret
DbSingleton endp


; ---------------------------------------------------------------- change journal (table 904)
JRN_TID     equ 904

; JrnAdd(tid, id, op): a journal row "when, who, which table, which record, what was done"
;   op: 0 created, 1 edited, 2 deleted. Written automatically from DbCommit and DbDelete
JrnAdd proc uses ebx, tid:dword, id:dword, op:dword
    local ft[2]:dword, keep:dword
    mov eax, lastId
    mov keep, eax
    push JRN_TID
    call DbNew
    test eax, eax
    jnz JrnAdd_e
    lea eax, ft
    push eax
    call GetSystemTimeAsFileTime
    push ft[4]
    push ft
    push 1
    call DbPutQ
    push jrnUser
    push 2
    call DbPutInt
    push tid
    push 3
    call DbPutInt
    push id
    push 4
    call DbPutInt
    push op
    push 5
    call DbPutInt
    call DbCommit
    call DbCancel
JrnAdd_e:
    mov eax, keep
    mov lastId, eax
    ret
JrnAdd endp

; DbSetJournal(on, userId): switch the journal on/off; the user number for the journal rows
DbSetJournal proc on_:dword, userId:dword
    mov eax, on_
    mov jrnOn, eax
    mov eax, userId
    mov jrnUser, eax
    xor eax, eax
    ret
DbSetJournal endp

; DbSetJournalLimit(n): keep no more than the last n rows in the journal (0 - no limit);
; the surplus oldest rows are deleted on DbSaveAll. 100000 by default
DbSetJournalLimit proc n:dword
    mov eax, n
    mov jrnLimit, eax
    xor eax, eax
    ret
DbSetJournalLimit endp

; JrnTrim(): delete the oldest journal rows beyond the limit (without writing to the journal itself)
JrnTrim proc uses ebx esi edi
    local del:dword
    cmp jrnLimit, 0
    je JrnTrim_e
    push JRN_TID
    call GetTx
    test eax, eax
    jz JrnTrim_e
    mov esi, eax
    push dword ptr [esi+X_CIDX]
    call DbTblCount
    sub eax, jrnLimit
    jbe JrnTrim_e
    mov del, eax
    push 0
    push esi
    call ScanLive
    mov edi, eax
JrnTrim_l:
    cmp edi, -1
    je JrnTrim_e
    cmp del, 0
    je JrnTrim_e
    push edi
    push esi
    call RecPtr
    mov ebx, [eax]
    push edi
    push esi
    call IxRemoveRec
    push edi
    push dword ptr [esi+X_CIDX]
    call DbTblKill
    inc chg
    dec del
    add ebx, edi
    push ebx
    push esi
    call ScanLive
    mov edi, eax
    jmp JrnTrim_l
JrnTrim_e:
    ret
JrnTrim endp

; ---------------------------------------------------------------- the lock and the abnormal-termination
;   marker
; Next to the DB file a file "<name>.run" is kept open with sharing denied:
;  - a second instance of the program cannot open it -> E_BUSY (the database is already busy);
;  - if the file is left over from the previous session (the program did not reach DbCloseAll) -> the previous
;    session was abnormal.
; LockAcquire(pszPath): 0 or E_BUSY
LockAcquire proc uses ebx esi edi, pszPath:dword
    local own:dword
    mov own, 0
    cmp hLock, 0
    je LockAcquire_b
    mov own, 1
    push hLock
    call CloseHandle
    mov hLock, 0
LockAcquire_b:
    mov esi, pszPath
    mov edi, offset runPath
    xor ecx, ecx
LockAcquire_c:
    mov al, [esi+ecx]
    test al, al
    jz LockAcquire_s
    cmp ecx, 259
    jae LockAcquire_bad
    mov [edi+ecx], al
    inc ecx
    jmp LockAcquire_c
LockAcquire_s:
    mov esi, offset sufRun
    xor ebx, ebx
LockAcquire_d:
    mov al, [esi+ebx]
    mov [edi+ecx], al
    inc ecx
    inc ebx
    test al, al
    jnz LockAcquire_d
    push offset runPath
    call GetFileAttributesA
    xor ecx, ecx
    cmp eax, -1
    je LockAcquire_e
    mov ecx, 1
LockAcquire_e:
    cmp own, 0
    je LockAcquire_f
    xor ecx, ecx
LockAcquire_f:
    mov lockExisted, ecx
    push 0
    push 80h
    push 4
    push 0
    push 0
    push 0C0000000h
    push offset runPath
    call CreateFileA
    cmp eax, -1
    je LockAcquire_bad
    mov hLock, eax
    xor eax, eax
    ret
LockAcquire_bad:
    mov eax, E_BUSY
    ret
LockAcquire endp

; LockAbort(): release the lock; delete the lock file if this call created it
LockAbort proc
    cmp hLock, 0
    je LockAbort_e
    push hLock
    call CloseHandle
    mov hLock, 0
    cmp lockExisted, 0
    jne LockAbort_e
    push offset runPath
    call DeleteFileA
LockAbort_e:
    ret
LockAbort endp

; ---------------------------------------------------------------- the public life cycle
; DbOpenAll(pszPath): take the lock, load the file (or create an empty DB), migrate the schema,
;   build the indexes. 0 or an error code (E_BUSY - the database is busy with another copy of the program)
DbOpenAll proc uses ebx, pszPath:dword
    push pszPath
    call LockAcquire
    test eax, eax
    jnz DbOpenAll_e
    mov ecx, lockExisted
    mov ebx, ecx
    push pszPath
    call OpenCore
    test eax, eax
    jnz DbOpenAll_fail
    mov eax, 1
    cmp created, 0
    je DbOpenAll_p
    mov eax, -1
DbOpenAll_p:
    test ebx, ebx
    jz DbOpenAll_q
    xor eax, eax
DbOpenAll_q:
    mov prevClean, eax
    xor eax, eax
    ret
DbOpenAll_fail:
    push eax
    call LockAbort
    pop eax
DbOpenAll_e:
    ret
DbOpenAll endp

; DbFormatAll(pszPath): clear memory and create an empty DB ("format"); then DbSaveAll.
;   When written, the previous file becomes .bak (one generation of insurance)
DbFormatAll proc uses ebx, pszPath:dword
    mov ebx, hLock
    test ebx, ebx
    jnz DbFormatAll_go
    push pszPath
    call LockAcquire
    test eax, eax
    jnz DbFormatAll_e
DbFormatAll_go:
    push pszPath
    call FormatCore
    test eax, eax
    jnz DbFormatAll_fail
    mov prevClean, -1
    mov chg, 1
    xor eax, eax
    ret
DbFormatAll_fail:
    test ebx, ebx
    jnz DbFormatAll_e
    push eax
    call LockAbort
    pop eax
DbFormatAll_e:
    ret
DbFormatAll endp

; DbPrevClean(): how the previous session ended: 1 normally, 0 abnormally (the changes after the last
;   autosave may have been lost), -1 there was no file (a new DB was created)
DbPrevClean proc
    mov eax, prevClean
    ret
DbPrevClean endp

; DbDirty(): the number of changes in memory not yet written to the file (0 - the file is up to date)
DbDirty proc
    mov eax, chg
    ret
DbDirty endp

; DbLastSaveErr(): the error code of the last file write (0 - success)
DbLastSaveErr proc
    mov eax, lastSaveErr
    ret
DbLastSaveErr endp

; DbAutoSave(): call by timer: if there are unsaved changes - write the file (not as "normal")
;   0 - saved or there was nothing to save; otherwise an error code (the changes stay in memory, a retry on
;       the timer).
;   After the write the read cursor (DbFirst/DbNext/DbRead) is invalid
DbAutoSave proc
    cmp openOk, 0
    je DbAutoSave_st
    cmp chg, 0
    je DbAutoSave_ok
    push 0
    call DbSaveAll
    ret
DbAutoSave_ok:
    xor eax, eax
    ret
DbAutoSave_st:
    mov eax, E_STATE
    ret
DbAutoSave endp

; DbCloseAll(): a normal shutdown: write the file (if there were changes or the previous session was
;   abnormal),
;   release the lock and delete the .run file, free the indexes. On a write error the database stays
;   open (retry or offer it to the user), the lock remains
DbCloseAll proc
    cmp openOk, 0
    je DbCloseAll_rel
    cmp chg, 0
    jne DbCloseAll_sv
    cmp prevClean, 1
    je DbCloseAll_clean
DbCloseAll_sv:
    push 1
    call DbSaveAll
    test eax, eax
    jnz DbCloseAll_e
    mov prevClean, 1
DbCloseAll_clean:
    call RtFree
    mov openOk, 0
DbCloseAll_rel:
    mov lockExisted, 0
    call LockAbort
    xor eax, eax
DbCloseAll_e:
    ret
DbCloseAll endp

end