# The 18 classes

| Class | One instance | Identifier |
| --- | --- | --- |
| Supplier | A business that can supply ingredient lots to the factory. | SupplierID |
| Ingredient | A type of raw material used in recipes or received into the factory. | IngredientID |
| IngredientLot | A specific received quantity of one ingredient from one supplier, traceable as a single lot. | IngredientLotID |
| Recipe | The named product formulation whose contents may change through controlled versions. | RecipeID |
| RecipeVersion | A dated revision of a recipe, preserving the formulation that was valid for production. | RecipeVersionID |
| RecipeVersionIngredient | An associative class recording one ingredient and its planned quantity in one recipe version. | RecipeVersionID + IngredientID |
| Allergen | A recognized allergen category that may be associated with one or more ingredients. | AllergenID |
| ProductionBatch | A production run that uses one recipe version and combines direct ingredients and possibly incoming rework. | BatchID |
| BatchLotConsumption | An associative event recording the actual quantity consumed from one ingredient lot by one production batch. | ConsumptionID |
| ReworkTransfer | A directed transfer of leftover dough/material from an earlier source batch into a later destination batch. | TransferID |
| Pack | A uniquely identified finished product pack produced by exactly one final production batch. | PackID |
| Pallet | A handling unit grouping packs for storage or shipment. It may contain packs from multiple batches. | PalletID |
| Shipment | A dispatch record grouping pallets sent to one distributor. | ShipmentID |
| Distributor | A business that receives shipments from the factory and records downstream shop deliveries. | DistributorID |
| Shop | A retail shop that receives packs from a distributor. | ShopID |
| Delivery | A pack-level downstream delivery record from a distributor to a shop. | DeliveryID |
| QuarantineAction | A dated safety-control action that places one or more lots, batches, packs or pallets on hold. | QuarantineActionID |
| RecallAction | A dated recall action targeting one or more finished packs or pallets. | RecallActionID |
