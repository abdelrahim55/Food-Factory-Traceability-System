-- 02_Create_Tables.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
:ON ERROR EXIT
SET QUOTED_IDENTIFIER ON;
IF DB_NAME() NOT LIKE 'FoodFactoryTraceability[_]%' OR EXISTS(SELECT 1 FROM sys.tables WHERE is_ms_shipped=0)
 THROW 52003,'Expected an empty project database.',1;
GO
-- Each row records a supplier that sends ingredients.
CREATE TABLE dbo.Supplier
(
    SupplierID       BIGINT IDENTITY(1,1) NOT NULL,
    SupplierCode     NVARCHAR(50) NOT NULL,
    SupplierName     NVARCHAR(150) NOT NULL,
    ContactName      NVARCHAR(150) NULL,
    Email            NVARCHAR(254) NULL,
    Phone            NVARCHAR(30) NULL,
    SupplierStatus   NVARCHAR(20) NOT NULL CONSTRAINT DF_Supplier_Status DEFAULT (N'Active'),
    CONSTRAINT PK_Supplier PRIMARY KEY (SupplierID),
    CONSTRAINT UQ_Supplier_SupplierCode UNIQUE (SupplierCode),
    CONSTRAINT CK_Supplier_Status CHECK (SupplierStatus IN (N'Active', N'Inactive', N'Blocked'))
);
GO

-- Each row records an ingredient type used in recipes.
CREATE TABLE dbo.Ingredient
(
    IngredientID     BIGINT IDENTITY(1,1) NOT NULL,
    IngredientCode   NVARCHAR(50) NOT NULL,
    IngredientName   NVARCHAR(150) NOT NULL,
    Description      NVARCHAR(500) NULL,
    BaseUnit         NVARCHAR(10) NOT NULL CONSTRAINT DF_Ingredient_BaseUnit DEFAULT (N'kg'),
    IsActive         BIT NOT NULL CONSTRAINT DF_Ingredient_IsActive DEFAULT (1),
    CONSTRAINT PK_Ingredient PRIMARY KEY (IngredientID),
    CONSTRAINT UQ_Ingredient_IngredientCode UNIQUE (IngredientCode),
    CONSTRAINT CK_Ingredient_BaseUnit CHECK (BaseUnit = N'kg')
);
GO

-- Each row records one delivery lot of an ingredient from a supplier.
CREATE TABLE dbo.IngredientLot
(
    IngredientLotID      BIGINT IDENTITY(1,1) NOT NULL,
    InternalLotCode      NVARCHAR(60) NOT NULL,
    SupplierLotReference NVARCHAR(100) NULL,
    SupplierID           BIGINT NOT NULL,
    IngredientID         BIGINT NOT NULL,
    ReceivedDate         DATE NOT NULL,
    ReceivedQtyKg        DECIMAL(12,3) NOT NULL,
    UsableQtyKg          DECIMAL(12,3) NOT NULL,
    ExpiryDate           DATE NULL,
    LotStatus            NVARCHAR(20) NOT NULL CONSTRAINT DF_IngredientLot_Status DEFAULT (N'Received'),
    CONSTRAINT PK_IngredientLot PRIMARY KEY (IngredientLotID),
    CONSTRAINT UQ_IngredientLot_InternalLotCode UNIQUE (InternalLotCode),
    CONSTRAINT FK_IngredientLot_Supplier FOREIGN KEY (SupplierID) REFERENCES dbo.Supplier(SupplierID),
    CONSTRAINT FK_IngredientLot_Ingredient FOREIGN KEY (IngredientID) REFERENCES dbo.Ingredient(IngredientID),
    CONSTRAINT CK_IngredientLot_Quantities CHECK (ReceivedQtyKg > 0 AND UsableQtyKg >= 0 AND UsableQtyKg <= ReceivedQtyKg),
    CONSTRAINT CK_IngredientLot_Expiry CHECK (ExpiryDate IS NULL OR ExpiryDate >= ReceivedDate),
    CONSTRAINT CK_IngredientLot_Status CHECK (LotStatus IN (N'Received', N'Available', N'Quarantined', N'Depleted', N'Expired', N'Blocked'))
);
GO
CREATE UNIQUE INDEX UX_IngredientLot_SupplierLotReference
    ON dbo.IngredientLot(SupplierID, SupplierLotReference)
    WHERE SupplierLotReference IS NOT NULL;
