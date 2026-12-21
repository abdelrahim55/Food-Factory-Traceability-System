-- 03_Integrity_Procedures_Triggers.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
:ON ERROR EXIT
SET QUOTED_IDENTIFIER ON;
IF DB_NAME() NOT LIKE 'FoodFactoryTraceability[_]%' OR OBJECT_ID('dbo.Supplier') IS NULL
 OR EXISTS(SELECT 1 FROM sys.partitions WHERE object_id IN (SELECT object_id FROM sys.tables) AND index_id<=1 AND rows>0)
 THROW 52004,'Install only after table creation on an empty project.',1;
GO
CREATE TYPE dbo.BatchKeys AS TABLE (BatchID bigint NOT NULL);
GO
-- Raise 51010 if packs and outgoing rework use more mass than the batch has.
CREATE PROCEDURE dbo.usp_ValidateBatchMassBalance @Touched dbo.BatchKeys READONLY
AS
BEGIN
    SET NOCOUNT ON;

    /*
       Approved factory rule.
       ActualOutputQtyKg represents the batch's own base output EXCLUDING
       incoming rework. Available mass = base output + incoming rework.
       Packed net mass + outgoing rework must not exceed that available mass.
    */
    IF EXISTS
    (
        SELECT 1
        -- Start with just the batches touched by this change.
        FROM @Touched k JOIN dbo.ProductionBatch AS b ON k.BatchID=b.BatchID
        OUTER APPLY
        (
            -- Add the mass already in packs.
            SELECT SUM(p.NetMassKg) AS PackedQtyKg
            FROM dbo.Pack AS p
            WHERE p.BatchID = b.BatchID
        ) AS packed
        OUTER APPLY
        (
            -- Count rework sent to other batches as mass used.
            SELECT SUM(rt.TransferQtyKg) AS OutgoingReworkKg
            FROM dbo.ReworkTransfer AS rt
            WHERE rt.SourceBatchID = b.BatchID
        ) AS outgoing
        OUTER APPLY
        (
            -- Count rework received as extra mass available.
            SELECT SUM(rt.TransferQtyKg) AS IncomingReworkKg
            FROM dbo.ReworkTransfer AS rt
            WHERE rt.DestinationBatchID = b.BatchID
        ) AS incoming
        -- Treat missing sums as zero and flag any batch that used more than it had.
        WHERE COALESCE(packed.PackedQtyKg, 0) + COALESCE(outgoing.OutgoingReworkKg, 0)
              > b.ActualOutputQtyKg + COALESCE(incoming.IncomingReworkKg, 0)
    )
    BEGIN
        ;THROW 51010, 'Mass balance violation: packed quantity plus outgoing rework exceeds available batch output.', 1;
    END;
END;
GO

-- Protect used lots. Raise 51062 for a changed source or ingredient and 51011 for stock below prior use.
CREATE TRIGGER dbo.TR_IngredientLot_ValidateUsableQuantity
ON dbo.IngredientLot
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF (UPDATE(SupplierID) OR UPDATE(IngredientID))
       AND EXISTS
       (
           SELECT 1
           FROM inserted AS i
           INNER JOIN deleted AS d ON d.IngredientLotID = i.IngredientLotID
           INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = i.IngredientLotID
           WHERE i.SupplierID <> d.SupplierID OR i.IngredientID <> d.IngredientID
       )
    BEGIN
        ;THROW 51062, 'Supplier and ingredient provenance cannot be changed after a lot has been consumed.', 1;
    END;

    IF UPDATE(UsableQtyKg)
       AND EXISTS
       (
           SELECT 1
           FROM inserted AS i
           OUTER APPLY
           (
               SELECT SUM(blc.ActualConsumedQtyKg) AS ConsumedQtyKg
               FROM dbo.BatchLotConsumption AS blc
               WHERE blc.IngredientLotID = i.IngredientLotID
           ) AS used
           WHERE COALESCE(used.ConsumedQtyKg, 0) > i.UsableQtyKg
       )
    BEGIN
        ;THROW 51011, 'UsableQtyKg cannot be reduced below the lot quantity already consumed.', 1;
    END;
END;
GO

