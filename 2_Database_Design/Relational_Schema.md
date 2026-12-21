# Relational schema

PKFK means a column participates in both keys. Each arrow refers to the primary key of the named table. PackID in Delivery is also unique.

## Supply

Supplier (PK SupplierID, SupplierCode, SupplierName, ContactName, Email, Phone, SupplierStatus)

Ingredient (PK IngredientID, IngredientCode, IngredientName, Description, BaseUnit, IsActive)

IngredientLot (PK IngredientLotID, InternalLotCode, SupplierLotReference, FK SupplierID -> Supplier, FK IngredientID -> Ingredient, ReceivedDate, ReceivedQtyKg, UsableQtyKg, ExpiryDate, LotStatus)

## Recipe

Recipe (PK RecipeID, RecipeCode, RecipeName, ProductName, Description, RecipeStatus)

RecipeVersion (PK RecipeVersionID, FK RecipeID -> Recipe, VersionNumber, EffectiveFrom, EffectiveTo, ApprovalStatus)

RecipeVersionIngredient (PKFK RecipeVersionID -> RecipeVersion, PKFK IngredientID -> Ingredient, PlannedQuantity, UnitOfMeasure, PreparationNote)

Allergen (PK AllergenID, AllergenCode, AllergenName, Description)

IngredientAllergen (PKFK IngredientID -> Ingredient, PKFK AllergenID -> Allergen)

## Production

ProductionBatch (PK BatchID, BatchCode, FK RecipeVersionID -> RecipeVersion, ProductionStartDateTime, CompletionDateTime, ActualOutputQtyKg, BatchStatus)

BatchLotConsumption (PK ConsumptionID, FK BatchID -> ProductionBatch, FK IngredientLotID -> IngredientLot, ActualConsumedQtyKg, ConsumedAtDateTime, OperatorReference)

ReworkTransfer (PK TransferID, FK SourceBatchID -> ProductionBatch, FK DestinationBatchID -> ProductionBatch, TransferDateTime, TransferQtyKg, Reason)

## Packaging / Logistics

Distributor (PK DistributorID, DistributorCode, DistributorName, ContactName, Email, Phone, DistributorStatus)

Shipment (PK ShipmentID, ShipmentReference, FK DistributorID -> Distributor, DispatchDateTime, ShipmentStatus)

Pallet (PK PalletID, PalletCode, FK ShipmentID -> Shipment, CreatedAtDateTime, PalletStatus)

Pack (PK PackID, PackCode, FK BatchID -> ProductionBatch, FK PalletID -> Pallet, PackingDateTime, NetMassKg, PackStatus)

Shop (PK ShopID, ShopCode, ShopName, Address, ShopStatus)

Delivery (PK DeliveryID, FK PackID -> Pack, FK DistributorID -> Distributor, FK ShopID -> Shop, DeliveryDateTime, DeliveryReference)

## Safety

QuarantineAction (PK QuarantineActionID, ActionReference, Reason, StartDateTime, ClosedDateTime, ActionStatus)

QuarantineIngredientLot (PKFK QuarantineActionID -> QuarantineAction, PKFK IngredientLotID -> IngredientLot)

QuarantineProductionBatch (PKFK QuarantineActionID -> QuarantineAction, PKFK BatchID -> ProductionBatch)

QuarantinePack (PKFK QuarantineActionID -> QuarantineAction, PKFK PackID -> Pack)

QuarantinePallet (PKFK QuarantineActionID -> QuarantineAction, PKFK PalletID -> Pallet)

RecallAction (PK RecallActionID, RecallReference, Reason, StartDateTime, ClosedDateTime, ActionStatus)

RecallPack (PKFK RecallActionID -> RecallAction, PKFK PackID -> Pack)

RecallPallet (PKFK RecallActionID -> RecallAction, PKFK PalletID -> Pallet)