GO

-- Each row records a named recipe for a product.
CREATE TABLE dbo.Recipe
(
    RecipeID       BIGINT IDENTITY(1,1) NOT NULL,
    RecipeCode     NVARCHAR(50) NOT NULL,
    RecipeName     NVARCHAR(150) NOT NULL,
    ProductName    NVARCHAR(150) NOT NULL,
    Description    NVARCHAR(500) NULL,
    RecipeStatus   NVARCHAR(20) NOT NULL CONSTRAINT DF_Recipe_Status DEFAULT (N'Draft'),
    CONSTRAINT PK_Recipe PRIMARY KEY (RecipeID),
    CONSTRAINT UQ_Recipe_RecipeCode UNIQUE (RecipeCode),
    CONSTRAINT CK_Recipe_Status CHECK (RecipeStatus IN (N'Draft', N'Active', N'Retired'))
);
GO

-- Each row records a dated version of one recipe.
CREATE TABLE dbo.RecipeVersion
(
    RecipeVersionID BIGINT IDENTITY(1,1) NOT NULL,
    RecipeID        BIGINT NOT NULL,
    VersionNumber   INT NOT NULL,
    EffectiveFrom   DATETIME2(0) NOT NULL,
    EffectiveTo     DATETIME2(0) NULL,
    ApprovalStatus  NVARCHAR(20) NOT NULL CONSTRAINT DF_RecipeVersion_Status DEFAULT (N'Draft'),
    CONSTRAINT PK_RecipeVersion PRIMARY KEY (RecipeVersionID),
    CONSTRAINT UQ_RecipeVersion_Recipe_Version UNIQUE (RecipeID, VersionNumber),
    CONSTRAINT FK_RecipeVersion_Recipe FOREIGN KEY (RecipeID) REFERENCES dbo.Recipe(RecipeID),
    CONSTRAINT CK_RecipeVersion_Number CHECK (VersionNumber > 0),
    CONSTRAINT CK_RecipeVersion_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo > EffectiveFrom),
    CONSTRAINT CK_RecipeVersion_Status CHECK (ApprovalStatus IN (N'Draft', N'Approved', N'Retired'))
);
GO

-- Each row records the planned amount of one ingredient in a version.
CREATE TABLE dbo.RecipeVersionIngredient
(
    RecipeVersionID BIGINT NOT NULL,
    IngredientID    BIGINT NOT NULL,
    PlannedQuantity DECIMAL(12,3) NOT NULL,
    UnitOfMeasure   NVARCHAR(10) NOT NULL CONSTRAINT DF_RecipeVersionIngredient_UOM DEFAULT (N'kg'),
    PreparationNote NVARCHAR(300) NULL,
    CONSTRAINT PK_RecipeVersionIngredient PRIMARY KEY (RecipeVersionID, IngredientID),
    CONSTRAINT FK_RecipeVersionIngredient_RecipeVersion FOREIGN KEY (RecipeVersionID) REFERENCES dbo.RecipeVersion(RecipeVersionID),
    CONSTRAINT FK_RecipeVersionIngredient_Ingredient FOREIGN KEY (IngredientID) REFERENCES dbo.Ingredient(IngredientID),
    CONSTRAINT CK_RecipeVersionIngredient_Quantity CHECK (PlannedQuantity > 0),
    CONSTRAINT CK_RecipeVersionIngredient_UOM CHECK (UnitOfMeasure = N'kg')
);
GO

