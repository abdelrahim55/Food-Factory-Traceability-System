-- 07_Integrity_Tests.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
SET NOCOUNT ON;
-- Scoped to the teaching fixture. Every test rolls back, including successful writes.
IF @@TRANCOUNT<>0 OR DB_NAME() NOT LIKE 'FoodFactoryTraceability[_]%' OR NOT EXISTS(SELECT 1 FROM Pack WHERE PackCode='K24')
 THROW 52007,'Use the isolated sample database.',1;
GO
CREATE PROCEDURE #CheckRule @title nvarchar(150),@expected int,@statement nvarchar(max)
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @actual int=0;
 BEGIN TRY
  BEGIN TRAN;
  EXEC sys.sp_executesql @statement;
  ROLLBACK;
 END TRY
 BEGIN CATCH
  SET @actual=ERROR_NUMBER();
  IF XACT_STATE()<>0 ROLLBACK;
  IF @expected<>@actual PRINT ERROR_MESSAGE();
 END CATCH;
 IF @actual<>@expected
 BEGIN
  PRINT CONCAT('FAIL ',@title,' expected ',@expected,' received ',@actual);
  THROW 52008,'Integrity test failed',1;
 END;
 PRINT CONCAT('PASS ',@title,' code ',@actual);
END;
GO
-- Can we reuse a supplier code? Expect rejection with error 2627.
EXEC #CheckRule N'I01 Duplicate SupplierCode rejected',2627,N'
INSERT dbo.Supplier(SupplierCode,SupplierName) VALUES(N''SUP-001'',N''Duplicate Supplier'');';

-- Can we receive a zero quantity? Expect rejection with error 547.
EXEC #CheckRule N'I02 Ingredient lot with zero received quantity rejected',547,N'
INSERT dbo.IngredientLot(InternalLotCode,SupplierID,IngredientID,ReceivedDate,ReceivedQtyKg,UsableQtyKg) VALUES(N''TEST-LOT-ZERO'',(SELECT SupplierID FROM dbo.Supplier WHERE SupplierCode=N''SUP-015''),(SELECT IngredientID FROM dbo.Ingredient WHERE IngredientCode=N''ING-015''),''2025-04-01'',0,0);';

-- Can we mark more stock usable than arrived? Expect rejection with error 547.
EXEC #CheckRule N'I03 Usable quantity greater than received quantity rejected',547,N'
INSERT dbo.IngredientLot(InternalLotCode,SupplierID,IngredientID,ReceivedDate,ReceivedQtyKg,UsableQtyKg) VALUES(N''TEST-LOT-OVER'',(SELECT SupplierID FROM dbo.Supplier WHERE SupplierCode=N''SUP-015''),(SELECT IngredientID FROM dbo.Ingredient WHERE IngredientCode=N''ING-015''),''2025-04-01'',10,11);';

-- Can we reference an unknown supplier? Expect rejection with error 547.
EXEC #CheckRule N'I04 Invalid supplier foreign key rejected',547,N'
INSERT dbo.IngredientLot(InternalLotCode,SupplierID,IngredientID,ReceivedDate,ReceivedQtyKg,UsableQtyKg) VALUES(N''TEST-LOT-FK'',999999,(SELECT IngredientID FROM dbo.Ingredient WHERE IngredientCode=N''ING-015''),''2025-04-01'',10,10);';

-- Can we repeat a recipe version number? Expect rejection with error 2627.
EXEC #CheckRule N'I05 Duplicate recipe version number rejected',2627,N'
INSERT dbo.RecipeVersion(RecipeID,VersionNumber,EffectiveFrom,ApprovalStatus) VALUES((SELECT RecipeID FROM dbo.Recipe WHERE RecipeCode=N''R02''),1,''2025-04-01'',N''Draft'');';

-- Can we overlap two recipe periods? Expect rejection with error 51012.
EXEC #CheckRule N'I06 Overlapping recipe effective periods rejected',51012,N'
INSERT dbo.RecipeVersion(RecipeID,VersionNumber,EffectiveFrom,EffectiveTo,ApprovalStatus) VALUES((SELECT RecipeID FROM dbo.Recipe WHERE RecipeCode=N''R02''),2,''2026-12-01'',''2026-12-02'',N''Draft'');';