-- Keep versions separate (51012) and reject empty approvals (51013).
-- Reject dates that exclude a batch (51014) or changes to a used version's fixed details (51063).
CREATE TRIGGER dbo.TR_RecipeVersion_Validate
ON dbo.RecipeVersion
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.RecipeVersion AS otherVersion WITH (UPDLOCK, HOLDLOCK)
            ON otherVersion.RecipeID = i.RecipeID
           AND otherVersion.RecipeVersionID <> i.RecipeVersionID
           AND i.EffectiveFrom < COALESCE(otherVersion.EffectiveTo, CONVERT(DATETIME2(0), '9999-12-31T23:59:59'))
           AND otherVersion.EffectiveFrom < COALESCE(i.EffectiveTo, CONVERT(DATETIME2(0), '9999-12-31T23:59:59'))
    )
    BEGIN
        ;THROW 51012, 'Effective periods for versions of the same recipe must not overlap.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        WHERE i.ApprovalStatus = N'Approved'
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.RecipeVersionIngredient AS rvi
              WHERE rvi.RecipeVersionID = i.RecipeVersionID
          )
    )
    BEGIN
        ;THROW 51013, 'A recipe version must contain at least one ingredient before it can be approved.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ProductionBatch AS b
            ON b.RecipeVersionID = i.RecipeVersionID
        WHERE b.ProductionStartDateTime < i.EffectiveFrom
           OR (i.EffectiveTo IS NOT NULL AND b.ProductionStartDateTime >= i.EffectiveTo)
    )
    BEGIN
        ;THROW 51014, 'A recipe version cannot be changed to a period that excludes an existing batch start.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN deleted AS d ON d.RecipeVersionID = i.RecipeVersionID
        INNER JOIN dbo.ProductionBatch AS b ON b.RecipeVersionID = i.RecipeVersionID
        WHERE i.RecipeID <> d.RecipeID
           OR i.VersionNumber <> d.VersionNumber
           OR i.EffectiveFrom <> d.EffectiveFrom
           OR (d.EffectiveTo IS NOT NULL AND
               (i.EffectiveTo IS NULL OR i.EffectiveTo <> d.EffectiveTo))
           -- A one-time closing date is allowed; earlier 51014 check protects existing batches.
    )
    BEGIN
        ;THROW 51063, 'Used recipe identity/start/closed end cannot be changed; create a new version instead.', 1;
    END;
END;
GO
-- Reject ingredient edits on used versions (51064) or removal of the last approved ingredient (51015).
CREATE TRIGGER dbo.TR_RecipeVersionIngredient_ProtectApprovedVersion
ON dbo.RecipeVersionIngredient
AFTER INSERT, DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM (SELECT RecipeVersionID FROM deleted UNION SELECT RecipeVersionID FROM inserted) AS changed
        INNER JOIN dbo.ProductionBatch AS b
            ON b.RecipeVersionID = changed.RecipeVersionID
    )
    BEGIN
        ;THROW 51064, 'Ingredients of a recipe version used by production cannot be changed; create a new version instead.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM deleted AS d
        INNER JOIN dbo.RecipeVersion AS rv
            ON rv.RecipeVersionID = d.RecipeVersionID
        WHERE rv.ApprovalStatus = N'Approved'
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.RecipeVersionIngredient AS remainingIngredient
              WHERE remainingIngredient.RecipeVersionID = d.RecipeVersionID
          )
    )
    BEGIN
        ;THROW 51015, 'An approved recipe version must retain at least one ingredient.', 1;
    END;
