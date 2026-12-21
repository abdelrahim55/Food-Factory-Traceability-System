-- 08_Queries.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
-- Where did this lot go? Show affected pallets and list loose packs separately.
-- Q01_ForwardTrace | @LotCode=L01
SET NOCOUNT ON;
DECLARE @LotCode nvarchar(60)=N'L01';
-- Flour example: L01. For sugar, set @LotCode to L02.
-- Start with batches that used the lot directly.
-- Follow each transfer to its destination until no more transfers match.
-- Keep each batch once even if two routes meet there.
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
FROM #Affected a JOIN Pack k ON a.BatchID=k.BatchID
JOIN Pallet p ON k.PalletID=p.PalletID
LEFT JOIN Shipment s ON p.ShipmentID=s.ShipmentID
ORDER BY p.PalletCode;

-- Which affected packs have no pallet yet? Keep these in a separate grid.
SELECT k.PackCode, b.BatchCode
FROM #Affected a JOIN Pack k ON a.BatchID=k.BatchID
JOIN ProductionBatch b ON b.BatchID=k.BatchID
WHERE k.PalletID IS NULL ORDER BY k.PackCode;
DROP TABLE #Affected;
-- RUN_ALL calls this block for L01 (flour) and L02 (sugar).
GO
-- Which lots fed this pack? Include suppliers of direct and reworked inputs.
-- Q02_BackwardTrace | @PackCode=K06
SET NOCOUNT ON;
DECLARE @PackCode nvarchar(60)=N'K06';
-- Start with the batch printed on the pack record.
-- Follow incoming transfers back to their source batches until the trail ends.
-- Look up the lots used at every step and remove repeated results.
WITH Origins AS (
    SELECT BatchID FROM Pack WHERE PackCode=@PackCode
    UNION ALL
    SELECT t.SourceBatchID FROM Origins o
    JOIN ReworkTransfer t ON o.BatchID=t.DestinationBatchID
)
SELECT DISTINCT l.InternalLotCode,i.IngredientName,s.SupplierName
FROM Origins o JOIN BatchLotConsumption c ON c.BatchID=o.BatchID
JOIN IngredientLot l ON c.IngredientLotID=l.IngredientLotID
JOIN Ingredient i ON i.IngredientID=l.IngredientID
JOIN Supplier s ON s.SupplierID=l.SupplierID
ORDER BY l.InternalLotCode OPTION (MAXRECURSION 32767);
GO
-- Which versions contain the allergen? Yes means a listed ingredient carries it.
-- Q03_AllergenVersions | @Allergen=Milk
SET NOCOUNT ON;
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
FROM Recipe r JOIN RecipeVersion v ON r.RecipeID=v.RecipeID
LEFT JOIN Hits h ON h.RecipeVersionID=v.RecipeVersionID
WHERE EXISTS(SELECT 1 FROM Hits x WHERE x.RecipeID=r.RecipeID)
ORDER BY r.RecipeCode,v.VersionNumber;
GO
-- How much rework arrived? Include batches that received zero.
-- Q04_ReworkTotals | All batches
SET NOCOUNT ON;
SELECT b.BatchCode,SUM(ISNULL(t.TransferQtyKg,0)) AS IncomingKg
FROM ProductionBatch b LEFT JOIN ReworkTransfer t
 ON b.BatchID=t.DestinationBatchID
GROUP BY b.BatchCode ORDER BY b.BatchCode;
GO
-- Where did affected packs ship? Unknown means no shop receipt is recorded.
-- Q05_Destinations | @LotCode=L01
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

SELECT b.BatchCode,k.PackCode,p.PalletCode,s.ShipmentReference,
       x.DistributorName,COALESCE(h.ShopName,N'Unknown') AS ShopName,
       h.Address,d.DeliveryDateTime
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
GO
-- What was recalled? Show pack and pallet targets with each case's status.
-- Q06_RecallHistory | All recalls
SET NOCOUNT ON;
WITH Targets AS (
 SELECT RecallActionID,PackCode AS TargetCode
 FROM RecallPack t JOIN Pack k ON k.PackID=t.PackID
 UNION ALL
 SELECT RecallActionID,PalletCode FROM RecallPallet t
 JOIN Pallet p ON t.PalletID=p.PalletID
)
SELECT RecallReference,Reason,ActionStatus,StartDateTime,ClosedDateTime,TargetCode
FROM RecallAction a LEFT JOIN Targets t ON a.RecallActionID=t.RecallActionID
ORDER BY RecallReference,TargetCode;
GO
-- Which packs are on hold? Include both direct targets and traced effects of active cases.
-- Q07_QuarantineImpact | Active actions
SET NOCOUNT ON;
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
FROM QuarantineAction a LEFT JOIN Held h ON a.QuarantineActionID=h.QuarantineActionID
LEFT JOIN Pack k ON k.PackID=h.PackID
LEFT JOIN Pallet p ON p.PalletID=k.PalletID
WHERE a.ActionStatus='Active' ORDER BY a.ActionReference,k.PackCode
OPTION (MAXRECURSION 32767);
GO
-- What went into this batch? Compare each lot amount with the planned ingredient quantity.
-- Q08_BatchDetail | @BatchCode=B12
SET NOCOUNT ON;
DECLARE @BatchCode nvarchar(60)=N'B12';
SELECT b.BatchCode,r.RecipeName,v.VersionNumber,i.IngredientName,
       l.InternalLotCode,x.PlannedQuantity AS PlannedIngredientKg,
       c.ActualConsumedQtyKg AS LotKg
FROM ProductionBatch b JOIN RecipeVersion v ON b.RecipeVersionID=v.RecipeVersionID
JOIN Recipe r ON r.RecipeID=v.RecipeID
JOIN BatchLotConsumption c ON b.BatchID=c.BatchID
JOIN IngredientLot l ON l.IngredientLotID=c.IngredientLotID
JOIN Ingredient i ON i.IngredientID=l.IngredientID
LEFT JOIN RecipeVersionIngredient x ON x.RecipeVersionID=v.RecipeVersionID
 AND x.IngredientID=l.IngredientID
WHERE b.BatchCode=@BatchCode ORDER BY l.InternalLotCode;
GO
