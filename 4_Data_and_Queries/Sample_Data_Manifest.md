# Biscuit line sample

Fictional names and transactions, December 2026. The last shipment date is a scheduled time. Factory codes use two digits. The first 15 validation checks require 15 or more rows in each main table. See RUN_LOG.txt for measured counts after execution.

| Case | Rows and meaning | Check in SQL |
| --- | --- | --- |
| Mixed pallet | P01 carries K01, K02 and K03 from B01 to B03 among others | 06 V16 / Q01 |
| Two pallets | SH01 takes P01 and P02 | 06 V17 / Q05 |
| Split and mix | L01 feeds B01 through B04. B01 also takes L02 and L03 | 06 V18 / Q02 |
| Diamond and chain | B01 to B02 and B03, B02 to B03, both to B04, then B05 and B06. L01 reaches B06 indirectly | 06 V19 / Q01 / Q04 |
| Milk added | R01 v1 through Dec 4, v2 on Dec 5, v3 from Dec 6. B01, B05 and B06 use these periods | 06 V20 / Q03 |
| Waiting stock | K24 loose, P17 unassigned, P16 on planned SH15 | 06 V21 / Q01 |
| Shop coverage | K01 to S01, K04 dispatched without a receipt | 06 V22 / Q05 |
| Allergen overlap | Milk chocolate has milk and soy. Wheat and barley share gluten | 06 V23 / Q03 |
| Quarantine history | Q1 holds L15, B18, K23 and P17. Q2 closed | 06 V24 / Q07 |
| Recall history | R1 covers K04 and P16. R2 closed | 06 V25 / Q06 |
| Missing external code | L15 still has a unique factory code | 06 V26 / lot check |
| Scale deviation | B12 uses 0.620 kg sugar against 0.500 kg. Other lines within 0.005 kg | 06 V27 / Q08 |

V28 to V32 check time and yield. Lot receipt is 24 November and expiry is 31 December. Each run contributes 2.200 kg of fresh output. Direct inputs minus that output represent baking loss (at least 0.190 kg). Each run packs two 1 kg catering packs. Residual mass remains unpacked after transfers. Transfer times record release into chilled storage. The fixture does not model storage conditions or establish food safety limits.
