# Relationships

Counts include setup records. An approved version needs at least one line. Dispatch requires at least one nonempty pallet and no empty pallets. Each active action needs at least one target across its permitted types.

| ID | Sentence A to B | Sentence B to A | B per A / A per B |
| --- | --- | --- | --- |
| R01 | Each Supplier may supply one or more IngredientLot instances. | Each IngredientLot must come from exactly one Supplier instance. | 0..* / 1 |
| R02 | Each Ingredient may describe one or more IngredientLot instances. | Each IngredientLot must identify exactly one Ingredient instance. | 0..* / 1 |
| R03 | Each IngredientLot may appear in one or more BatchLotConsumption instances. | Each BatchLotConsumption must draw from exactly one IngredientLot instance. | 0..* / 1 |
| R04 | Each ProductionBatch may record one or more BatchLotConsumption instances. | Each BatchLotConsumption must belong to exactly one ProductionBatch instance. | 0..* / 1 |
| R05 | Each Recipe may have one or more RecipeVersion instances. | Each RecipeVersion must revise exactly one Recipe instance. | 0..* / 1 |
| R06 | Each RecipeVersion may contain one or more RecipeVersionIngredient instances. | Each RecipeVersionIngredient must belong to exactly one RecipeVersion instance. | 0..* / 1 |
| R07 | Each Ingredient may appear in one or more RecipeVersionIngredient instances. | Each RecipeVersionIngredient must specify exactly one Ingredient instance. | 0..* / 1 |
| R08 | Each ProductionBatch must use exactly one RecipeVersion instance. | Each RecipeVersion may govern one or more ProductionBatch instances. | 1 / 0..* |
| R09 | Each Ingredient may carry one or more Allergen instances. | Each Allergen may occur in one or more Ingredient instances. | 0..* / 0..* |
| R10 | Each ProductionBatch may produce one or more Pack instances. | Each Pack must come from exactly one ProductionBatch instance. | 0..* / 1 |
| R11 | Each Pack may sit on at most one Pallet instance. | Each Pallet may carry one or more Pack instances. | 0..1 / 0..* |
| R12 | Each Pallet may travel in at most one Shipment instance. | Each Shipment may carry one or more Pallet instances. | 0..1 / 0..* |
| R13 | Each Shipment must go to exactly one Distributor instance. | Each Distributor may receive one or more Shipment instances. | 1 / 0..* |
| R14 | Each Distributor may record one or more Delivery instances. | Each Delivery must name exactly one Distributor instance. | 0..* / 1 |
| R15 | Each Pack may have at most one Delivery instance. | Each Delivery must record exactly one Pack instance. | 0..1 / 1 |
| R16 | Each Shop may receive one or more Delivery instances. | Each Delivery must name exactly one Shop instance. | 0..* / 1 |
| R17 | Each ProductionBatch may supply dough through one or more ReworkTransfer instances. | Each transfer must have exactly one source ProductionBatch. | 0..* / 1 |
| R18 | Each ProductionBatch may receive dough through one or more ReworkTransfer instances. | Each transfer must have exactly one destination ProductionBatch. | 0..* / 1 |
| R19 | Each QuarantineAction may hold one or more IngredientLot instances. | Each IngredientLot may be held by one or more QuarantineAction instances. | 0..* / 0..* |
| R20 | Each QuarantineAction may hold one or more ProductionBatch instances. | Each ProductionBatch may be held by one or more QuarantineAction instances. | 0..* / 0..* |
| R21 | Each QuarantineAction may hold one or more Pack instances. | Each Pack may be held by one or more QuarantineAction instances. | 0..* / 0..* |
| R22 | Each QuarantineAction may hold one or more Pallet instances. | Each Pallet may be held by one or more QuarantineAction instances. | 0..* / 0..* |
| R23 | Each RecallAction may recall one or more Pack instances. | Each Pack may be recalled by one or more RecallAction instances. | 0..* / 0..* |
| R24 | Each RecallAction may recall one or more Pallet instances. | Each Pallet may be recalled by one or more RecallAction instances. | 0..* / 0..* |
