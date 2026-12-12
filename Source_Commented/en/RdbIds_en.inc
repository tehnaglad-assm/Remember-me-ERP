; RdbIds.inc - the numbers of tables, fields and indexes
; TB_<Table> - the table number (tid); FD_<Table>_<Field> - the field number (fid);
; IX_<Table>_<Index> - the number of a user index (for DbKeyBegin);
; IXR_<Table>_<Field> - the number of the hidden reference index of a REF field (for DbKeyBegin: children by
;                       reference)

TB_Counterparty equ 1
TB_CpRequisites equ 2
TB_CpContact equ 3
TB_Initiator equ 4
TB_Employee equ 5
TB_CpGroup equ 6
TB_CpLink equ 7
TB_Request equ 10
TB_RequestItem equ 11
TB_Quote equ 12
TB_QuoteItem equ 13
TB_Order equ 14
TB_SupplierInvoice equ 15
TB_PurchaseLine equ 16
TB_Shipment equ 17
TB_ShipmentLine equ 18
TB_PoAPerson equ 19
TB_PoA equ 20
TB_PoAItem equ 21
TB_Letter equ 22
TB_Directive equ 23
TB_File equ 29
TB_EmpSettings equ 30
TB_Timesheet equ 31
TB_TravelCosts equ 32
TB_EmpAccrual equ 45
TB_Payment equ 33
TB_FixedAsset equ 34
TB_StockItem equ 35
TB_WriteOff equ 37
TB_Ttn equ 38
TB_TtnLine equ 39
TB_OldDebt equ 40
TB_Memo equ 41
TB_SalaryMonth equ 42
TB_FrSalary equ 46
TB_TaxSettings equ 43
TB_AssetSettings equ 44
TB_FrMode equ 47
TB_EmpVac equ 48
TB_ExecVac equ 49
TB_TaxHistory equ 50
TB_ExecPeriod equ 51
TB_PayrollParam equ 52
TB_PayrollMode equ 53
TB_PayrollRow equ 54
TB_OrderTax equ 55
TB_Counter equ 900
TB_ConnParams equ 901
TB_User equ 902
TB_AccessRight equ 903
TB_ChangeLog equ 904

; Counterparty
FD_Counterparty_Kind equ 1
FD_Counterparty_Name equ 2
FD_Counterparty_Activity equ 3
FD_Counterparty_VatPayer equ 4
FD_Counterparty_Invalid equ 5
FD_Counterparty_ActivityText equ 6
FD_Counterparty_CreatedPeriod equ 7
IX_Counterparty_KindName equ 1

; CpRequisites
FD_CpRequisites_Counterparty equ 1
FD_CpRequisites_Title equ 2
FD_CpRequisites_Chief equ 3
FD_CpRequisites_Okpo equ 4
FD_CpRequisites_Ipn equ 5
FD_CpRequisites_LegalAddr equ 6
FD_CpRequisites_PhysAddr equ 7
FD_CpRequisites_Iban equ 8
FD_CpRequisites_Bank equ 9
IX_CpRequisites_CpTitle equ 1
IXR_CpRequisites_Counterparty equ 101

; CpContact
FD_CpContact_Counterparty equ 1
FD_CpContact_Type equ 2
FD_CpContact_Text equ 3
IXR_CpContact_Counterparty equ 101

; Initiator
FD_Initiator_Counterparty equ 1
FD_Initiator_Name equ 2
IX_Initiator_CpName equ 1
IXR_Initiator_Counterparty equ 101

; Employee
FD_Employee_Executor equ 1
FD_Employee_FullName equ 2
FD_Employee_Preset equ 3
IX_Employee_ExName equ 1
IXR_Employee_Executor equ 101

; CpGroup
FD_CpGroup_Counterparty equ 1
FD_CpGroup_GroupNo equ 2
IX_CpGroup_CpGroup equ 1
IXR_CpGroup_Counterparty equ 101

; CpLink
FD_CpLink_A equ 1
FD_CpLink_B equ 2
IX_CpLink_AB equ 1
IXR_CpLink_A equ 101
IXR_CpLink_B equ 102

; Request
FD_Request_Customer equ 1
FD_Request_Initiator equ 2
FD_Request_Executor equ 3
FD_Request_Number equ 4
FD_Request_NumMode equ 5
FD_Request_Date equ 6
FD_Request_Marker equ 7
FD_Request_ShortName equ 8
FD_Request_EditStatus equ 9
FD_Request_Year equ 10
IX_Request_CustNumber equ 1
IX_Request_CustYearNumber equ 2
IXR_Request_Customer equ 101
IXR_Request_Initiator equ 102
IXR_Request_Executor equ 103

