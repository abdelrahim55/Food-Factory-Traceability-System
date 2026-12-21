# Operating assumptions

No client interview took place. We used the following questions to decide how the biscuit factory would work. Each answer is a team assumption recorded on 20 December 2026.

| Question | Assumption |
| --- | --- |
| 01 | Each lot has an internal unique ID, an optional supplier lot reference, receipt date and one supplier and ingredient. |
| 02 | Yes. Consumption quantities are recorded for each lot and batch. |
| 03 | Yes. Record positive kilograms and do not exceed usable received quantity. |
| 04 | Create a new version with effective dates and planned ingredient quantities. Keep historical versions. |
| 05 | Exactly one version effective at production start. Actual consumption is separate from planned recipe. |
| 06 | Record source batch, later destination batch, transfer date and kg. Multiple transfers are allowed. |
| 07 | No cycles or self-links. Earlier completed source only. Outgoing rework plus packed mass cannot exceed fresh output plus incoming rework. |
| 08 | Each pack is assigned to one final batch. Earlier batches may contribute via rework. |
| 09 | A pallet can contain packs from multiple batches. Packs may await pallet assignment and pallets may await shipment. |
| 10 | A dispatched shipment has one distributor and one or more pallets. Each pallet is shipped at most once in this scope. |
| 11 | Distributors provide pack-level final shop delivery records with dates. Missing records are explicitly unknown. |
| 12 | Maintain ingredient-allergen associations. Report allergens for each recipe version. |
| 13 | Trace actual ingredients through rework. Independent cross-contact is outside initial scope. |
| 14 | Lots, batches, packs and pallets. Record action dates, reason and optional closure. |
| 15 | Finished packs or pallets may be targeted by multiple dated actions. Retain history and block further dispatch while active. |
| 16 | Conservatively include every downstream batch and pack, recursively, returning distinct identifiers. |
| 17 | Keep version, consumption, transfer, packaging, shipment, delivery and safety action histories. Do not delete referenced genealogy. |
| 18 | Sum incoming transfer kg per destination batch, include zero when relevant. Store date/time consistently and identify events uniquely. |