-- Can we approve an empty version? Expect rejection with error 51013.
EXEC #CheckRule N'I07 Approving an empty recipe version rejected',51013,N'
INSERT dbo.Recipe(RecipeCode,RecipeName,ProductName,RecipeStatus) VALUES(N''TEST-RCP-EMPTY'',N''Test Empty Recipe'',N''Test Product'',N''Draft''); INSERT dbo.RecipeVersion(RecipeID,VersionNumber,EffectiveFrom,ApprovalStatus) VALUES((SELECT RecipeID FROM dbo.Recipe WHERE RecipeCode=N''TEST-RCP-EMPTY''),1,''2025-04-01'',N''Draft''); UPDATE dbo.RecipeVersion SET ApprovalStatus=N''Approved'' WHERE RecipeID=(SELECT RecipeID FROM dbo.Recipe WHERE RecipeCode=N''TEST-RCP-EMPTY'');';

-- Can we start outside the recipe period? Expect rejection with error 51016.
EXEC #CheckRule N'I08 Batch outside selected recipe version period rejected',51016,N'
INSERT dbo.Recipe(RecipeCode,RecipeName,ProductName,RecipeStatus) VALUES(N''TEST-RCP-PERIOD'',N''Test Period Recipe'',N''Test Product'',N''Draft''); INSERT dbo.RecipeVersion(RecipeID,VersionNumber,EffectiveFrom,EffectiveTo,ApprovalStatus) VALUES((SELECT RecipeID FROM dbo.Recipe WHERE RecipeCode=N''TEST-RCP-PERIOD''),1,''2025-01-01'',''2025-02-01'',N''Draft''); INSERT dbo.ProductionBatch(BatchCode,RecipeVersionID,ProductionStartDateTime,ActualOutputQtyKg,BatchStatus) VALUES(N''TEST-BATCH-OUTSIDE'',(SELECT rv.RecipeVersionID FROM dbo.RecipeVersion rv JOIN dbo.Recipe r ON r.RecipeID=rv.RecipeID WHERE r.RecipeCode=N''TEST-RCP-PERIOD''), ''2025-03-01T08:00:00'',0,N''Planned'');';

-- Can we plan zero of an ingredient? Expect rejection with error 547.
EXEC #CheckRule N'I09 Zero planned recipe ingredient quantity rejected',547,N'
INSERT dbo.RecipeVersionIngredient(RecipeVersionID,IngredientID,PlannedQuantity,UnitOfMeasure) VALUES((SELECT rv.RecipeVersionID FROM dbo.RecipeVersion rv JOIN dbo.Recipe r ON r.RecipeID=rv.RecipeID WHERE r.RecipeCode=N''R02''),(SELECT IngredientID FROM dbo.Ingredient WHERE IngredientCode=N''ING-015''),0,N''kg'');';

-- Can we use more than a lot holds? Expect rejection with error 51017.
EXEC #CheckRule N'I10 Usable limit',51017,N'
UPDATE BatchLotConsumption SET ActualConsumedQtyKg=40 WHERE ConsumptionID=1;';

-- Can we cut usable stock below prior use? Expect rejection with error 51011.
EXEC #CheckRule N'I11 Reduce stock',51011,N'
UPDATE IngredientLot SET UsableQtyKg=0 WHERE IngredientLotID=1;';

-- Can we consume a blocked lot? Expect rejection with error 51018.
EXEC #CheckRule N'I12 Blocked lot',51018,N'
UPDATE IngredientLot SET LotStatus=''Blocked'' WHERE IngredientLotID=1; UPDATE BatchLotConsumption SET ActualConsumedQtyKg=1 WHERE ConsumptionID=1;';

-- Can we transfer rework too late? Expect rejection with error 51021.
EXEC #CheckRule N'I13 Late transfer',51021,N'
INSERT ReworkTransfer(SourceBatchID,DestinationBatchID,TransferDateTime,TransferQtyKg,Reason) VALUES(1,2,''2026-12-02T07:00:00'' ,0.01,''Late'');';