-- Each row records an allergen the factory tracks.
CREATE TABLE dbo.Allergen
(
    AllergenID    BIGINT IDENTITY(1,1) NOT NULL,
    AllergenCode  NVARCHAR(50) NOT NULL,
    AllergenName  NVARCHAR(120) NOT NULL,
    Description   NVARCHAR(500) NULL,
    CONSTRAINT PK_Allergen PRIMARY KEY (AllergenID),
    CONSTRAINT UQ_Allergen_AllergenCode UNIQUE (AllergenCode),
    CONSTRAINT UQ_Allergen_AllergenName UNIQUE (AllergenName)
);
GO

-- Each row records one allergen linked to an ingredient.
CREATE TABLE dbo.IngredientAllergen
(
    IngredientID BIGINT NOT NULL,
    AllergenID   BIGINT NOT NULL,
    CONSTRAINT PK_IngredientAllergen PRIMARY KEY (IngredientID, AllergenID),
    CONSTRAINT FK_IngredientAllergen_Ingredient FOREIGN KEY (IngredientID) REFERENCES dbo.Ingredient(IngredientID),
    CONSTRAINT FK_IngredientAllergen_Allergen FOREIGN KEY (AllergenID) REFERENCES dbo.Allergen(AllergenID)
);
GO

-- Each row records one production run using a recipe version.
CREATE TABLE dbo.ProductionBatch
(
    BatchID                 BIGINT IDENTITY(1,1) NOT NULL,
    BatchCode               NVARCHAR(60) NOT NULL,
    RecipeVersionID         BIGINT NOT NULL,
    ProductionStartDateTime DATETIME2(0) NOT NULL,
    CompletionDateTime      DATETIME2(0) NULL,
    ActualOutputQtyKg       DECIMAL(12,3) NOT NULL CONSTRAINT DF_ProductionBatch_Output DEFAULT (0),
    BatchStatus             NVARCHAR(20) NOT NULL CONSTRAINT DF_ProductionBatch_Status DEFAULT (N'Planned'),
    CONSTRAINT PK_ProductionBatch PRIMARY KEY (BatchID),
    CONSTRAINT UQ_ProductionBatch_BatchCode UNIQUE (BatchCode),
    CONSTRAINT FK_ProductionBatch_RecipeVersion FOREIGN KEY (RecipeVersionID) REFERENCES dbo.RecipeVersion(RecipeVersionID),
    CONSTRAINT CK_ProductionBatch_Dates CHECK (CompletionDateTime IS NULL OR CompletionDateTime >= ProductionStartDateTime),
    CONSTRAINT CK_ProductionBatch_Output CHECK (ActualOutputQtyKg >= 0),
    CONSTRAINT CK_ProductionBatch_Status CHECK (BatchStatus IN (N'Planned', N'InProgress', N'Completed', N'Quarantined', N'Cancelled')) ,
    CONSTRAINT CK_ProductionBatch_CompletedDate CHECK (BatchStatus <> N'Completed' OR CompletionDateTime IS NOT NULL)
);
GO

-- Each row records the amount taken from a lot for a batch.
CREATE TABLE dbo.BatchLotConsumption
(
    ConsumptionID       BIGINT IDENTITY(1,1) NOT NULL,
    BatchID             BIGINT NOT NULL,
    IngredientLotID     BIGINT NOT NULL,
    ActualConsumedQtyKg DECIMAL(12,3) NOT NULL,
    ConsumedAtDateTime  DATETIME2(0) NOT NULL,
    OperatorReference   NVARCHAR(100) NULL,
    CONSTRAINT PK_BatchLotConsumption PRIMARY KEY (ConsumptionID),
    CONSTRAINT FK_BatchLotConsumption_Batch FOREIGN KEY (BatchID) REFERENCES dbo.ProductionBatch(BatchID),
    CONSTRAINT FK_BatchLotConsumption_IngredientLot FOREIGN KEY (IngredientLotID) REFERENCES dbo.IngredientLot(IngredientLotID),
    CONSTRAINT CK_BatchLotConsumption_Quantity CHECK (ActualConsumedQtyKg > 0)
);
GO

