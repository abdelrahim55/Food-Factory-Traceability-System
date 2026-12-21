-- 06_Validate_Sample_Data.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
SET NOCOUNT ON;
-- Compare the full planned and actual lists, including missing lines.
WITH PlanLines AS (
 SELECT b.BatchID,x.IngredientID,x.PlannedQuantity FROM ProductionBatch b JOIN RecipeVersionIngredient x ON b.RecipeVersionID=x.RecipeVersionID
), Actual AS (
 SELECT x.BatchID,l.IngredientID,SUM(ActualConsumedQtyKg) kg FROM BatchLotConsumption x JOIN IngredientLot l ON x.IngredientLotID=l.IngredientLotID GROUP BY x.BatchID,l.IngredientID
)
SELECT ISNULL(a.BatchID,p.BatchID) BatchID,ISNULL(a.IngredientID,p.IngredientID) IngredientID,ISNULL(kg,0)-ISNULL(PlannedQuantity,0) delta
INTO #Variance FROM PlanLines p FULL JOIN Actual a ON p.BatchID=a.BatchID AND p.IngredientID=a.IngredientID;

-- Does Supplier meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Supplier)>=15) THROW 52001,'V01 Supplier minimum',1;
PRINT 'PASS V01 Supplier minimum';

-- Does Ingredient meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Ingredient)>=15) THROW 52001,'V02 Ingredient minimum',1;
PRINT 'PASS V02 Ingredient minimum';

-- Does IngredientLot meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.IngredientLot)>=15) THROW 52001,'V03 IngredientLot minimum',1;
PRINT 'PASS V03 IngredientLot minimum';

-- Does Recipe meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Recipe)>=15) THROW 52001,'V04 Recipe minimum',1;
PRINT 'PASS V04 Recipe minimum';

-- Does RecipeVersion meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.RecipeVersion)>=15) THROW 52001,'V05 RecipeVersion minimum',1;
PRINT 'PASS V05 RecipeVersion minimum';

-- Does RecipeVersionIngredient meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.RecipeVersionIngredient)>=15) THROW 52001,'V06 RecipeVersionIngredient minimum',1;
PRINT 'PASS V06 RecipeVersionIngredient minimum';

-- Does ProductionBatch meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.ProductionBatch)>=15) THROW 52001,'V07 ProductionBatch minimum',1;
PRINT 'PASS V07 ProductionBatch minimum';

-- Does BatchLotConsumption meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.BatchLotConsumption)>=15) THROW 52001,'V08 BatchLotConsumption minimum',1;
PRINT 'PASS V08 BatchLotConsumption minimum';

-- Does ReworkTransfer meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.ReworkTransfer)>=15) THROW 52001,'V09 ReworkTransfer minimum',1;
PRINT 'PASS V09 ReworkTransfer minimum';

-- Does Pack meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Pack)>=15) THROW 52001,'V10 Pack minimum',1;
PRINT 'PASS V10 Pack minimum';

-- Does Pallet meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Pallet)>=15) THROW 52001,'V11 Pallet minimum',1;
PRINT 'PASS V11 Pallet minimum';

-- Does Shipment meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Shipment)>=15) THROW 52001,'V12 Shipment minimum',1;
PRINT 'PASS V12 Shipment minimum';

-- Does Distributor meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Distributor)>=15) THROW 52001,'V13 Distributor minimum',1;
PRINT 'PASS V13 Distributor minimum';

-- Does Shop meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Shop)>=15) THROW 52001,'V14 Shop minimum',1;
PRINT 'PASS V14 Shop minimum';

-- Does Delivery meet the sample minimum? Expect at least 15 rows.
IF NOT ((SELECT COUNT(*) FROM dbo.Delivery)>=15) THROW 52001,'V15 Delivery minimum',1;
PRINT 'PASS V15 Delivery minimum';

-- Is P01 mixed? It should carry packs from B01, B02 and B03.
IF NOT ((SELECT COUNT(DISTINCT BatchID) FROM Pack WHERE PalletID=1 AND BatchID<=3)=3) THROW 52001,'V16 Mixed pallet',1;
PRINT 'PASS V16 Mixed pallet';

-- Which pallets share SH01? Both P01 and P02 must be present.
IF NOT ((SELECT COUNT(*) FROM Pallet WHERE ShipmentID=1 AND PalletID IN (1,2))=2) THROW 52001,'V17 Two pallets',1;
PRINT 'PASS V17 Two pallets';

