# Interview questions

No client interview took place. We used the following questions to decide how the biscuit factory would work. Each answer is a team assumption recorded on 20 December 2026.

## 01  How is a received ingredient lot identified?

Team decision / 20 Dec 2026  
Each lot has an internal unique ID, an optional supplier lot reference, receipt date and one supplier and ingredient.

## 02  Can a lot be split across batches?

Team decision / 20 Dec 2026  
Yes. Consumption quantities are recorded for each lot and batch.

## 03  Can multiple lots be mixed in one batch, and how are quantities measured?

Team decision / 20 Dec 2026  
Yes. Record positive kilograms and do not exceed usable received quantity.

## 04  How are recipe changes managed?

Team decision / 20 Dec 2026  
Create a new version with effective dates and planned ingredient quantities. Keep historical versions.

## 05  Which recipe version applies to a batch?

Team decision / 20 Dec 2026  
Exactly one version effective at production start. Actual consumption is separate from planned recipe.

## 06  How is leftover dough reused?

Team decision / 20 Dec 2026  
Record source batch, later destination batch, transfer date and kg. Multiple transfers are allowed.

## 07  How should rework and production yield be controlled?

Team decision / 20 Dec 2026  
No cycles or self-links. Earlier completed source only. Outgoing rework plus packed mass cannot exceed fresh output plus incoming rework.

## 08  Can a pack contain material from multiple batches?

Team decision / 20 Dec 2026  
Each pack is assigned to one final batch. Earlier batches may contribute via rework.

## 09  Can pallets mix batches or contain unshipped packs?

Team decision / 20 Dec 2026  
A pallet can contain packs from multiple batches. Packs may await pallet assignment and pallets may await shipment.

## 10  How do shipments relate to distributors?

Team decision / 20 Dec 2026  
A dispatched shipment has one distributor and one or more pallets. Each pallet is shipped at most once in this scope.

## 11  How can the factory identify shops?

Team decision / 20 Dec 2026  
Distributors provide pack-level final shop delivery records with dates. Missing records are explicitly unknown.

## 12  How are allergens identified?

Team decision / 20 Dec 2026  
Maintain ingredient-allergen associations. Report allergens for each recipe version.

## 13  What about allergens from rework or cross-contact?

Team decision / 20 Dec 2026  
Trace actual ingredients through rework. Independent cross-contact is outside initial scope.

## 14  What can be quarantined?

Team decision / 20 Dec 2026  
Lots, batches, packs and pallets. Record action dates, reason and optional closure.

## 15  How are recalls recorded?

Team decision / 20 Dec 2026  
Finished packs or pallets may be targeted by multiple dated actions. Retain history and block further dispatch while active.

## 16  How should contaminated material be traced?

Team decision / 20 Dec 2026  
Conservatively include every downstream batch and pack, recursively, returning distinct identifiers.

## 17  What historical records must be retained?

Team decision / 20 Dec 2026  
Keep version, consumption, transfer, packaging, shipment, delivery and safety action histories. Do not delete referenced genealogy.

## 18  How should total rework and dates be reported?

Team decision / 20 Dec 2026  
Sum incoming transfer kg per destination batch, include zero when relevant. Store date/time consistently and identify events uniquely.