-- Can we send rework to the same batch? Expect rejection with error 547.
EXEC #CheckRule N'I14 Self transfer',547,N'
INSERT ReworkTransfer(SourceBatchID,DestinationBatchID,TransferDateTime,TransferQtyKg,Reason) VALUES(1,1,''2026-12-01T11:00:00'' ,0.01,''Self'');';

-- Can we send B04 back to B01 and close the loop? Expect rejection with error 51023.
EXEC #CheckRule N'I15 Close B01 to B04 diamond',51023,N'
INSERT ReworkTransfer(SourceBatchID,DestinationBatchID,TransferDateTime,TransferQtyKg,Reason) VALUES(4,1,''2026-12-04T11:00:00'' ,0.01,''Cycle'');';

-- Can we pack more than is available? Expect rejection with error 51010.
EXEC #CheckRule N'I16 Pack over limit',51010,N'
UPDATE Pack SET NetMassKg=8 WHERE PackID=24;';

-- Can we cut several outputs below usage? Expect rejection with error 51010.
EXEC #CheckRule N'I17 Multiple batch output cuts',51010,N'
UPDATE ProductionBatch SET ActualOutputQtyKg=1 WHERE BatchID IN (1,2);';

-- Can we dispatch with no pallets? Expect rejection with error 51031.
EXEC #CheckRule N'I18 Empty shipment',51031,N'
INSERT Shipment(ShipmentReference,DistributorID,DispatchDateTime,ShipmentStatus) VALUES(''X'',1,''20261225'',''Dispatched'');';

-- Can we dispatch an empty pallet? Expect rejection with error 51032.
EXEC #CheckRule N'I19 Empty pallet',51032,N'
INSERT Pallet(PalletCode,ShipmentID,CreatedAtDateTime) VALUES(''X'',15,''20261223''); UPDATE Shipment SET ShipmentStatus=''Dispatched'' WHERE ShipmentID=15;';

-- Can we dispatch recalled P16? Expect rejection with error 51033.
EXEC #CheckRule N'I20 Recalled pallet P16',51033,N'
UPDATE Shipment SET ShipmentStatus=''Dispatched'' WHERE ShipmentID=15;';

-- Can we dispatch a quarantined pallet? Expect rejection with error 51033.
EXEC #CheckRule N'I21 Quarantine only',51033,N'
UPDATE RecallAction SET ActionStatus=''Closed'',ClosedDateTime=''20261224'' WHERE RecallActionID=1; INSERT QuarantinePallet VALUES(1,16); UPDATE Shipment SET ShipmentStatus=''Dispatched'' WHERE ShipmentID=15;';

-- Can we dispatch packs traced to a held lot? Expect rejection with error 51033.
EXEC #CheckRule N'I22 Indirect lot hold',51033,N'
UPDATE RecallAction SET ActionStatus=''Closed'',ClosedDateTime=''20261224'' WHERE RecallActionID=1; INSERT QuarantineIngredientLot VALUES(1,1); UPDATE Shipment SET ShipmentStatus=''Dispatched'' WHERE ShipmentID=15;';

-- Can we deliver from a planned shipment? Expect rejection with error 51034.
EXEC #CheckRule N'I23 Planned shipment',51034,N'
INSERT Delivery(PackID,DistributorID,ShopID,DeliveryDateTime) VALUES(22,15,1,''20261225'');';

-- Can we deliver through the wrong distributor? Expect rejection with error 51034.
EXEC #CheckRule N'I24 Wrong distributor',51034,N'
INSERT Delivery(PackID,DistributorID,ShopID,DeliveryDateTime) VALUES(4,2,1,''20261222'');';

-- Can we deliver before dispatch? Expect rejection with error 51034.
EXEC #CheckRule N'I25 Early delivery',51034,N'
INSERT Delivery(PackID,DistributorID,ShopID,DeliveryDateTime) VALUES(4,1,1,''20261220'');';

-- Can we activate a quarantine without targets? Expect rejection with error 51035.
EXEC #CheckRule N'I26 Quarantine without targets',51035,N'
INSERT QuarantineAction(ActionReference,Reason,StartDateTime,ActionStatus) VALUES(''X'',''Test'',''20261224'',''Active'');';