; RequestItem
FD_RequestItem_Request equ 1
FD_RequestItem_Pos equ 2
FD_RequestItem_Name equ 3
FD_RequestItem_Unit equ 4
FD_RequestItem_Qty equ 5
FD_RequestItem_Price equ 6
FD_RequestItem_Note equ 7
FD_RequestItem_DeliveryDays equ 8
FD_RequestItem_SysStatus equ 9
FD_RequestItem_StartDate equ 10
FD_RequestItem_ShipDate equ 11
FD_RequestItem_ShipDoneNo equ 12
FD_RequestItem_PayDate equ 13
IXR_RequestItem_Request equ 101

; Quote
FD_Quote_Request equ 1
FD_Quote_Number equ 2
FD_Quote_Date equ 3
FD_Quote_Type equ 4
FD_Quote_Approved equ 5
FD_Quote_Year equ 6
IX_Quote_ReqNumber equ 1
IX_Quote_ReqYearNumber equ 2
IXR_Quote_Request equ 101

; QuoteItem
FD_QuoteItem_Quote equ 1
FD_QuoteItem_RequestItem equ 2
FD_QuoteItem_Unit equ 3
FD_QuoteItem_Qty equ 4
FD_QuoteItem_Price equ 5
FD_QuoteItem_DeliveryDays equ 6
FD_QuoteItem_Active equ 7
FD_QuoteItem_Note equ 8
IXR_QuoteItem_Quote equ 101
IXR_QuoteItem_RequestItem equ 102

; Order
FD_Order_Quote equ 1
FD_Order_OrderNo equ 2
FD_Order_ContractNo equ 3
FD_Order_ContractDate equ 4
FD_Order_PayDay equ 5
FD_Order_PayMonth equ 6
FD_Order_ContractEnd equ 7
FD_Order_DelayDays equ 8
FD_Order_DeliveryDays equ 9
FD_Order_Director equ 10
FD_Order_CustReq equ 11
FD_Order_ExecReq equ 12
FD_Order_Accepted equ 13
FD_Order_Year equ 14
FD_Order_InvoiceDate equ 15
IX_Order_Quote equ 1
IX_Order_OrderNo equ 2
IXR_Order_Quote equ 101
IXR_Order_CustReq equ 111
IXR_Order_ExecReq equ 112

; SupplierInvoice
FD_SupplierInvoice_Executor equ 1
FD_SupplierInvoice_Supplier equ 2
FD_SupplierInvoice_DocType equ 3
FD_SupplierInvoice_DocNo equ 4
FD_SupplierInvoice_DocDate equ 5
FD_SupplierInvoice_VatPayer equ 6
IX_SupplierInvoice_ExSupNo equ 1
IXR_SupplierInvoice_Executor equ 101
IXR_SupplierInvoice_Supplier equ 102

; PurchaseLine
FD_PurchaseLine_Invoice equ 1
FD_PurchaseLine_Order equ 2
FD_PurchaseLine_Purpose equ 3
FD_PurchaseLine_Name equ 4
FD_PurchaseLine_Unit equ 5
FD_PurchaseLine_Qty equ 6
FD_PurchaseLine_Price equ 7
FD_PurchaseLine_ToPay equ 8
FD_PurchaseLine_Paid equ 9
FD_PurchaseLine_Note equ 10
IXR_PurchaseLine_Invoice equ 101
IXR_PurchaseLine_Order equ 102

; Shipment
FD_Shipment_Order equ 1
FD_Shipment_ShipNo equ 2
FD_Shipment_DocKind equ 3
FD_Shipment_CustAddr equ 4
FD_Shipment_ExecAddr equ 5
FD_Shipment_Year equ 6
IX_Shipment_OrderShip equ 1
IX_Shipment_OrderYearShip equ 2
IXR_Shipment_Order equ 101
IXR_Shipment_CustAddr equ 104
IXR_Shipment_ExecAddr equ 105

; ShipmentLine
FD_ShipmentLine_Shipment equ 1
FD_ShipmentLine_QuoteItem equ 2
FD_ShipmentLine_Qty equ 3
FD_ShipmentLine_ShipDate equ 4
FD_ShipmentLine_ToPay equ 5
FD_ShipmentLine_Note equ 6
IXR_ShipmentLine_Shipment equ 101
IXR_ShipmentLine_QuoteItem equ 102