-- Each row records a distributor that receives shipments.
CREATE TABLE dbo.Distributor
(
    DistributorID     BIGINT IDENTITY(1,1) NOT NULL,
    DistributorCode   NVARCHAR(50) NOT NULL,
    DistributorName   NVARCHAR(150) NOT NULL,
    ContactName       NVARCHAR(150) NULL,
    Email             NVARCHAR(254) NULL,
    Phone             NVARCHAR(30) NULL,
    DistributorStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Distributor_Status DEFAULT (N'Active'),
    CONSTRAINT PK_Distributor PRIMARY KEY (DistributorID),
    CONSTRAINT UQ_Distributor_DistributorCode UNIQUE (DistributorCode),
    CONSTRAINT CK_Distributor_Status CHECK (DistributorStatus IN (N'Active', N'Inactive', N'Blocked'))
);
GO

-- Each row records one consignment for a distributor.
CREATE TABLE dbo.Shipment
(
    ShipmentID        BIGINT IDENTITY(1,1) NOT NULL,
    ShipmentReference NVARCHAR(60) NOT NULL,
    DistributorID     BIGINT NOT NULL,
    DispatchDateTime  DATETIME2(0) NOT NULL,
    ShipmentStatus    NVARCHAR(20) NOT NULL CONSTRAINT DF_Shipment_Status DEFAULT (N'Planned'),
    CONSTRAINT PK_Shipment PRIMARY KEY (ShipmentID),
    CONSTRAINT UQ_Shipment_ShipmentReference UNIQUE (ShipmentReference),
    CONSTRAINT FK_Shipment_Distributor FOREIGN KEY (DistributorID) REFERENCES dbo.Distributor(DistributorID),
    CONSTRAINT CK_Shipment_Status CHECK (ShipmentStatus IN (N'Planned', N'Dispatched', N'Delivered', N'Cancelled'))
);
GO

-- Each row records one pallet that can join a shipment.
CREATE TABLE dbo.Pallet
(
    PalletID          BIGINT IDENTITY(1,1) NOT NULL,
    PalletCode        NVARCHAR(60) NOT NULL,
    ShipmentID        BIGINT NULL,
    CreatedAtDateTime DATETIME2(0) NOT NULL,
    PalletStatus      NVARCHAR(20) NOT NULL CONSTRAINT DF_Pallet_Status DEFAULT (N'Open'),
    CONSTRAINT PK_Pallet PRIMARY KEY (PalletID),
    CONSTRAINT UQ_Pallet_PalletCode UNIQUE (PalletCode),
    CONSTRAINT FK_Pallet_Shipment FOREIGN KEY (ShipmentID) REFERENCES dbo.Shipment(ShipmentID),
    CONSTRAINT CK_Pallet_Status CHECK (PalletStatus IN (N'Open', N'Ready', N'Dispatched', N'Quarantined', N'Recalled'))
);
GO

-- Each row records a labelled pack from a batch, possibly still loose.
CREATE TABLE dbo.Pack
(
    PackID          BIGINT IDENTITY(1,1) NOT NULL,
    PackCode        NVARCHAR(60) NOT NULL,
    BatchID         BIGINT NOT NULL,
    PalletID        BIGINT NULL,
    PackingDateTime DATETIME2(0) NOT NULL,
    NetMassKg       DECIMAL(12,3) NOT NULL,
    PackStatus      NVARCHAR(20) NOT NULL CONSTRAINT DF_Pack_Status DEFAULT (N'Produced'),
    CONSTRAINT PK_Pack PRIMARY KEY (PackID),
    CONSTRAINT UQ_Pack_PackCode UNIQUE (PackCode),
    CONSTRAINT FK_Pack_Batch FOREIGN KEY (BatchID) REFERENCES dbo.ProductionBatch(BatchID),
    CONSTRAINT FK_Pack_Pallet FOREIGN KEY (PalletID) REFERENCES dbo.Pallet(PalletID),
    CONSTRAINT CK_Pack_NetMass CHECK (NetMassKg > 0),
    CONSTRAINT CK_Pack_Status CHECK (PackStatus IN (N'Produced', N'Available', N'Dispatched', N'Delivered', N'Quarantined', N'Recalled'))
);
GO