END;
GO
-- Reject an invalid recipe at start (51016), a missing or late source finish (51065),
-- or an early destination start (51066). Reduced output can also fail mass balance (51010).
CREATE TRIGGER dbo.TR_ProductionBatch_Validate
ON dbo.ProductionBatch
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.RecipeVersion AS rv
            ON rv.RecipeVersionID = i.RecipeVersionID
        WHERE i.ProductionStartDateTime < rv.EffectiveFrom
           OR (rv.EffectiveTo IS NOT NULL AND i.ProductionStartDateTime >= rv.EffectiveTo)
    )
    BEGIN
        ;THROW 51016, 'The selected recipe version must be effective at the batch production start.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ReworkTransfer AS rt ON rt.SourceBatchID = i.BatchID
        WHERE i.CompletionDateTime IS NULL OR rt.TransferDateTime <= i.CompletionDateTime
    )
    BEGIN
        ;THROW 51065, 'A source batch completion time cannot be removed or moved after an existing rework transfer.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ReworkTransfer AS rt ON rt.DestinationBatchID = i.BatchID
        WHERE rt.TransferDateTime >= i.ProductionStartDateTime
    )
    BEGIN
        ;THROW 51066, 'A destination batch cannot start before an existing rework transfer.', 1;
    END;

    -- Include old and new keys. Unrelated batches cannot change this limit.
    DECLARE @Keys dbo.BatchKeys;
    INSERT @Keys
    SELECT BatchID FROM inserted
    UNION SELECT BatchID FROM deleted;
    EXEC dbo.usp_ValidateBatchMassBalance @Keys;
END;
GO

-- Reject excess lot use (51017), blocked lots (51018) and held or cancelled batches (51019).
-- Raise 51020 if an active hold reaches the batch through its inputs or rework.
CREATE TRIGGER dbo.TR_BatchLotConsumption_Validate
ON dbo.BatchLotConsumption
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    /* Lock the referenced lot rows while checking aggregate consumption. */
    IF EXISTS
    (
        SELECT 1
        FROM dbo.IngredientLot AS il WITH (UPDLOCK, HOLDLOCK)
        CROSS APPLY
        (
            SELECT SUM(blc.ActualConsumedQtyKg) AS TotalConsumedQtyKg
            FROM dbo.BatchLotConsumption AS blc
            WHERE blc.IngredientLotID = il.IngredientLotID
        ) AS totalUse
        WHERE il.IngredientLotID IN
        (
            SELECT IngredientLotID FROM inserted
            UNION
            SELECT IngredientLotID FROM deleted
        )
          AND COALESCE(totalUse.TotalConsumedQtyKg, 0) > il.UsableQtyKg
    )
    BEGIN
        ;THROW 51017, 'Total direct consumption from an ingredient lot cannot exceed its usable quantity.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.IngredientLot AS il
            ON il.IngredientLotID = i.IngredientLotID
        WHERE il.LotStatus IN (N'Quarantined', N'Blocked')
    )
    BEGIN
        ;THROW 51018, 'A quarantined or blocked ingredient lot cannot be consumed.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ProductionBatch AS b
            ON b.BatchID = i.BatchID
        WHERE b.BatchStatus IN (N'Quarantined', N'Cancelled')
    )
    BEGIN
        ;THROW 51019, 'A quarantined or cancelled production batch cannot consume ingredients.', 1;
    END;

    DECLARE @HasQuarantinedBatch BIT = 0;

    ;WITH BaseBlockedBatch AS
    (
        SELECT qpb.BatchID
        FROM dbo.QuarantineProductionBatch AS qpb
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qpb.QuarantineActionID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.QuarantineIngredientLot AS qil
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qil.QuarantineActionID
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = qil.IngredientLotID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.IngredientLot AS il
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = il.IngredientLotID
        WHERE il.LotStatus IN (N'Quarantined', N'Blocked')
    ),
    BlockedBatch AS
    (
        SELECT BatchID FROM BaseBlockedBatch
        UNION ALL
        SELECT rt.DestinationBatchID
        FROM dbo.ReworkTransfer AS rt
        INNER JOIN BlockedBatch AS bb ON rt.SourceBatchID = bb.BatchID
    )
    SELECT TOP (1) @HasQuarantinedBatch = 1
    FROM inserted AS i
    INNER JOIN BlockedBatch AS qb ON qb.BatchID = i.BatchID
    OPTION (MAXRECURSION 32767);

    IF @HasQuarantinedBatch = 1
    BEGIN
        ;THROW 51020, 'A batch affected by an active quarantine cannot consume additional ingredients.', 1;
    END;
END;
GO