; PoAPerson
FD_PoAPerson_Executor equ 1
FD_PoAPerson_FullName equ 2
FD_PoAPerson_DocType equ 3
FD_PoAPerson_Series equ 4
FD_PoAPerson_Number equ 5
FD_PoAPerson_IssueDate equ 6
FD_PoAPerson_IssuedBy equ 7
IX_PoAPerson_ExName equ 1
IXR_PoAPerson_Executor equ 101

; PoA
FD_PoA_Executor equ 1
FD_PoA_ExecReq equ 2
FD_PoA_Supplier equ 3
FD_PoA_Invoice equ 4
FD_PoA_ValidUntil equ 5
FD_PoA_Person equ 6
FD_PoA_Date equ 7
FD_PoA_Accountant equ 8
FD_PoA_File equ 9
IXR_PoA_Executor equ 101
IXR_PoA_ExecReq equ 102
IXR_PoA_Supplier equ 103
IXR_PoA_Invoice equ 104
IXR_PoA_Person equ 106
IXR_PoA_File equ 109

; PoAItem
FD_PoAItem_PoA equ 1
FD_PoAItem_Name equ 2
FD_PoAItem_Unit equ 3
FD_PoAItem_Qty equ 4
IXR_PoAItem_PoA equ 101

; Letter
FD_Letter_Executor equ 1
FD_Letter_ExecReq equ 2
FD_Letter_OutNo equ 3
FD_Letter_Date equ 4
FD_Letter_SenderPos equ 5
FD_Letter_SenderName equ 6
FD_Letter_Subject equ 7
FD_Letter_AddrPos equ 8
FD_Letter_AddrOrg equ 9
FD_Letter_AddrName equ 10
FD_Letter_AddrPos2 equ 11
FD_Letter_Contract equ 12
FD_Letter_Copy equ 13
FD_Letter_Body equ 14
FD_Letter_Direction equ 15
FD_Letter_File equ 16
IX_Letter_ExNo equ 1
IXR_Letter_Executor equ 101
IXR_Letter_ExecReq equ 102
IXR_Letter_File equ 116

; Directive
FD_Directive_Executor equ 1
FD_Directive_ExecReq equ 2
FD_Directive_Number equ 3
FD_Directive_Type equ 4
FD_Directive_Place equ 5
FD_Directive_Position equ 6
FD_Directive_Date equ 7
FD_Directive_Subject equ 8
FD_Directive_Preamble equ 9
FD_Directive_Body equ 10
FD_Directive_ControlKind equ 11
FD_Directive_ControlText equ 12
FD_Directive_File equ 13
IX_Directive_ExNumType equ 1
IXR_Directive_Executor equ 101
IXR_Directive_ExecReq equ 102
IXR_Directive_File equ 113

; File
FD_File_OwnerTable equ 1
FD_File_OwnerId equ 2
FD_File_Group equ 3
FD_File_Name equ 4
FD_File_Path equ 5
FD_File_Created equ 6

; EmpSettings
FD_EmpSettings_Employee equ 1
FD_EmpSettings_Period equ 2
FD_EmpSettings_Salary equ 3
FD_EmpSettings_Hourly equ 4
FD_EmpSettings_TravelPerDay equ 5
FD_EmpSettings_BonusMonth equ 6
FD_EmpSettings_BonusDay equ 7
FD_EmpSettings_VacDays equ 8
FD_EmpSettings_VacBalance equ 9
FD_EmpSettings_CoefOver equ 10
FD_EmpSettings_CoefVac equ 11
FD_EmpSettings_CoefSick equ 12
FD_EmpSettings_OvertimeMethod equ 13
FD_EmpSettings_CostPurpose equ 14
FD_EmpSettings_Staff equ 15
FD_EmpSettings_Invalid equ 16
IX_EmpSettings_EmpPeriod equ 1
IXR_EmpSettings_Employee equ 101

; Timesheet
FD_Timesheet_Employee equ 1
FD_Timesheet_Year equ 2
FD_Timesheet_Month equ 3
FD_Timesheet_Cells1 equ 4
FD_Timesheet_Cells2 equ 5
IX_Timesheet_EmpYM equ 1
IXR_Timesheet_Employee equ 101