-- Does the split work both ways? L01 feeds four runs and B01 uses at least three lots.
IF NOT ((SELECT COUNT(DISTINCT BatchID) FROM BatchLotConsumption WHERE IngredientLotID=1 AND BatchID<=4)=4 AND (SELECT COUNT(DISTINCT IngredientLotID) FROM BatchLotConsumption WHERE BatchID=1)>=3) THROW 52001,'V18 Split and mix',1;
PRINT 'PASS V18 Split and mix';

-- Are all seven links present? The routes meet at B04 and continue to B06.
IF NOT (NOT EXISTS (SELECT * FROM (VALUES (1, 2),(1, 3),(2, 3),(2, 4),(3, 4),(4, 5),(5, 6)) v(a,b) EXCEPT SELECT SourceBatchID,DestinationBatchID FROM ReworkTransfer)) THROW 52001,'V19 Diamond and chain',1;
PRINT 'PASS V19 Diamond and chain';

-- When does milk appear? R01 uses three versions and only the later two add milk chocolate.
IF NOT ((SELECT COUNT(DISTINCT v.VersionNumber) FROM RecipeVersion v JOIN ProductionBatch b ON b.RecipeVersionID=v.RecipeVersionID WHERE v.RecipeID=1 AND v.VersionNumber IN (1,2,3))=3
AND (SELECT COUNT(DISTINCT RecipeVersionID) FROM RecipeVersionIngredient WHERE IngredientID=4 AND RecipeVersionID IN (2,3))=2
AND NOT EXISTS (SELECT 1 FROM RecipeVersionIngredient x JOIN IngredientAllergen y ON x.IngredientID=y.IngredientID WHERE RecipeVersionID=1 AND AllergenID=2)) THROW 52001,'V20 Milk added',1;
PRINT 'PASS V20 Milk added';

-- What is waiting? K24 is loose, P17 unassigned and SH15 still planned with P16.
IF NOT (EXISTS(SELECT 1 FROM Pack WHERE PackID=24 AND PalletID IS NULL)
AND EXISTS(SELECT 1 FROM Pallet WHERE PalletID=17 AND ShipmentID IS NULL)
AND EXISTS(SELECT 1 FROM Pallet p JOIN Shipment s ON p.ShipmentID=s.ShipmentID WHERE PalletID=16 AND ShipmentStatus='Planned')) THROW 52001,'V21 Waiting stock',1;
PRINT 'PASS V21 Waiting stock';

-- Which shop is known? K01 reaches S01 and K04 lacks a receipt.
IF NOT (EXISTS(SELECT 1 FROM Delivery WHERE PackID=1 AND ShopID=1)
AND EXISTS(SELECT 1 FROM Pack k JOIN Pallet p ON k.PalletID=p.PalletID JOIN Shipment s ON s.ShipmentID=p.ShipmentID WHERE k.PackID=4 AND ShipmentStatus='Dispatched' AND NOT EXISTS(SELECT 1 FROM Delivery WHERE PackID=4))) THROW 52001,'V22 Shop coverage',1;
PRINT 'PASS V22 Shop coverage';

-- Can allergens overlap? Chocolate has two and both grains share gluten.
IF NOT ((SELECT COUNT(*) FROM IngredientAllergen WHERE IngredientID=4 AND AllergenID IN (2,3))=2 AND (SELECT COUNT(*) FROM IngredientAllergen WHERE AllergenID=1 AND IngredientID IN (1,6))=2) THROW 52001,'V23 Allergen overlap',1;
PRINT 'PASS V23 Allergen overlap';

-- Which holds remain? Q1 keeps all four target types and Q2 is closed.
IF NOT ((SELECT COUNT(*) FROM QuarantineAction WHERE (QuarantineActionID=1 AND ActionStatus='Active') OR (QuarantineActionID=2 AND ActionStatus='Closed'))=2 AND EXISTS(SELECT 1 FROM QuarantineIngredientLot WHERE QuarantineActionID=1 AND IngredientLotID=15) AND EXISTS(SELECT 1 FROM QuarantineProductionBatch WHERE QuarantineActionID=1 AND BatchID=18) AND EXISTS(SELECT 1 FROM QuarantinePack WHERE QuarantineActionID=1 AND PackID=23) AND EXISTS(SELECT 1 FROM QuarantinePallet WHERE QuarantineActionID=1 AND PalletID=17)) THROW 52001,'V24 Quarantine history',1;
PRINT 'PASS V24 Quarantine history';