-- Reject a loop (51023), bad transfer timing (51021) or a quarantine at either end (51022).
-- The mass check raises 51010 if the change leaves either batch short.
CREATE TRIGGER dbo.TR_ReworkTransfer_Validate
ON dbo.ReworkTransfer
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Every cycle also violates time order. Diagnose the graph first.
    /* Detect a cycle after considering existing edges plus this statement's rows. */
    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        DECLARE @HasReworkCycle BIT = 0;

        -- Build the final transfer list with each changed edge included once.
        ;WITH AllEdges AS
        (
            SELECT rt.SourceBatchID, rt.DestinationBatchID
            FROM dbo.ReworkTransfer AS rt
            WHERE NOT EXISTS
                  (SELECT 1 FROM deleted AS d WHERE d.TransferID = rt.TransferID)
              AND NOT EXISTS
                  (SELECT 1 FROM inserted AS i WHERE i.TransferID = rt.TransferID)
            UNION ALL
            SELECT i.SourceBatchID, i.DestinationBatchID
            FROM inserted AS i
        ),
        -- Start at each new destination and remember its source as the target.
        Reachability AS
        (
            SELECT i.TransferID AS StartTransferID,
                   i.SourceBatchID AS TargetSourceBatchID,
                   i.DestinationBatchID AS CurrentBatchID,
                   CAST(N'|' + CONVERT(NVARCHAR(20), i.DestinationBatchID) + N'|' AS NVARCHAR(MAX)) AS VisitedPath
            FROM inserted AS i

            UNION ALL

            -- Follow outgoing transfers and skip batches already on this path.
            SELECT r.StartTransferID,
                   r.TargetSourceBatchID,
                   e.DestinationBatchID,
                   CAST(r.VisitedPath + CONVERT(NVARCHAR(20), e.DestinationBatchID) + N'|' AS NVARCHAR(MAX))
            FROM Reachability AS r
            INNER JOIN AllEdges AS e
                ON e.SourceBatchID = r.CurrentBatchID
            WHERE CHARINDEX(N'|' + CONVERT(NVARCHAR(20), e.DestinationBatchID) + N'|', r.VisitedPath) = 0
        )
        -- Reaching the original source closes a loop. Check this before testing times.
        SELECT TOP (1) @HasReworkCycle = 1
        FROM Reachability
        WHERE CurrentBatchID = TargetSourceBatchID
        OPTION (MAXRECURSION 32767);

        IF @HasReworkCycle = 1
        BEGIN
            ;THROW 51023, 'Circular rework is not allowed; the batch genealogy must remain acyclic.', 1;
        END;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ProductionBatch AS src
            ON src.BatchID = i.SourceBatchID
        INNER JOIN dbo.ProductionBatch AS dst
            ON dst.BatchID = i.DestinationBatchID
        WHERE src.CompletionDateTime IS NULL
           OR i.TransferDateTime <= src.CompletionDateTime
           OR i.TransferDateTime >= dst.ProductionStartDateTime
           OR src.BatchStatus IN (N'Quarantined', N'Cancelled')
           OR dst.BatchStatus IN (N'Quarantined', N'Cancelled')
    )
    BEGIN
        ;THROW 51021, 'Rework must move from a completed source batch to a later destination batch before destination mixing.', 1;
    END;

    DECLARE @HasQuarantinedReworkBatch BIT = 0;

    ;WITH BaseBlockedBatch AS
    (
        SELECT qpb.BatchID
        FROM dbo.QuarantineProductionBatch AS qpb
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qpb.QuarantineActionID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.QuarantineIngredientLot AS qil
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qil.QuarantineActionID
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = qil.IngredientLotID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.IngredientLot AS il
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = il.IngredientLotID
        WHERE il.LotStatus IN (N'Quarantined', N'Blocked')
    ),
    BlockedBatch AS
    (
        SELECT BatchID FROM BaseBlockedBatch
        UNION ALL
        SELECT rt.DestinationBatchID
        FROM dbo.ReworkTransfer AS rt
        INNER JOIN BlockedBatch AS bb ON rt.SourceBatchID = bb.BatchID
    )
    SELECT TOP (1) @HasQuarantinedReworkBatch = 1
    FROM inserted AS i
    INNER JOIN BlockedBatch AS qb
        ON qb.BatchID = i.SourceBatchID OR qb.BatchID = i.DestinationBatchID
    OPTION (MAXRECURSION 32767);

    IF @HasQuarantinedReworkBatch = 1
    BEGIN
        ;THROW 51022, 'Rework cannot be transferred from or into a batch affected by active quarantine.', 1;
    END;

    -- Include old and new keys. Unrelated batches cannot change this limit.
    DECLARE @Keys dbo.BatchKeys;
    INSERT @Keys
    SELECT SourceBatchID FROM inserted
    UNION SELECT DestinationBatchID FROM inserted
    UNION SELECT SourceBatchID FROM deleted
    UNION SELECT DestinationBatchID FROM deleted;
    EXEC dbo.usp_ValidateBatchMassBalance @Keys;
