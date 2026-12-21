-- 10_Smoke_Tests.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
-- Does L01 reach nine pallets? Expect nine rows and loose K24 separately.
SET NOCOUNT ON;
DECLARE @LotCode nvarchar(60)=N'L01';
-- Flour example: L01. For sugar, set @LotCode to L02.
WITH Paths AS (
    SELECT DISTINCT c.BatchID
    FROM IngredientLot l JOIN BatchLotConsumption c
      ON l.IngredientLotID=c.IngredientLotID
    WHERE l.InternalLotCode=@LotCode
    UNION ALL
    SELECT t.DestinationBatchID
    FROM Paths p JOIN ReworkTransfer t ON p.BatchID=t.SourceBatchID
)
SELECT DISTINCT BatchID INTO #Affected FROM Paths
OPTION (MAXRECURSION 32767);

SELECT DISTINCT p.PalletCode, s.ShipmentReference, s.ShipmentStatus
INTO #Grid
FROM #Affected a JOIN Pack k ON a.BatchID=k.BatchID
JOIN Pallet p ON k.PalletID=p.PalletID
LEFT JOIN Shipment s ON p.ShipmentID=s.ShipmentID
ORDER BY p.PalletCode;

SELECT k.PackCode, b.BatchCode INTO #Loose
FROM #Affected a JOIN Pack k ON a.BatchID=k.BatchID
JOIN ProductionBatch b ON b.BatchID=k.BatchID
WHERE k.PalletID IS NULL ORDER BY k.PackCode;
DROP TABLE #Affected;