-- Each row records one movement of rework between two batches.
CREATE TABLE dbo.ReworkTransfer
(
    TransferID         BIGINT IDENTITY(1,1) NOT NULL,
    SourceBatchID      BIGINT NOT NULL,
    DestinationBatchID BIGINT NOT NULL,
    TransferDateTime   DATETIME2(0) NOT NULL,
    TransferQtyKg      DECIMAL(12,3) NOT NULL,
    Reason             NVARCHAR(500) NOT NULL,
    CONSTRAINT PK_ReworkTransfer PRIMARY KEY (TransferID),
    CONSTRAINT FK_ReworkTransfer_SourceBatch FOREIGN KEY (SourceBatchID) REFERENCES dbo.ProductionBatch(BatchID),
    CONSTRAINT FK_ReworkTransfer_DestinationBatch FOREIGN KEY (DestinationBatchID) REFERENCES dbo.ProductionBatch(BatchID),
    CONSTRAINT CK_ReworkTransfer_DifferentBatches CHECK (SourceBatchID <> DestinationBatchID),
    CONSTRAINT CK_ReworkTransfer_Quantity CHECK (TransferQtyKg > 0)
);
GO

-- Each row records one shop that can receive packs.
CREATE TABLE dbo.Shop
(
    ShopID     BIGINT IDENTITY(1,1) NOT NULL,
    ShopCode   NVARCHAR(50) NOT NULL,
    ShopName   NVARCHAR(150) NOT NULL,
    Address    NVARCHAR(300) NULL,
    ShopStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Shop_Status DEFAULT (N'Active'),
    CONSTRAINT PK_Shop PRIMARY KEY (ShopID),
    CONSTRAINT UQ_Shop_ShopCode UNIQUE (ShopCode),
    CONSTRAINT CK_Shop_Status CHECK (ShopStatus IN (N'Active', N'Inactive'))
);
GO

-- Each row records a pack delivered to a shop by a distributor.
CREATE TABLE dbo.Delivery
(
    DeliveryID       BIGINT IDENTITY(1,1) NOT NULL,
    PackID           BIGINT NOT NULL,
    DistributorID    BIGINT NOT NULL,
    ShopID           BIGINT NOT NULL,
    DeliveryDateTime DATETIME2(0) NOT NULL,
    DeliveryReference NVARCHAR(60) NULL,
    CONSTRAINT PK_Delivery PRIMARY KEY (DeliveryID),
    CONSTRAINT UQ_Delivery_Pack UNIQUE (PackID),
    CONSTRAINT FK_Delivery_Pack FOREIGN KEY (PackID) REFERENCES dbo.Pack(PackID),
    CONSTRAINT FK_Delivery_Distributor FOREIGN KEY (DistributorID) REFERENCES dbo.Distributor(DistributorID),
    CONSTRAINT FK_Delivery_Shop FOREIGN KEY (ShopID) REFERENCES dbo.Shop(ShopID)
);
GO
CREATE UNIQUE INDEX UX_Delivery_DeliveryReference
    ON dbo.Delivery(DeliveryReference)
    WHERE DeliveryReference IS NOT NULL;
GO

-- Each row records a quarantine case and its status.
CREATE TABLE dbo.QuarantineAction
(
    QuarantineActionID BIGINT IDENTITY(1,1) NOT NULL,
    ActionReference    NVARCHAR(60) NOT NULL,
    Reason             NVARCHAR(500) NOT NULL,
    StartDateTime      DATETIME2(0) NOT NULL,
    ClosedDateTime     DATETIME2(0) NULL,
    ActionStatus       NVARCHAR(20) NOT NULL CONSTRAINT DF_QuarantineAction_Status DEFAULT (N'Draft'),
    CONSTRAINT PK_QuarantineAction PRIMARY KEY (QuarantineActionID),
    CONSTRAINT UQ_QuarantineAction_ActionReference UNIQUE (ActionReference),
    CONSTRAINT CK_QuarantineAction_Dates CHECK (ClosedDateTime IS NULL OR ClosedDateTime >= StartDateTime),
    CONSTRAINT CK_QuarantineAction_Status CHECK
    (
        ActionStatus IN (N'Draft', N'Active', N'Closed', N'Cancelled')
        AND NOT (ActionStatus = N'Active' AND ClosedDateTime IS NOT NULL)
        AND NOT (ActionStatus = N'Closed' AND ClosedDateTime IS NULL)
    )
);
GO