END;
GO

-- Protect shipped packs (51067) and reject held or cancelled batches (51024) or traced holds (51025).
-- Reject loading after dispatch (51026), changing a held pack (51027) or using a held pallet (51028).
-- The mass check raises 51010 if packing uses too much output.
CREATE TRIGGER dbo.TR_Pack_Validate
ON dbo.Pack
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM deleted AS d
        INNER JOIN dbo.Pallet AS p ON p.PalletID = d.PalletID
        INNER JOIN dbo.Shipment AS s ON s.ShipmentID = p.ShipmentID
        WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
    )
    BEGIN
        ;THROW 51067, 'A pack in a dispatched or delivered shipment cannot be changed or deleted.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.ProductionBatch AS b
            ON b.BatchID = i.BatchID
        WHERE b.BatchStatus IN (N'Quarantined', N'Cancelled')
    )
    BEGIN
        ;THROW 51024, 'A pack cannot be created or changed for a quarantined or cancelled batch.', 1;
    END;

    DECLARE @HasQuarantinedPackBatch BIT = 0;

    ;WITH BaseBlockedBatch AS
    (
        SELECT qpb.BatchID
        FROM dbo.QuarantineProductionBatch AS qpb
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qpb.QuarantineActionID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.QuarantineIngredientLot AS qil
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qil.QuarantineActionID
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = qil.IngredientLotID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.IngredientLot AS il
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = il.IngredientLotID
        WHERE il.LotStatus IN (N'Quarantined', N'Blocked')
    ),
    BlockedBatch AS
    (
        SELECT BatchID FROM BaseBlockedBatch
        UNION ALL
        SELECT rt.DestinationBatchID
        FROM dbo.ReworkTransfer AS rt
        INNER JOIN BlockedBatch AS bb ON rt.SourceBatchID = bb.BatchID
    )
    SELECT TOP (1) @HasQuarantinedPackBatch = 1
    FROM inserted AS i
    INNER JOIN BlockedBatch AS qb ON qb.BatchID = i.BatchID
    OPTION (MAXRECURSION 32767);

    IF @HasQuarantinedPackBatch = 1
    BEGIN
        ;THROW 51025, 'A pack cannot be created or changed for a batch affected by active quarantine.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.Pallet AS p
            ON p.PalletID = i.PalletID
        INNER JOIN dbo.Shipment AS s
            ON s.ShipmentID = p.ShipmentID
        WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
    )
    BEGIN
        ;THROW 51026, 'A pack cannot be added to a pallet after its shipment has been dispatched.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.QuarantinePack AS qp ON qp.PackID = i.PackID
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qp.QuarantineActionID
        WHERE qa.ActionStatus = N'Active'
    )
    BEGIN
        ;THROW 51027, 'A pack under active quarantine cannot be modified.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.QuarantinePallet AS qp ON qp.PalletID = i.PalletID
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qp.QuarantineActionID
        WHERE qa.ActionStatus = N'Active'
    )
    BEGIN
        ;THROW 51028, 'A pack cannot be assigned to a pallet under active quarantine.', 1;
    END;

    -- Include old and new keys. Unrelated batches cannot change this limit.
    DECLARE @Keys dbo.BatchKeys;
    INSERT @Keys
    SELECT BatchID FROM inserted
    UNION SELECT BatchID FROM deleted;
    EXEC dbo.usp_ValidateBatchMassBalance @Keys;
END;
GO

