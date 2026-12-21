# Factory rules

## Approved mass rule for this project

ActualOutputQtyKg measures fresh output and excludes incoming rework. Available mass equals fresh output plus incoming transfers. Packed net mass plus outgoing transfers must stay within that limit. The procedure checks the old and new batch keys on each write. The sample audit separately checks fresh inputs against baking loss.

B02 takes 2.405 kg of ingredients. Baking removes 0.205 kg, leaving 2.200 kg. B01 contributes 0.050 kg, so 2.250 kg is available. K02 and K22 use 2.000 kg and two transfers use 0.100 kg. The 0.150 kg remainder stays unpacked.

## Timing and control

Receive a lot before use and consume it before expiry. Sum issues across batches against usable kg. Use one approved version at the start of each run. EffectiveFrom is inclusive and EffectiveTo exclusive. A used formulation can close once without excluding an existing start. Freeze its ingredient lines.

A source must finish before transfer and the destination starts afterwards. Pack after completion and assemble pallets before dispatch. A planned shipment uses its scheduled time. The sample audit tests chronology. Several of these checks, including receipt and expiry at consumption, are data audits rather than write constraints.

Activate a hold or recall only after recording at least one typed target. Keep links for audit after closure. Block dispatch of empty loads, affected descendants and held or recalled stock. Accept one final shop receipt per pack, from its shipment distributor after dispatch. Missing receipts leave the shop unknown.
