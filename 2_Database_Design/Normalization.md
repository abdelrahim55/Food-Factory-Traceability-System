# Normalization

Our target is 3NF. A non-key attribute should describe the key, the whole key and no other descriptive attribute. The unique PackID on Delivery is an alternate key. Its distributor is also recoverable through Pallet and Shipment. This is deliberate redundancy across relations, even though PackID is a candidate key within Delivery. We pay for that choice with a trigger check and immutable dispatched routes.

## A   /   Mixer issue sheet

UNF  A run header holds BatchCode, start and version. Its repeating slips contain IssueNo, lot code, ingredient name, supplier name, time and kg. B01 has three slips.

1NF  Write one row per (BatchCode, IssueNo), where IssueNo is local to that sheet. All cells now have one value. The run start still repeats on every slip.

2NF  BatchCode alone determines start and version. Move them to ProductionBatch. Keep Issue(BatchCode, IssueNo, LotCode, time, kg, ingredient and supplier details). The pair identifies the issue even if the operator draws the same lot twice.

3NF  LotCode determines IngredientID and SupplierID. Each ID determines its own name. Move those facts into IngredientLot, Ingredient and Supplier. BatchLotConsumption uses ConsumptionID as its event key and two foreign keys. The local slip number is a paper convention. Joining the keys recovers each issue and its origin.

## B   /   Recipe specification

UNF  A recipe card contains RecipeCode, name, product and several versions. Each version has dates and a list of ingredients, kg and preparation notes.

1NF  Use one row per (RecipeCode, VersionNumber, IngredientID). A planned amount belongs to the complete key. The name, dates and material description repeat.

2NF  RecipeCode determines product and recipe name. The first two key parts determine version dates and approval. IngredientID determines the material description. Separate Recipe, RecipeVersion and Ingredient. Leave only quantity and line notes with the full key.

3NF  If the material record also contains allergen codes and names, each code determines its name. Use Allergen and IngredientAllergen for that independent many-to-many fact. Reference RecipeVersionID and IngredientID in RecipeVersionIngredient. The unique recipe and number pair preserves the original revision identity. Joining through the version reconstructs the card without repeating recipe names.