-- Reject moving or removing a shipped pallet (51068), adding one after dispatch (51029)
-- or assigning a held pallet to a shipment (51030).
CREATE TRIGGER dbo.TR_Pallet_Validate
ON dbo.Pallet
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM deleted AS d
        INNER JOIN dbo.Shipment AS oldShipment ON oldShipment.ShipmentID = d.ShipmentID
        LEFT JOIN inserted AS i ON i.PalletID = d.PalletID
        WHERE oldShipment.ShipmentStatus IN (N'Dispatched', N'Delivered')
          AND (i.PalletID IS NULL OR i.ShipmentID IS NULL OR i.ShipmentID <> d.ShipmentID)
    )
    BEGIN
        ;THROW 51068, 'A pallet cannot be removed or reassigned after its shipment has been dispatched.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.Shipment AS s
            ON s.ShipmentID = i.ShipmentID
        WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
    )
    BEGIN
        ;THROW 51029, 'A pallet cannot be assigned to a shipment after dispatch.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN dbo.QuarantinePallet AS qp ON qp.PalletID = i.PalletID
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qp.QuarantineActionID
        WHERE qa.ActionStatus = N'Active'
          AND i.ShipmentID IS NOT NULL
    )
    BEGIN
        ;THROW 51030, 'A pallet under active quarantine cannot be assigned to a shipment.', 1;
    END;
END;
GO

-- Protect dispatch details (51069). Reject dispatch with no pallets (51031) or an empty pallet (51032).
-- Raise 51033 if a quarantine or recall affects the load.
CREATE TRIGGER dbo.TR_Shipment_ValidateDispatch
ON dbo.Shipment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN deleted AS d ON d.ShipmentID = i.ShipmentID
        WHERE d.ShipmentStatus IN (N'Dispatched', N'Delivered')
          AND
          (
              i.DistributorID <> d.DistributorID
              OR i.DispatchDateTime <> d.DispatchDateTime
              OR i.ShipmentStatus IN (N'Planned', N'Cancelled')
          )
    )
    BEGIN
        ;THROW 51069, 'Dispatched shipment identity, distributor and dispatch time are immutable; a dispatched shipment cannot return to Planned/Cancelled.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS s
        WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
          AND NOT EXISTS (SELECT 1 FROM dbo.Pallet AS p WHERE p.ShipmentID = s.ShipmentID)
    )
    BEGIN
        ;THROW 51031, 'A dispatched shipment must contain at least one pallet.', 1;
    END;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS s
        INNER JOIN dbo.Pallet AS p ON p.ShipmentID = s.ShipmentID
        WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
          AND NOT EXISTS (SELECT 1 FROM dbo.Pack AS pk WHERE pk.PalletID = p.PalletID)
    )
    BEGIN
        ;THROW 51032, 'Every pallet in a dispatched shipment must contain at least one pack.', 1;
    END;

    DECLARE @HasBlockedStock BIT = 0;

    ;WITH BaseBlockedBatch AS
    (
        SELECT qpb.BatchID
        FROM dbo.QuarantineProductionBatch AS qpb
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qpb.QuarantineActionID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.QuarantineIngredientLot AS qil
        INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = qil.QuarantineActionID
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = qil.IngredientLotID
        WHERE qa.ActionStatus = N'Active' AND qa.ClosedDateTime IS NULL
        UNION
        SELECT blc.BatchID
        FROM dbo.IngredientLot AS il
        INNER JOIN dbo.BatchLotConsumption AS blc ON blc.IngredientLotID = il.IngredientLotID
        WHERE il.LotStatus IN (N'Quarantined', N'Blocked')
    ),
    BlockedBatch AS
    (
        SELECT BatchID FROM BaseBlockedBatch
        UNION ALL
        SELECT rt.DestinationBatchID
        FROM dbo.ReworkTransfer AS rt
        INNER JOIN BlockedBatch AS bb ON rt.SourceBatchID = bb.BatchID
    )
    SELECT TOP (1) @HasBlockedStock = 1
    FROM inserted AS s
    INNER JOIN dbo.Pallet AS p ON p.ShipmentID = s.ShipmentID
    INNER JOIN dbo.Pack AS pk ON pk.PalletID = p.PalletID
    WHERE s.ShipmentStatus IN (N'Dispatched', N'Delivered')
      AND
      (
          p.PalletStatus IN (N'Quarantined', N'Recalled')
          OR pk.PackStatus IN (N'Quarantined', N'Recalled')
          OR EXISTS
             (SELECT 1
              FROM dbo.QuarantinePallet AS q
              INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = q.QuarantineActionID
              WHERE q.PalletID = p.PalletID AND qa.ActionStatus = N'Active')
          OR EXISTS
             (SELECT 1
              FROM dbo.QuarantinePack AS q
              INNER JOIN dbo.QuarantineAction AS qa ON qa.QuarantineActionID = q.QuarantineActionID
              WHERE q.PackID = pk.PackID AND qa.ActionStatus = N'Active')
          OR EXISTS
             (SELECT 1
              FROM dbo.RecallPallet AS r
              INNER JOIN dbo.RecallAction AS ra ON ra.RecallActionID = r.RecallActionID
              WHERE r.PalletID = p.PalletID AND ra.ActionStatus = N'Active')
          OR EXISTS
             (SELECT 1
              FROM dbo.RecallPack AS r
              INNER JOIN dbo.RecallAction AS ra ON ra.RecallActionID = r.RecallActionID
              WHERE r.PackID = pk.PackID AND ra.ActionStatus = N'Active')
          OR EXISTS (SELECT 1 FROM BlockedBatch bb WHERE bb.BatchID = pk.BatchID)
          OR EXISTS
             (SELECT 1 FROM dbo.ProductionBatch b
              WHERE b.BatchID = pk.BatchID AND b.BatchStatus IN (N'Quarantined', N'Cancelled'))
      )
    OPTION (MAXRECURSION 32767);

    IF @HasBlockedStock = 1
    BEGIN
        ;THROW 51033, 'Dispatch blocked: the shipment contains stock under active quarantine or recall, or known affected descendants.', 1;
    END;