; TravelCosts
FD_TravelCosts_Employee equ 1
FD_TravelCosts_Year equ 2
FD_TravelCosts_Month equ 3
FD_TravelCosts_Cells equ 4
IX_TravelCosts_EmpYM equ 1
IXR_TravelCosts_Employee equ 101

; EmpAccrual
FD_EmpAccrual_Employee equ 1
FD_EmpAccrual_Period equ 2
FD_EmpAccrual_Amount equ 3
FD_EmpAccrual_Hours equ 4
IX_EmpAccrual_EmpPeriod equ 1
IXR_EmpAccrual_Employee equ 101

; Payment
FD_Payment_Kind equ 1
FD_Payment_Amount equ 2
FD_Payment_Date equ 3
FD_Payment_Note equ 4
FD_Payment_Order equ 5
FD_Payment_Quote equ 6
FD_Payment_Customer equ 7
FD_Payment_Initiator equ 8
FD_Payment_Executor equ 9
FD_Payment_Employee equ 10
FD_Payment_PurchasePrice equ 11
IXR_Payment_Order equ 105
IXR_Payment_Quote equ 106
IXR_Payment_Customer equ 107
IXR_Payment_Initiator equ 108
IXR_Payment_Executor equ 109
IXR_Payment_Employee equ 110

; FixedAsset
FD_FixedAsset_RegNo equ 1
FD_FixedAsset_Name equ 2
FD_FixedAsset_Group equ 3
FD_FixedAsset_Purpose equ 4
FD_FixedAsset_Cost equ 5
FD_FixedAsset_InVat equ 6
FD_FixedAsset_ConsiderVat equ 7
FD_FixedAsset_Wear equ 8
FD_FixedAsset_CommDate equ 9
FD_FixedAsset_DeprStart equ 10
FD_FixedAsset_Supplier equ 11
FD_FixedAsset_InvoiceNo equ 12
FD_FixedAsset_InvoiceDate equ 13
FD_FixedAsset_WrittenOff equ 14
FD_FixedAsset_LiqDate equ 15
FD_FixedAsset_LiqReason equ 16
FD_FixedAsset_Note equ 17
FD_FixedAsset_Executor equ 18
FD_FixedAsset_Unit equ 19
FD_FixedAsset_Qty equ 20
FD_FixedAsset_Registered equ 21
FD_FixedAsset_Years equ 22
IX_FixedAsset_RegNo equ 1
IXR_FixedAsset_Supplier equ 111
IXR_FixedAsset_Executor equ 118

; StockItem
FD_StockItem_PurchaseLine equ 1
FD_StockItem_Name equ 2
FD_StockItem_Qty equ 3
IXR_StockItem_PurchaseLine equ 101

; WriteOff
FD_WriteOff_Pos equ 1
FD_WriteOff_QuoteItem equ 2
FD_WriteOff_Qty equ 3
FD_WriteOff_Reason equ 4
FD_WriteOff_Purpose equ 5
FD_WriteOff_Date equ 6
FD_WriteOff_Order equ 7
FD_WriteOff_StockItem equ 8
IXR_WriteOff_QuoteItem equ 102
IXR_WriteOff_Order equ 107
IXR_WriteOff_StockItem equ 108

; Ttn
FD_Ttn_Num equ 1
FD_Ttn_Date equ 2
FD_Ttn_Customer equ 3
FD_Ttn_CustReq equ 4
FD_Ttn_ExecReq equ 5
FD_Ttn_Order equ 6
FD_Ttn_Shipment equ 7
FD_Ttn_Year equ 8
FD_Ttn_TransKind equ 9
FD_Ttn_Car equ 10
FD_Ttn_Trailer equ 11
FD_Ttn_CarrierAddr equ 12
FD_Ttn_CarrierName equ 13
FD_Ttn_Driver equ 14
FD_Ttn_BodyLen equ 15
FD_Ttn_BodyWid equ 16
FD_Ttn_BodyHgt equ 17
FD_Ttn_MaxLoad equ 18
FD_Ttn_Handed equ 19
FD_Ttn_Received equ 20
FD_Ttn_LoadIn equ 21
FD_Ttn_LoadOut equ 22
FD_Ttn_UnloadIn equ 23
FD_Ttn_UnloadOut equ 24
IX_Ttn_Num equ 1
IX_Ttn_YearNum equ 2
IXR_Ttn_Customer equ 103
IXR_Ttn_CustReq equ 104
IXR_Ttn_ExecReq equ 105
IXR_Ttn_Order equ 106
IXR_Ttn_Shipment equ 107