-- Each row records a lot targeted by a quarantine.
CREATE TABLE dbo.QuarantineIngredientLot
(
    QuarantineActionID BIGINT NOT NULL,
    IngredientLotID    BIGINT NOT NULL,
    CONSTRAINT PK_QuarantineIngredientLot PRIMARY KEY (QuarantineActionID, IngredientLotID),
    CONSTRAINT FK_QuarantineIngredientLot_Action FOREIGN KEY (QuarantineActionID) REFERENCES dbo.QuarantineAction(QuarantineActionID),
    CONSTRAINT FK_QuarantineIngredientLot_Lot FOREIGN KEY (IngredientLotID) REFERENCES dbo.IngredientLot(IngredientLotID)
);
GO

-- Each row records a batch targeted by a quarantine.
CREATE TABLE dbo.QuarantineProductionBatch
(
    QuarantineActionID BIGINT NOT NULL,
    BatchID            BIGINT NOT NULL,
    CONSTRAINT PK_QuarantineProductionBatch PRIMARY KEY (QuarantineActionID, BatchID),
    CONSTRAINT FK_QuarantineProductionBatch_Action FOREIGN KEY (QuarantineActionID) REFERENCES dbo.QuarantineAction(QuarantineActionID),
    CONSTRAINT FK_QuarantineProductionBatch_Batch FOREIGN KEY (BatchID) REFERENCES dbo.ProductionBatch(BatchID)
);
GO

-- Each row records a pack targeted by a quarantine.
CREATE TABLE dbo.QuarantinePack
(
    QuarantineActionID BIGINT NOT NULL,
    PackID             BIGINT NOT NULL,
    CONSTRAINT PK_QuarantinePack PRIMARY KEY (QuarantineActionID, PackID),
    CONSTRAINT FK_QuarantinePack_Action FOREIGN KEY (QuarantineActionID) REFERENCES dbo.QuarantineAction(QuarantineActionID),
    CONSTRAINT FK_QuarantinePack_Pack FOREIGN KEY (PackID) REFERENCES dbo.Pack(PackID)
);
GO

-- Each row records a pallet targeted by a quarantine.
CREATE TABLE dbo.QuarantinePallet
(
    QuarantineActionID BIGINT NOT NULL,
    PalletID           BIGINT NOT NULL,
    CONSTRAINT PK_QuarantinePallet PRIMARY KEY (QuarantineActionID, PalletID),
    CONSTRAINT FK_QuarantinePallet_Action FOREIGN KEY (QuarantineActionID) REFERENCES dbo.QuarantineAction(QuarantineActionID),
    CONSTRAINT FK_QuarantinePallet_Pallet FOREIGN KEY (PalletID) REFERENCES dbo.Pallet(PalletID)
);
GO

-- Each row records a recall case and its status.
CREATE TABLE dbo.RecallAction
(
    RecallActionID BIGINT IDENTITY(1,1) NOT NULL,
    RecallReference NVARCHAR(60) NOT NULL,
    Reason          NVARCHAR(500) NOT NULL,
    StartDateTime   DATETIME2(0) NOT NULL,
    ClosedDateTime  DATETIME2(0) NULL,
    ActionStatus    NVARCHAR(20) NOT NULL CONSTRAINT DF_RecallAction_Status DEFAULT (N'Draft'),
    CONSTRAINT PK_RecallAction PRIMARY KEY (RecallActionID),
    CONSTRAINT UQ_RecallAction_RecallReference UNIQUE (RecallReference),
    CONSTRAINT CK_RecallAction_Dates CHECK (ClosedDateTime IS NULL OR ClosedDateTime >= StartDateTime),
    CONSTRAINT CK_RecallAction_Status CHECK
    (
        ActionStatus IN (N'Draft', N'Active', N'Closed', N'Cancelled')
        AND NOT (ActionStatus = N'Active' AND ClosedDateTime IS NOT NULL)
        AND NOT (ActionStatus = N'Closed' AND ClosedDateTime IS NULL)
    )
);
GO