END;
GO

-- Raise 51034 if the pack has not shipped, the distributor differs or delivery is too early.
CREATE TRIGGER dbo.TR_Delivery_Validate
ON dbo.Delivery
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS d
        INNER JOIN dbo.Pack AS pk ON pk.PackID = d.PackID
        LEFT JOIN dbo.Pallet AS p ON p.PalletID = pk.PalletID
        LEFT JOIN dbo.Shipment AS s ON s.ShipmentID = p.ShipmentID
        WHERE p.PalletID IS NULL
           OR s.ShipmentID IS NULL
           OR s.ShipmentStatus NOT IN (N'Dispatched', N'Delivered')
           OR d.DistributorID <> s.DistributorID
           OR d.DeliveryDateTime <= s.DispatchDateTime
    )
    BEGIN
        ;THROW 51034, 'Delivery requires a shipped pack, the same distributor as its shipment, and a delivery time after dispatch.', 1;
    END;
END;
GO

-- Raise 51035 if a quarantine starts without a lot, batch, pack or pallet to hold.
CREATE TRIGGER dbo.TR_QuarantineAction_ValidateTargets
ON dbo.QuarantineAction
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS a
        WHERE a.ActionStatus = N'Active'
          AND NOT EXISTS (SELECT 1 FROM dbo.QuarantineIngredientLot t WHERE t.QuarantineActionID = a.QuarantineActionID)
          AND NOT EXISTS (SELECT 1 FROM dbo.QuarantineProductionBatch t WHERE t.QuarantineActionID = a.QuarantineActionID)
          AND NOT EXISTS (SELECT 1 FROM dbo.QuarantinePack t WHERE t.QuarantineActionID = a.QuarantineActionID)
          AND NOT EXISTS (SELECT 1 FROM dbo.QuarantinePallet t WHERE t.QuarantineActionID = a.QuarantineActionID)
    )
    BEGIN
        ;THROW 51035, 'A quarantine action must have at least one lot, batch, pack, or pallet target before activation.', 1;
    END;
END;
GO

-- Raise 51036 if a recall starts without a pack or pallet to recall.
CREATE TRIGGER dbo.TR_RecallAction_ValidateTargets
ON dbo.RecallAction
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS a
        WHERE a.ActionStatus = N'Active'
          AND NOT EXISTS (SELECT 1 FROM dbo.RecallPack t WHERE t.RecallActionID = a.RecallActionID)
          AND NOT EXISTS (SELECT 1 FROM dbo.RecallPallet t WHERE t.RecallActionID = a.RecallActionID)
    )
    BEGIN
        ;THROW 51036, 'A recall action must have at least one pack or pallet target before activation.', 1;
    END;