-- Can we activate a recall without targets? Expect rejection with error 51036.
EXEC #CheckRule N'I27 Recall without targets',51036,N'
INSERT RecallAction(RecallReference,Reason,StartDateTime,ActionStatus) VALUES(''X'',''Test'',''20261224'',''Active'');';

-- Can we delete a lot from quarantine history? Expect rejection with error 51037.
EXEC #CheckRule N'I28 Target history',51037,N'
DELETE FROM QuarantineIngredientLot WHERE QuarantineActionID=1;';

-- Can we change a consumed lot's origin? Expect rejection with error 51062.
EXEC #CheckRule N'I29 Lot origin',51062,N'
UPDATE IngredientLot SET SupplierID=2 WHERE IngredientLotID=1;';

-- Can we exclude an existing batch start? Expect rejection with error 51014.
EXEC #CheckRule N'I30 Exclude existing start',51014,N'
UPDATE RecipeVersion SET EffectiveTo=''20261206'' WHERE RecipeVersionID=4;';

-- Can we renumber a used version? Expect rejection with error 51063.
EXEC #CheckRule N'I31 Change used number',51063,N'
UPDATE RecipeVersion SET VersionNumber=10 WHERE RecipeVersionID=1;';

-- Can we remove a used recipe ingredient? Expect rejection with error 51064.
EXEC #CheckRule N'I32 Remove used ingredient',51064,N'
DELETE RecipeVersionIngredient WHERE RecipeVersionID=1;';

-- Can we add an ingredient to a used version? Expect rejection with error 51064.
EXEC #CheckRule N'I33 Add used ingredient',51064,N'
INSERT RecipeVersionIngredient(RecipeVersionID,IngredientID,PlannedQuantity) VALUES(1,4,1);';

-- Can we add a lot to a closed hold? Expect rejection with error 51056.
EXEC #CheckRule N'I34 Closed target',51056,N'
INSERT QuarantineIngredientLot VALUES(2,3);';

-- Can we move completion past a transfer? Expect rejection with error 51065.
EXEC #CheckRule N'I35 Shift completion',51065,N'
UPDATE ProductionBatch SET CompletionDateTime=''20261202'' WHERE BatchID=1;';

-- Can we close a version safely and start another? Expect success before rollback.
EXEC #CheckRule N'I36 Version rollover',0,N'
UPDATE RecipeVersion SET EffectiveTo=''20261225'' WHERE RecipeVersionID=3;
INSERT RecipeVersion(RecipeID,VersionNumber,EffectiveFrom) VALUES(1,4,''20261225'');
DECLARE @v bigint=SCOPE_IDENTITY();
INSERT RecipeVersionIngredient(RecipeVersionID,IngredientID,PlannedQuantity) VALUES(@v,1,1);
UPDATE RecipeVersion SET ApprovalStatus=''Approved'' WHERE RecipeVersionID=@v;
INSERT ProductionBatch(BatchCode,RecipeVersionID,ProductionStartDateTime) VALUES(''NEW'',@v,''20261225'');
IF NOT EXISTS(SELECT 1 FROM ProductionBatch WHERE BatchCode=''NEW'') THROW 52222,''Missing batch'',1;';

-- Can we mix batches on a pallet? Expect success before rollback.
EXEC #CheckRule N'I37 Mixed pallet accepted',0,N'
INSERT Pallet(PalletCode,CreatedAtDateTime) VALUES(''NEW'',''20261224'');
DECLARE @p bigint=SCOPE_IDENTITY();
INSERT Pack(PackCode,BatchID,PalletID,PackingDateTime,NetMassKg)
VALUES(''A'',1,@p,''20261223'',0.01),(''B'',2,@p,''20261223'',0.01),(''C'',3,@p,''20261223'',0.01);
IF (SELECT COUNT(DISTINCT BatchID) FROM Pack WHERE PalletID=@p)<>3 THROW 52223,''Mixed pallet missing'',1;';

DROP PROCEDURE #CheckRule;
GO