-- Each row records a pack named in a recall.
CREATE TABLE dbo.RecallPack
(
    RecallActionID BIGINT NOT NULL,
    PackID         BIGINT NOT NULL,
    CONSTRAINT PK_RecallPack PRIMARY KEY (RecallActionID, PackID),
    CONSTRAINT FK_RecallPack_Action FOREIGN KEY (RecallActionID) REFERENCES dbo.RecallAction(RecallActionID),
    CONSTRAINT FK_RecallPack_Pack FOREIGN KEY (PackID) REFERENCES dbo.Pack(PackID)
);
GO

-- Each row records a pallet named in a recall.
CREATE TABLE dbo.RecallPallet
(
    RecallActionID BIGINT NOT NULL,
    PalletID       BIGINT NOT NULL,
    CONSTRAINT PK_RecallPallet PRIMARY KEY (RecallActionID, PalletID),
    CONSTRAINT FK_RecallPallet_Action FOREIGN KEY (RecallActionID) REFERENCES dbo.RecallAction(RecallActionID),
    CONSTRAINT FK_RecallPallet_Pallet FOREIGN KEY (PalletID) REFERENCES dbo.Pallet(PalletID)
);
GO

/* Foreign-key lookup indexes (SQL Server does not create these automatically). */
CREATE INDEX IX_IngredientLot_SupplierID ON dbo.IngredientLot(SupplierID);
CREATE INDEX IX_IngredientLot_IngredientID ON dbo.IngredientLot(IngredientID);
CREATE INDEX IX_RecipeVersion_RecipeID ON dbo.RecipeVersion(RecipeID);
CREATE INDEX IX_RecipeVersionIngredient_IngredientID ON dbo.RecipeVersionIngredient(IngredientID);
CREATE INDEX IX_IngredientAllergen_AllergenID ON dbo.IngredientAllergen(AllergenID);
CREATE INDEX IX_ProductionBatch_RecipeVersionID ON dbo.ProductionBatch(RecipeVersionID);
CREATE INDEX IX_BatchLotConsumption_BatchID ON dbo.BatchLotConsumption(BatchID);
CREATE INDEX IX_BatchLotConsumption_IngredientLotID ON dbo.BatchLotConsumption(IngredientLotID);
CREATE INDEX IX_ReworkTransfer_SourceBatchID ON dbo.ReworkTransfer(SourceBatchID);
CREATE INDEX IX_ReworkTransfer_DestinationBatchID ON dbo.ReworkTransfer(DestinationBatchID);
CREATE INDEX IX_Shipment_DistributorID ON dbo.Shipment(DistributorID);
CREATE INDEX IX_Pallet_ShipmentID ON dbo.Pallet(ShipmentID);
CREATE INDEX IX_Pack_BatchID ON dbo.Pack(BatchID);
CREATE INDEX IX_Pack_PalletID ON dbo.Pack(PalletID);
CREATE INDEX IX_Delivery_DistributorID ON dbo.Delivery(DistributorID);
CREATE INDEX IX_Delivery_ShopID ON dbo.Delivery(ShopID);
CREATE INDEX IX_QuarantineIngredientLot_LotID ON dbo.QuarantineIngredientLot(IngredientLotID);
CREATE INDEX IX_QuarantineProductionBatch_BatchID ON dbo.QuarantineProductionBatch(BatchID);
CREATE INDEX IX_QuarantinePack_PackID ON dbo.QuarantinePack(PackID);
CREATE INDEX IX_QuarantinePallet_PalletID ON dbo.QuarantinePallet(PalletID);
CREATE INDEX IX_RecallPack_PackID ON dbo.RecallPack(PackID);
CREATE INDEX IX_RecallPallet_PalletID ON dbo.RecallPallet(PalletID);
GO