END;
GO

/* Target rows can only be attached to actions that are not closed/cancelled. */
-- Raise 51056 if a lot is added to a closed or cancelled quarantine.
CREATE TRIGGER dbo.TR_QuarantineIngredientLot_ValidateAction
ON dbo.QuarantineIngredientLot
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.QuarantineAction AS a ON a.QuarantineActionID = i.QuarantineActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51056, 'Cannot add a target to a closed or cancelled quarantine action.', 1;
    END;
END;
GO
-- Raise 51057 if a batch is added to a closed or cancelled quarantine.
CREATE TRIGGER dbo.TR_QuarantineProductionBatch_ValidateAction
ON dbo.QuarantineProductionBatch
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.QuarantineAction AS a ON a.QuarantineActionID = i.QuarantineActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51057, 'Cannot add a target to a closed or cancelled quarantine action.', 1;
    END;
END;
GO
-- Raise 51058 if a pack is added to a closed or cancelled quarantine.
CREATE TRIGGER dbo.TR_QuarantinePack_ValidateAction
ON dbo.QuarantinePack
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.QuarantineAction AS a ON a.QuarantineActionID = i.QuarantineActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51058, 'Cannot add a target to a closed or cancelled quarantine action.', 1;
    END;
END;
GO
-- Raise 51059 if a pallet is added to a closed or cancelled quarantine.
CREATE TRIGGER dbo.TR_QuarantinePallet_ValidateAction
ON dbo.QuarantinePallet
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.QuarantineAction AS a ON a.QuarantineActionID = i.QuarantineActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51059, 'Cannot add a target to a closed or cancelled quarantine action.', 1;
    END;
END;
GO
-- Raise 51060 if a pack is added to a closed or cancelled recall.
CREATE TRIGGER dbo.TR_RecallPack_ValidateAction
ON dbo.RecallPack
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.RecallAction AS a ON a.RecallActionID = i.RecallActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51060, 'Cannot add a target to a closed or cancelled recall action.', 1;
    END;
END;
GO
-- Raise 51061 if a pallet is added to a closed or cancelled recall.
CREATE TRIGGER dbo.TR_RecallPallet_ValidateAction
ON dbo.RecallPallet
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
        SELECT 1 FROM inserted AS i
        INNER JOIN dbo.RecallAction AS a ON a.RecallActionID = i.RecallActionID
        WHERE a.ActionStatus IN (N'Closed', N'Cancelled')
    )
    BEGIN
        ;THROW 51061, 'Cannot add a target to a closed or cancelled recall action.', 1;
    END;
END;
GO

/* Safety-action targets are append-only to preserve the audit trail. */
-- Raise 51037 on edits or deletes to keep the quarantine history for this lot.
CREATE TRIGGER dbo.TR_QuarantineIngredientLot_AppendOnly
ON dbo.QuarantineIngredientLot
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51037, 'Quarantine target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
-- Raise 51038 on edits or deletes to keep the quarantine history for this batch.
CREATE TRIGGER dbo.TR_QuarantineProductionBatch_AppendOnly
ON dbo.QuarantineProductionBatch
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51038, 'Quarantine target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
-- Raise 51039 on edits or deletes to keep the quarantine history for this pack.
CREATE TRIGGER dbo.TR_QuarantinePack_AppendOnly
ON dbo.QuarantinePack
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51039, 'Quarantine target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
-- Raise 51040 on edits or deletes to keep the quarantine history for this pallet.
CREATE TRIGGER dbo.TR_QuarantinePallet_AppendOnly
ON dbo.QuarantinePallet
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51040, 'Quarantine target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
-- Raise 51041 on edits or deletes to keep the recall history for this pack.
CREATE TRIGGER dbo.TR_RecallPack_AppendOnly
ON dbo.RecallPack
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51041, 'Recall target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
-- Raise 51042 on edits or deletes to keep the recall history for this pallet.
CREATE TRIGGER dbo.TR_RecallPallet_AppendOnly
ON dbo.RecallPallet
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    ;THROW 51042, 'Recall target history is append-only. Cancel/close the action and create a corrected action instead.', 1;
END;
GO