; TtnLine
FD_TtnLine_Ttn equ 1
FD_TtnLine_Pos equ 2
FD_TtnLine_Send equ 3
FD_TtnLine_ShipLine equ 4
FD_TtnLine_Places equ 5
FD_TtnLine_Packaging equ 6
FD_TtnLine_Docs equ 7
FD_TtnLine_Mass equ 8
IXR_TtnLine_Ttn equ 101
IXR_TtnLine_ShipLine equ 104

; OldDebt
FD_OldDebt_Customer equ 1
FD_OldDebt_Executor equ 2
FD_OldDebt_Amount equ 3
FD_OldDebt_ExecAmount equ 4
IX_OldDebt_CE equ 1
IXR_OldDebt_Customer equ 101
IXR_OldDebt_Executor equ 102

; Memo
FD_Memo_Customer equ 1
FD_Memo_Initiator equ 2
FD_Memo_Executor equ 3
FD_Memo_Text equ 4
IX_Memo_CIE equ 1
IXR_Memo_Customer equ 101
IXR_Memo_Initiator equ 102
IXR_Memo_Executor equ 103

; SalaryMonth
FD_SalaryMonth_Year equ 1
FD_SalaryMonth_Month equ 2
FD_SalaryMonth_V1 equ 3
FD_SalaryMonth_V2 equ 4
FD_SalaryMonth_V3 equ 5
FD_SalaryMonth_V4 equ 6
FD_SalaryMonth_V5 equ 7
FD_SalaryMonth_V6 equ 8
FD_SalaryMonth_V7 equ 9
FD_SalaryMonth_V8 equ 10
IX_SalaryMonth_YM equ 1

; FrSalary
FD_FrSalary_Executor equ 1
FD_FrSalary_Year equ 2
FD_FrSalary_Month equ 3
FD_FrSalary_V1 equ 4
FD_FrSalary_V2 equ 5
FD_FrSalary_V3 equ 6
FD_FrSalary_V4 equ 7
FD_FrSalary_V5 equ 8
FD_FrSalary_V6 equ 9
FD_FrSalary_V7 equ 10
FD_FrSalary_V8 equ 11
IX_FrSalary_ExYM equ 1
IXR_FrSalary_Executor equ 101

; TaxSettings
FD_TaxSettings_Currency equ 1
FD_TaxSettings_LegalVat equ 2
FD_TaxSettings_LegalProfit equ 3
FD_TaxSettings_LegalEsv equ 4
FD_TaxSettings_LegalEsvInv equ 5
FD_TaxSettings_LegalNdfl equ 6
FD_TaxSettings_LegalWar equ 7
FD_TaxSettings_LegalSystem equ 8
FD_TaxSettings_LegalSingleTax equ 9
FD_TaxSettings_LegalWar2 equ 10
FD_TaxSettings_Fop1Tax equ 11
FD_TaxSettings_Fop1MinWage equ 12
FD_TaxSettings_Fop1Esv equ 13
FD_TaxSettings_Fop1EsvInv equ 14
FD_TaxSettings_Fop1War equ 15
FD_TaxSettings_Fop2Tax equ 16
FD_TaxSettings_Fop2MinWage equ 17
FD_TaxSettings_Fop2Esv equ 18
FD_TaxSettings_Fop2EsvInv equ 19
FD_TaxSettings_Fop2War equ 20
FD_TaxSettings_Fop3nTax equ 21
FD_TaxSettings_Fop3nMinWage equ 22
FD_TaxSettings_Fop3nEsv equ 23
FD_TaxSettings_Fop3nEsvInv equ 24
FD_TaxSettings_Fop3nWar equ 25
FD_TaxSettings_Fop3vTax equ 26
FD_TaxSettings_Fop3vVat equ 27
FD_TaxSettings_Fop3vMinWage equ 28
FD_TaxSettings_Fop3vEsv equ 29
FD_TaxSettings_Fop3vEsvInv equ 30
FD_TaxSettings_Fop3vWar equ 31
FD_TaxSettings_FopGMinWage equ 32
FD_TaxSettings_FopGVat equ 33
FD_TaxSettings_FopGEsv equ 34
FD_TaxSettings_FopGEsvInv equ 35
FD_TaxSettings_FopGWar equ 36
FD_TaxSettings_FopGNdfl equ 37
FD_TaxSettings_AppLanguage equ 38