-- Which recall remains? R1 covers K04 and P16 while R2 is closed.
IF NOT ((SELECT COUNT(*) FROM RecallAction WHERE (RecallActionID=1 AND ActionStatus='Active') OR (RecallActionID=2 AND ActionStatus='Closed'))=2 AND EXISTS(SELECT 1 FROM RecallPack WHERE RecallActionID=1 AND PackID=4) AND EXISTS(SELECT 1 FROM RecallPallet WHERE RecallActionID=1 AND PalletID=16)) THROW 52001,'V25 Recall history',1;
PRINT 'PASS V25 Recall history';

-- Can a supplier label be missing? L15 should have no external reference.
IF NOT (EXISTS(SELECT 1 FROM IngredientLot WHERE IngredientLotID=15 AND SupplierLotReference IS NULL)) THROW 52001,'V26 Missing external code',1;
PRINT 'PASS V26 Missing external code';

-- Which amount is off? Only B12 sugar exceeds tolerance, by 0.120 kg over plan.
IF NOT ((SELECT COUNT(*) FROM #Variance WHERE ABS(delta)>0.005)=1 AND EXISTS(SELECT 1 FROM #Variance WHERE BatchID=12 AND IngredientID=2 AND delta=0.120)) THROW 52001,'V27 Scale deviation',1;
PRINT 'PASS V27 Scale deviation';

-- Was each lot usable? Consumption must be during production, from receipt until before expiry.
IF NOT (NOT EXISTS(SELECT 1 FROM BatchLotConsumption x JOIN IngredientLot l ON x.IngredientLotID=l.IngredientLotID JOIN ProductionBatch b ON b.BatchID=x.BatchID
 WHERE ReceivedDate>ConsumedAtDateTime OR ExpiryDate<=ConsumedAtDateTime OR ConsumedAtDateTime NOT BETWEEN ProductionStartDateTime AND CompletionDateTime)) THROW 52001,'V28 Receipt and use',1;
PRINT 'PASS V28 Receipt and use';

-- Was the recipe valid? Each run must start in its approved version's period.
IF NOT (NOT EXISTS(SELECT 1 FROM ProductionBatch b JOIN RecipeVersion v ON b.RecipeVersionID=v.RecipeVersionID WHERE ProductionStartDateTime<EffectiveFrom OR ProductionStartDateTime>=EffectiveTo OR ApprovalStatus<>'Approved')) THROW 52001,'V29 Version window',1;
PRINT 'PASS V29 Version window';

-- When can rework move? After the source finishes and before the next run starts.
IF NOT (NOT EXISTS(SELECT 1 FROM ReworkTransfer t JOIN ProductionBatch a ON a.BatchID=t.SourceBatchID JOIN ProductionBatch b ON b.BatchID=t.DestinationBatchID WHERE TransferDateTime<=a.CompletionDateTime OR TransferDateTime>=b.ProductionStartDateTime)) THROW 52001,'V30 Transfer window',1;
PRINT 'PASS V30 Transfer window';

-- Are the times in order? Expect completion, packing, pallet creation, dispatch then delivery.
IF NOT (NOT EXISTS(SELECT 1 FROM Pack k JOIN ProductionBatch b ON k.BatchID=b.BatchID LEFT JOIN Pallet p ON k.PalletID=p.PalletID LEFT JOIN Shipment s ON p.ShipmentID=s.ShipmentID LEFT JOIN Delivery d ON k.PackID=d.PackID
 WHERE PackingDateTime<=CompletionDateTime OR CreatedAtDateTime<=PackingDateTime OR DispatchDateTime<=CreatedAtDateTime OR DeliveryDateTime<=DispatchDateTime)) THROW 52001,'V31 Packing and dispatch',1;
PRINT 'PASS V31 Packing and dispatch';

-- Does mass add up? Allow at least 0.190 kg loss and keep total use within available output.
IF NOT (NOT EXISTS(SELECT 1 FROM ProductionBatch b
 CROSS APPLY(SELECT SUM(ActualConsumedQtyKg) consumed FROM BatchLotConsumption WHERE BatchID=b.BatchID) x
 CROSS APPLY(SELECT SUM(NetMassKg) packed FROM Pack WHERE BatchID=b.BatchID) p
 CROSS APPLY(SELECT SUM(TransferQtyKg) sent FROM ReworkTransfer WHERE SourceBatchID=b.BatchID) o
 CROSS APPLY(SELECT SUM(TransferQtyKg) received FROM ReworkTransfer WHERE DestinationBatchID=b.BatchID) i
 WHERE consumed IS NULL OR consumed<ActualOutputQtyKg+0.19 OR packed+ISNULL(sent,0)>ActualOutputQtyKg+ISNULL(received,0))) THROW 52001,'V32 Yield and available mass',1;
PRINT 'PASS V32 Yield and available mass';
DROP TABLE #Variance;