IF NOT ((SELECT COUNT(*) FROM #Grid)=9 AND EXISTS(SELECT 1 FROM #Loose WHERE PackCode='K24')) THROW 52009,'Q01 smoke failed',1;
PRINT 'PASS Q01 ForwardTrace';
DROP TABLE #Grid;
DROP TABLE #Loose;
GO
-- Can K06 be traced back? Expect five lots including L01.
DECLARE @PackCode nvarchar(60)=N'K06';
WITH Origins AS (
    SELECT BatchID FROM Pack WHERE PackCode=@PackCode
    UNION ALL
    SELECT t.SourceBatchID FROM Origins o
    JOIN ReworkTransfer t ON o.BatchID=t.DestinationBatchID
)
SELECT DISTINCT l.InternalLotCode,i.IngredientName,s.SupplierName
INTO #Grid
FROM Origins o JOIN BatchLotConsumption c ON c.BatchID=o.BatchID
JOIN IngredientLot l ON c.IngredientLotID=l.IngredientLotID
JOIN Ingredient i ON i.IngredientID=l.IngredientID
JOIN Supplier s ON s.SupplierID=l.SupplierID
ORDER BY l.InternalLotCode OPTION (MAXRECURSION 32767);
IF NOT ((SELECT COUNT(*) FROM #Grid)=5 AND EXISTS(SELECT 1 FROM #Grid WHERE InternalLotCode='L01')) THROW 52009,'Q02 smoke failed',1;
PRINT 'PASS Q02 BackwardTrace';
DROP TABLE #Grid;
GO
-- Did milk appear in Nile tea biscuits? Expect two versions marked Yes.
DECLARE @Allergen nvarchar(120)=N'Milk';
WITH Hits AS (
    SELECT DISTINCT v.RecipeID,v.RecipeVersionID
    FROM RecipeVersion v JOIN RecipeVersionIngredient x
      ON v.RecipeVersionID=x.RecipeVersionID
    JOIN IngredientAllergen ia ON ia.IngredientID=x.IngredientID
    JOIN Allergen a ON a.AllergenID=ia.AllergenID
    WHERE a.AllergenName=@Allergen
)
SELECT r.RecipeName,v.VersionNumber,v.EffectiveFrom,v.EffectiveTo,
       CASE WHEN h.RecipeVersionID IS NULL THEN 'No' ELSE 'Yes' END AS UsesAllergen
INTO #Grid
FROM Recipe r JOIN RecipeVersion v ON r.RecipeID=v.RecipeID
LEFT JOIN Hits h ON h.RecipeVersionID=v.RecipeVersionID
WHERE EXISTS(SELECT 1 FROM Hits x WHERE x.RecipeID=r.RecipeID)
ORDER BY r.RecipeCode,v.VersionNumber;
IF NOT ((SELECT COUNT(*) FROM #Grid WHERE RecipeName='Nile tea biscuit' AND UsesAllergen='Yes')=2) THROW 52009,'Q03 smoke failed',1;
PRINT 'PASS Q03 AllergenVersions';
DROP TABLE #Grid;
GO
-- Are all 20 runs included? Expect 0.1 kg for B04 and at least one zero.
SELECT b.BatchCode,SUM(ISNULL(t.TransferQtyKg,0)) AS IncomingKg
INTO #Grid
FROM ProductionBatch b LEFT JOIN ReworkTransfer t
 ON b.BatchID=t.DestinationBatchID
GROUP BY b.BatchCode ORDER BY b.BatchCode;
IF NOT ((SELECT COUNT(*) FROM #Grid)=20 AND EXISTS(SELECT 1 FROM #Grid WHERE BatchCode='B04' AND IncomingKg=0.1) AND EXISTS(SELECT 1 FROM #Grid WHERE IncomingKg=0)) THROW 52009,'Q04 smoke failed',1;
PRINT 'PASS Q04 ReworkTotals';
DROP TABLE #Grid;
GO
-- Do receipts vary? Expect nine rows, a known shop for K06 and Unknown for K04.
DECLARE @LotCode nvarchar(60)=N'L01';
-- Flour example: L01. For sugar, set @LotCode to L02.
WITH Paths AS (
    SELECT DISTINCT c.BatchID
    FROM IngredientLot l JOIN BatchLotConsumption c
      ON l.IngredientLotID=c.IngredientLotID
    WHERE l.InternalLotCode=@LotCode
    UNION ALL
    SELECT t.DestinationBatchID
    FROM Paths p JOIN ReworkTransfer t ON p.BatchID=t.SourceBatchID
)
SELECT DISTINCT BatchID INTO #Affected FROM Paths
OPTION (MAXRECURSION 32767);

SELECT b.BatchCode,k.PackCode,p.PalletCode,s.ShipmentReference,
       x.DistributorName,COALESCE(h.ShopName,N'Unknown') AS ShopName,
       h.Address,d.DeliveryDateTime
INTO #Grid
FROM #Affected a JOIN ProductionBatch b ON a.BatchID=b.BatchID
JOIN Pack k ON k.BatchID=b.BatchID
JOIN Pallet p ON p.PalletID=k.PalletID
JOIN Shipment s ON s.ShipmentID=p.ShipmentID
JOIN Distributor x ON x.DistributorID=s.DistributorID
LEFT JOIN Delivery d ON d.PackID=k.PackID
LEFT JOIN Shop h ON h.ShopID=d.ShopID
WHERE s.ShipmentStatus IN ('Dispatched','Delivered')
ORDER BY k.PackCode;
DROP TABLE #Affected;
IF NOT (EXISTS(SELECT 1 FROM #Grid WHERE PackCode='K06' AND ShopName<>'Unknown') AND EXISTS(SELECT 1 FROM #Grid WHERE PackCode='K04' AND ShopName='Unknown') AND (SELECT COUNT(*) FROM #Grid)=9) THROW 52009,'Q05 smoke failed',1;
PRINT 'PASS Q05 Destinations';
DROP TABLE #Grid;
GO
-- Is recall history complete? Expect four target rows.
WITH Targets AS (
 SELECT RecallActionID,PackCode AS TargetCode
 FROM RecallPack t JOIN Pack k ON k.PackID=t.PackID
 UNION ALL
 SELECT RecallActionID,PalletCode FROM RecallPallet t
 JOIN Pallet p ON t.PalletID=p.PalletID
)
SELECT RecallReference,Reason,ActionStatus,StartDateTime,ClosedDateTime,TargetCode
INTO #Grid
FROM RecallAction a LEFT JOIN Targets t ON a.RecallActionID=t.RecallActionID
ORDER BY RecallReference,TargetCode;
IF NOT ((SELECT COUNT(*) FROM #Grid)=4) THROW 52009,'Q06 smoke failed',1;
PRINT 'PASS Q06 RecallHistory';
DROP TABLE #Grid;
GO
-- Is K23 held? It should appear in the active results.
WITH Seeds AS (
 SELECT QuarantineActionID,BatchID FROM QuarantineProductionBatch
 UNION
 SELECT q.QuarantineActionID,c.BatchID FROM QuarantineIngredientLot q
 JOIN BatchLotConsumption c ON q.IngredientLotID=c.IngredientLotID
), Impact AS (
 SELECT * FROM Seeds
 UNION ALL
 SELECT i.QuarantineActionID,t.DestinationBatchID FROM Impact i
 JOIN ReworkTransfer t ON t.SourceBatchID=i.BatchID
), Held AS (
 SELECT i.QuarantineActionID,k.PackID FROM Impact i
 JOIN Pack k ON k.BatchID=i.BatchID
 UNION SELECT QuarantineActionID,PackID FROM QuarantinePack
 UNION SELECT q.QuarantineActionID,k.PackID FROM QuarantinePallet q
 JOIN Pack k ON k.PalletID=q.PalletID
)
SELECT a.ActionReference,a.Reason,k.PackCode,p.PalletCode
INTO #Grid
FROM QuarantineAction a LEFT JOIN Held h ON a.QuarantineActionID=h.QuarantineActionID
LEFT JOIN Pack k ON k.PackID=h.PackID
LEFT JOIN Pallet p ON p.PalletID=k.PalletID
WHERE a.ActionStatus='Active' ORDER BY a.ActionReference,k.PackCode
OPTION (MAXRECURSION 32767);
IF NOT (EXISTS(SELECT 1 FROM #Grid WHERE PackCode='K23')) THROW 52009,'Q07 smoke failed',1;
PRINT 'PASS Q07 QuarantineImpact';
DROP TABLE #Grid;
GO
-- Did B12 use extra sugar? Expect a cane sugar lot of 0.620 kg.
DECLARE @BatchCode nvarchar(60)=N'B12';
SELECT b.BatchCode,r.RecipeName,v.VersionNumber,i.IngredientName,
       l.InternalLotCode,x.PlannedQuantity AS PlannedIngredientKg,
       c.ActualConsumedQtyKg AS LotKg
INTO #Grid
FROM ProductionBatch b JOIN RecipeVersion v ON b.RecipeVersionID=v.RecipeVersionID
JOIN Recipe r ON r.RecipeID=v.RecipeID
JOIN BatchLotConsumption c ON b.BatchID=c.BatchID
JOIN IngredientLot l ON l.IngredientLotID=c.IngredientLotID
JOIN Ingredient i ON i.IngredientID=l.IngredientID
LEFT JOIN RecipeVersionIngredient x ON x.RecipeVersionID=v.RecipeVersionID
 AND x.IngredientID=l.IngredientID
WHERE b.BatchCode=@BatchCode ORDER BY l.InternalLotCode;
IF NOT (EXISTS(SELECT 1 FROM #Grid WHERE IngredientName='Cane Sugar' AND LotKg=0.62)) THROW 52009,'Q08 smoke failed',1;
PRINT 'PASS Q08 BatchDetail';
DROP TABLE #Grid;
GO