; AssetSettings
FD_AssetSettings_Threshold equ 1
FD_AssetSettings_Years1 equ 2
FD_AssetSettings_Years2 equ 3
FD_AssetSettings_Years3 equ 4
FD_AssetSettings_Years4 equ 5
FD_AssetSettings_Years5 equ 6
FD_AssetSettings_Years6 equ 7
FD_AssetSettings_Years7 equ 8
FD_AssetSettings_Years8 equ 9
FD_AssetSettings_Years9 equ 10
FD_AssetSettings_Years10 equ 11
FD_AssetSettings_Years11 equ 12
FD_AssetSettings_Years12 equ 13
FD_AssetSettings_Years13 equ 14
FD_AssetSettings_Years14 equ 15
FD_AssetSettings_Years15 equ 16
FD_AssetSettings_Years16 equ 17
FD_AssetSettings_Years17 equ 18
FD_AssetSettings_Years18 equ 19

; FrMode
FD_FrMode_Executor equ 1
FD_FrMode_Year equ 2
FD_FrMode_Month equ 3
FD_FrMode_Mode equ 4
IX_FrMode_ExYM equ 1
IXR_FrMode_Executor equ 101

; EmpVac
FD_EmpVac_Employee equ 1
FD_EmpVac_Period equ 2
FD_EmpVac_Remain equ 3
FD_EmpVac_Manual equ 4
IX_EmpVac_EmpPeriod equ 1
IXR_EmpVac_Employee equ 101

; ExecVac
FD_ExecVac_Executor equ 1
FD_ExecVac_Period equ 2
FD_ExecVac_Days equ 3
IX_ExecVac_ExPeriod equ 1
IXR_ExecVac_Executor equ 101

; TaxHistory
FD_TaxHistory_Currency equ 1
FD_TaxHistory_LegalVat equ 2
FD_TaxHistory_LegalProfit equ 3
FD_TaxHistory_LegalEsv equ 4
FD_TaxHistory_LegalEsvInv equ 5
FD_TaxHistory_LegalNdfl equ 6
FD_TaxHistory_LegalWar equ 7
FD_TaxHistory_LegalSystem equ 8
FD_TaxHistory_LegalSingleTax equ 9
FD_TaxHistory_LegalWar2 equ 10
FD_TaxHistory_Fop1Tax equ 11
FD_TaxHistory_Fop1MinWage equ 12
FD_TaxHistory_Fop1Esv equ 13
FD_TaxHistory_Fop1EsvInv equ 14
FD_TaxHistory_Fop1War equ 15
FD_TaxHistory_Fop2Tax equ 16
FD_TaxHistory_Fop2MinWage equ 17
FD_TaxHistory_Fop2Esv equ 18
FD_TaxHistory_Fop2EsvInv equ 19
FD_TaxHistory_Fop2War equ 20
FD_TaxHistory_Fop3nTax equ 21
FD_TaxHistory_Fop3nMinWage equ 22
FD_TaxHistory_Fop3nEsv equ 23
FD_TaxHistory_Fop3nEsvInv equ 24
FD_TaxHistory_Fop3nWar equ 25
FD_TaxHistory_Fop3vTax equ 26
FD_TaxHistory_Fop3vVat equ 27
FD_TaxHistory_Fop3vMinWage equ 28
FD_TaxHistory_Fop3vEsv equ 29
FD_TaxHistory_Fop3vEsvInv equ 30
FD_TaxHistory_Fop3vWar equ 31
FD_TaxHistory_FopGMinWage equ 32
FD_TaxHistory_FopGVat equ 33
FD_TaxHistory_FopGEsv equ 34
FD_TaxHistory_FopGEsvInv equ 35
FD_TaxHistory_FopGWar equ 36
FD_TaxHistory_FopGNdfl equ 37
FD_TaxHistory_Period equ 38
IX_TaxHistory_Period equ 1

; ExecPeriod
FD_ExecPeriod_Executor equ 1
FD_ExecPeriod_Period equ 2
FD_ExecPeriod_Activity equ 3
FD_ExecPeriod_VatPayer equ 4
FD_ExecPeriod_Invalid equ 5
IX_ExecPeriod_ExPeriod equ 1
IXR_ExecPeriod_Executor equ 101

; PayrollParam
FD_PayrollParam_Period equ 1
FD_PayrollParam_MaxEsv equ 2
FD_PayrollParam_LivingMin equ 3
FD_PayrollParam_PspMin equ 4
FD_PayrollParam_CoefGift equ 5
FD_PayrollParam_CoefVoucher equ 6
IX_PayrollParam_Period equ 1

; PayrollMode
FD_PayrollMode_Executor equ 1
FD_PayrollMode_Year equ 2
FD_PayrollMode_Month equ 3
FD_PayrollMode_Mode equ 4
IX_PayrollMode_ExYM equ 1
IXR_PayrollMode_Executor equ 101

; PayrollRow
FD_PayrollRow_Employee equ 1
FD_PayrollRow_Period equ 2
FD_PayrollRow_Status equ 3
FD_PayrollRow_StatusDate equ 4
FD_PayrollRow_Workplace equ 5
FD_PayrollRow_CostPurpose equ 6
FD_PayrollRow_Accrued equ 7
FD_PayrollRow_Invalid equ 8
FD_PayrollRow_NdflOn equ 9
FD_PayrollRow_Ndfl equ 10
FD_PayrollRow_Benefit equ 11
FD_PayrollRow_BenPhase equ 12
FD_PayrollRow_BenDate equ 13
FD_PayrollRow_BenKind equ 14
FD_PayrollRow_SingleParent equ 15
FD_PayrollRow_Parent2 equ 16
FD_PayrollRow_Kids equ 17
FD_PayrollRow_KidsInv equ 18
FD_PayrollRow_Allow equ 19
FD_PayrollRow_AllowMan equ 20
FD_PayrollRow_Maternity equ 21
FD_PayrollRow_MatMan equ 22
FD_PayrollRow_AllowKind equ 23
FD_PayrollRow_Advance equ 24
FD_PayrollRow_SalOn equ 25
FD_PayrollRow_Hours equ 26
FD_PayrollRow_WkTrip equ 27
FD_PayrollRow_WkCompProp equ 28
FD_PayrollRow_WkTraining equ 29
FD_PayrollRow_WkSeverance equ 30
FD_PayrollRow_WkVacDismiss equ 31
FD_PayrollRow_SpMaternity equ 32
FD_PayrollRow_SpAidOnce equ 33
FD_PayrollRow_SpAidReg equ 34
FD_PayrollRow_SpAidTarget equ 35
FD_PayrollRow_SpFuneral equ 36
FD_PayrollRow_SpGiftKids equ 37
FD_PayrollRow_SpVoucherKids equ 38
FD_PayrollRow_GpRent equ 39
FD_PayrollRow_GpRoyalty equ 40
FD_PayrollRow_VoenOn equ 41
FD_PayrollRow_VoenSbor equ 42
IX_PayrollRow_EmpPer equ 1
IXR_PayrollRow_Employee equ 101

; OrderTax
FD_OrderTax_Order equ 1
FD_OrderTax_Period equ 2
FD_OrderTax_ShipCum equ 3
FD_OrderTax_PaidCum equ 4
FD_OrderTax_BaseCum equ 5
FD_OrderTax_Tax equ 6
FD_OrderTax_Carry equ 7
FD_OrderTax_Lead equ 8
IX_OrderTax_OrdPer equ 1
IXR_OrderTax_Order equ 101

; Counter
FD_Counter_Kind equ 1
FD_Counter_Value equ 2
IX_Counter_Kind equ 1

; ConnParams
FD_ConnParams_Server equ 1
FD_ConnParams_Port equ 2
FD_ConnParams_Mode equ 3
FD_ConnParams_WorkplaceId equ 4

; User
FD_User_Login equ 1
FD_User_PassHash equ 2
FD_User_Salt equ 3
FD_User_Role equ 4
FD_User_Active equ 5
FD_User_PersonTable equ 6
FD_User_PersonId equ 7
IX_User_Login equ 1

; AccessRight
FD_AccessRight_User equ 1
FD_AccessRight_Scope equ 2
FD_AccessRight_Counterparty equ 3
FD_AccessRight_Rights equ 4
IXR_AccessRight_User equ 101
IXR_AccessRight_Counterparty equ 103

; ChangeLog
FD_ChangeLog_Stamp equ 1
FD_ChangeLog_UserId equ 2
FD_ChangeLog_TableId equ 3
FD_ChangeLog_RecId equ 4
FD_ChangeLog_Op equ 5
