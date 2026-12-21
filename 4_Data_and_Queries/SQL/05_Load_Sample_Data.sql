-- 05_Load_Sample_Data.sql | Food factory | Use RUN_ALL.ps1 with a fresh database.
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;
-- Numeric keys below refer to this fresh fixture only.
IF EXISTS (SELECT 1 FROM sys.identity_columns WHERE last_value IS NOT NULL)
 OR EXISTS (SELECT 1 FROM sys.partitions WHERE object_id IN (SELECT object_id FROM sys.tables) AND index_id<=1 AND rows>0)
 THROW 52000,'Use a fresh schema.',1;

-- Missing external code - keep supplier details even when a label is missing.
INSERT dbo.Supplier (SupplierCode,SupplierName) VALUES
    (N'SUP-001', N'Delta Stone Mills'),
    (N'SUP-002', N'Borg El Arab Sugars'),
    (N'SUP-003', N'Nubia Oil Press'),
    (N'SUP-004', N'Rosetta Dairy'),
    (N'SUP-005', N'Sinai Cocoa Traders'),
    (N'SUP-006', N'Fayoum Grain House'),
    (N'SUP-007', N'Banha Sesame Works'),
    (N'SUP-008', N'Aswan Date Farms'),
    (N'SUP-009', N'Damietta Nuts'),
    (N'SUP-010', N'Mansoura Malt'),
    (N'SUP-011', N'Nile Citrus Cooperative'),
    (N'SUP-012', N'Giza Spice Market'),
    (N'SUP-013', N'Siwa Palm Foods'),
    (N'SUP-014', N'Tanta Oat Mill'),
    (N'SUP-015', N'Maryout Seed Co');

-- Allergen overlap - include milk chocolate, wheat and barley.
INSERT dbo.Ingredient (IngredientCode,IngredientName) VALUES
    (N'ING-001', N'Wheat Flour'),
    (N'ING-002', N'Cane Sugar'),
    (N'ING-003', N'Sunflower Oil'),
    (N'ING-004', N'Milk Chocolate'),
    (N'ING-005', N'Dark Cocoa'),
    (N'ING-006', N'Barley Flour'),
    (N'ING-007', N'Sesame Seeds'),
    (N'ING-008', N'Date Paste'),
    (N'ING-009', N'Almond Meal'),
    (N'ING-010', N'Malted Barley'),
    (N'ING-011', N'Orange Zest'),
    (N'ING-012', N'Cinnamon'),
    (N'ING-013', N'Palm Sugar'),
    (N'ING-014', N'Rolled Oats'),
    (N'ING-015', N'Pumpkin Seeds');

-- Shop coverage - record the carrier even if a shop receipt is missing.
INSERT dbo.Distributor (DistributorCode,DistributorName) VALUES
    (N'DIS-001', N'Delta Pantry'),
    (N'DIS-002', N'Cairo Provisions'),
    (N'DIS-003', N'Harbour Foods'),
    (N'DIS-004', N'East Nile Distribution'),
    (N'DIS-005', N'Mokattam Supply'),
    (N'DIS-006', N'El Raml Wholesale'),
    (N'DIS-007', N'Ahram Trading'),
    (N'DIS-008', N'Alex Food Link'),
    (N'DIS-009', N'Canal Markets'),
    (N'DIS-010', N'Gezira Stores'),
    (N'DIS-011', N'Corniche Supply'),
    (N'DIS-012', N'Heliopolis Foods'),
    (N'DIS-013', N'Cedar Distribution'),
    (N'DIS-014', N'West Delta Goods'),
    (N'DIS-015', N'Nasr City Logistics');

-- Missing external code - L15 has a factory code but no supplier reference.
INSERT dbo.IngredientLot (InternalLotCode,SupplierLotReference,SupplierID,IngredientID,ReceivedDate,ReceivedQtyKg,UsableQtyKg,ExpiryDate,LotStatus) VALUES
    (N'L01', N'EG-2611-01', 1, 1, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L02', N'EG-2611-02', 2, 2, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L03', N'EG-2611-03', 3, 3, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L04', N'EG-2611-04', 4, 4, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L05', N'EG-2611-05', 5, 5, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L06', N'EG-2611-06', 6, 6, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L07', N'EG-2611-07', 7, 7, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L08', N'EG-2611-08', 8, 8, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L09', N'EG-2611-09', 9, 9, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L10', N'EG-2611-10', 10, 10, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L11', N'EG-2611-11', 11, 11, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L12', N'EG-2611-12', 12, 12, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L13', N'EG-2611-13', 13, 13, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L14', N'EG-2611-14', 14, 14, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L15', NULL, 15, 15, N'20261124', 40, 39, N'20261231', N'Available'),
    (N'L16', N'EG-2611-16', 1, 1, N'20261124', 40, 39, N'20261231', N'Available');

-- Milk added - R01 is the recipe that changes.
INSERT dbo.Recipe (RecipeCode,RecipeName,ProductName) VALUES
    (N'R01', N'Nile tea biscuit', N'Nile tea rounds'),
    (N'R02', N'Cocoa biscuit', N'Cocoa rounds'),
    (N'R03', N'Barley biscuit', N'Barley rounds'),
    (N'R04', N'Sesame biscuit', N'Sesame rounds'),
    (N'R05', N'Date biscuit', N'Date rounds'),
    (N'R06', N'Almond biscuit', N'Almond rounds'),
    (N'R07', N'Malt biscuit', N'Malt rounds'),
    (N'R08', N'Orange biscuit', N'Orange rounds'),
    (N'R09', N'Cinnamon biscuit', N'Cinnamon rounds'),
    (N'R10', N'Palm biscuit', N'Palm rounds'),
    (N'R11', N'Oat biscuit', N'Oat rounds'),
    (N'R12', N'Pumpkin biscuit', N'Pumpkin rounds'),
    (N'R13', N'Chocolate biscuit', N'Chocolate rounds'),
    (N'R14', N'Cocoa crisp biscuit', N'Cocoa crisp rounds'),
    (N'R15', N'Sesame snap biscuit', N'Sesame snap rounds');

-- Milk added - switch versions on 5 and 6 December.
INSERT dbo.RecipeVersion (RecipeID,VersionNumber,EffectiveFrom,EffectiveTo) VALUES
    (1, 1, N'20261101', N'20261205'),
    (1, 2, N'20261205', N'20261206'),
    (1, 3, N'20261206', NULL),
    (2, 1, N'20261101', NULL),
    (3, 1, N'20261101', NULL),
    (4, 1, N'20261101', NULL),
    (5, 1, N'20261101', NULL),
    (6, 1, N'20261101', NULL),
    (7, 1, N'20261101', NULL),
    (8, 1, N'20261101', NULL),
    (9, 1, N'20261101', NULL),
    (10, 1, N'20261101', NULL),
    (11, 1, N'20261101', NULL),
    (12, 1, N'20261101', NULL),
    (13, 1, N'20261101', NULL),
    (14, 1, N'20261101', NULL),
    (15, 1, N'20261101', NULL);

-- Milk added - versions 2 and 3 include milk chocolate.
INSERT dbo.RecipeVersionIngredient (RecipeVersionID,IngredientID,PlannedQuantity) VALUES
    (1, 1, 1.5),
    (1, 2, 0.5),
    (1, 3, 0.4),
    (2, 1, 1.5),
    (2, 2, 0.5),
    (2, 3, 0.4),
    (2, 4, 0.1),
    (3, 1, 1.5),
    (3, 2, 0.5),
    (3, 3, 0.4),
    (3, 4, 0.15),
    (4, 1, 1.5),
    (4, 2, 0.5),
    (4, 3, 0.4),
    (4, 5, 0.1),
    (5, 1, 1.5),
    (5, 2, 0.5),
    (5, 3, 0.4),
    (5, 6, 0.1),
    (6, 1, 1.5),
    (6, 2, 0.5),
    (6, 3, 0.4),
    (6, 7, 0.1),
    (7, 1, 1.5),
    (7, 2, 0.5),
    (7, 3, 0.4),
    (7, 8, 0.1),
    (8, 1, 1.5),
    (8, 2, 0.5),
    (8, 3, 0.4),
    (8, 9, 0.1),
    (9, 1, 1.5),
    (9, 2, 0.5),
    (9, 3, 0.4),
    (9, 10, 0.1),
    (10, 1, 1.5),
    (10, 2, 0.5),
    (10, 3, 0.4),
    (10, 11, 0.1),
    (11, 1, 1.5),
    (11, 2, 0.5),
    (11, 3, 0.4),
    (11, 12, 0.1),
    (12, 1, 1.5),
    (12, 2, 0.5),
    (12, 3, 0.4),
    (12, 13, 0.1),
    (13, 1, 1.5),
    (13, 2, 0.5),
    (13, 3, 0.4),
    (13, 14, 0.1),
    (14, 1, 1.5),
    (14, 2, 0.5),
    (14, 3, 0.4),
    (14, 15, 0.1),
    (15, 1, 1.5),
    (15, 2, 0.5),
    (15, 3, 0.4),
    (15, 4, 0.1),
    (16, 1, 1.5),
    (16, 2, 0.5),
    (16, 3, 0.4),
    (16, 5, 0.1),
    (17, 1, 1.5),
    (17, 2, 0.5),
    (17, 3, 0.4),
    (17, 7, 0.1);
-- Milk added - approve versions after their ingredient lists are ready.
UPDATE dbo.RecipeVersion SET ApprovalStatus='Approved';
-- Milk added - make the recipes available to production.
UPDATE dbo.Recipe SET RecipeStatus='Active';

-- Allergen overlap - track milk, soy and gluten separately.
INSERT dbo.Allergen (AllergenCode,AllergenName) VALUES
    (1, N'Gluten'),
    (2, N'Milk'),
    (3, N'Soy'),
    (4, N'Sesame'),
    (5, N'Almond');

-- Allergen overlap - chocolate has two allergens and two grains share gluten.
INSERT dbo.IngredientAllergen (IngredientID,AllergenID) VALUES
    (1, 1),
    (6, 1),
    (10, 1),
    (4, 2),
    (4, 3),
    (7, 4),
    (9, 5);

-- Milk added - B01, B05 and B06 use different versions of R01.
INSERT dbo.ProductionBatch (BatchCode,RecipeVersionID,ProductionStartDateTime,CompletionDateTime,ActualOutputQtyKg,BatchStatus) VALUES
    (N'B01', 1, N'2026-12-01T07:00:00', N'2026-12-01T10:00:00', 2.2, N'Completed'),
    (N'B02', 1, N'2026-12-02T07:00:00', N'2026-12-02T10:00:00', 2.2, N'Completed'),
    (N'B03', 1, N'2026-12-03T07:00:00', N'2026-12-03T10:00:00', 2.2, N'Completed'),
    (N'B04', 1, N'2026-12-04T07:00:00', N'2026-12-04T10:00:00', 2.2, N'Completed'),
    (N'B05', 2, N'2026-12-05T07:00:00', N'2026-12-05T10:00:00', 2.2, N'Completed'),
    (N'B06', 3, N'2026-12-06T07:00:00', N'2026-12-06T10:00:00', 2.2, N'Completed'),
    (N'B07', 4, N'2026-12-07T07:00:00', N'2026-12-07T10:00:00', 2.2, N'Completed'),
    (N'B08', 5, N'2026-12-08T07:00:00', N'2026-12-08T10:00:00', 2.2, N'Completed'),
    (N'B09', 6, N'2026-12-09T07:00:00', N'2026-12-09T10:00:00', 2.2, N'Completed'),
    (N'B10', 7, N'2026-12-10T07:00:00', N'2026-12-10T10:00:00', 2.2, N'Completed'),
    (N'B11', 8, N'2026-12-11T07:00:00', N'2026-12-11T10:00:00', 2.2, N'Completed'),
    (N'B12', 9, N'2026-12-12T07:00:00', N'2026-12-12T10:00:00', 2.2, N'Completed'),
    (N'B13', 10, N'2026-12-13T07:00:00', N'2026-12-13T10:00:00', 2.2, N'Completed'),
    (N'B14', 11, N'2026-12-14T07:00:00', N'2026-12-14T10:00:00', 2.2, N'Completed'),
    (N'B15', 12, N'2026-12-15T07:00:00', N'2026-12-15T10:00:00', 2.2, N'Completed'),
    (N'B16', 13, N'2026-12-16T07:00:00', N'2026-12-16T10:00:00', 2.2, N'Completed'),
    (N'B17', 14, N'2026-12-17T07:00:00', N'2026-12-17T10:00:00', 2.2, N'Completed'),
    (N'B18', 15, N'2026-12-18T07:00:00', N'2026-12-18T10:00:00', 2.2, N'Completed'),
    (N'B19', 16, N'2026-12-19T07:00:00', N'2026-12-19T10:00:00', 2.2, N'Completed'),
    (N'B20', 17, N'2026-12-20T07:00:00', N'2026-12-20T10:00:00', 2.2, N'Completed');

-- Split and mix - L01 feeds four batches and B01 uses several lots.
-- Scale deviation - B12 uses 0.620 kg of sugar instead of 0.500 kg.
INSERT dbo.BatchLotConsumption (BatchID,IngredientLotID,ActualConsumedQtyKg,ConsumedAtDateTime) VALUES
    (1, 1, 1.5, N'2026-12-01T08:00:00'),
    (1, 2, 0.495, N'2026-12-01T08:00:00'),
    (1, 3, 0.4, N'2026-12-01T08:00:00'),
    (2, 1, 1.5, N'2026-12-02T08:00:00'),
    (2, 2, 0.505, N'2026-12-02T08:00:00'),
    (2, 3, 0.4, N'2026-12-02T08:00:00'),
    (3, 1, 1.5, N'2026-12-03T08:00:00'),
    (3, 2, 0.495, N'2026-12-03T08:00:00'),
    (3, 3, 0.4, N'2026-12-03T08:00:00'),
    (4, 1, 1.5, N'2026-12-04T08:00:00'),
    (4, 2, 0.505, N'2026-12-04T08:00:00'),
    (4, 3, 0.4, N'2026-12-04T08:00:00'),
    (5, 16, 1.5, N'2026-12-05T08:00:00'),
    (5, 2, 0.495, N'2026-12-05T08:00:00'),
    (5, 3, 0.4, N'2026-12-05T08:00:00'),
    (5, 4, 0.1, N'2026-12-05T08:00:00'),
    (6, 16, 1.5, N'2026-12-06T08:00:00'),
    (6, 2, 0.505, N'2026-12-06T08:00:00'),
    (6, 3, 0.4, N'2026-12-06T08:00:00'),
    (6, 4, 0.15, N'2026-12-06T08:00:00'),
    (7, 16, 1.5, N'2026-12-07T08:00:00'),
    (7, 2, 0.495, N'2026-12-07T08:00:00'),
    (7, 3, 0.4, N'2026-12-07T08:00:00'),
    (7, 5, 0.1, N'2026-12-07T08:00:00'),
    (8, 16, 1.5, N'2026-12-08T08:00:00'),
    (8, 2, 0.505, N'2026-12-08T08:00:00'),
    (8, 3, 0.4, N'2026-12-08T08:00:00'),
    (8, 6, 0.1, N'2026-12-08T08:00:00'),
    (9, 16, 1.5, N'2026-12-09T08:00:00'),
    (9, 2, 0.495, N'2026-12-09T08:00:00'),
    (9, 3, 0.4, N'2026-12-09T08:00:00'),
    (9, 7, 0.1, N'2026-12-09T08:00:00'),
    (10, 16, 1.5, N'2026-12-10T08:00:00'),
    (10, 2, 0.505, N'2026-12-10T08:00:00'),
    (10, 3, 0.4, N'2026-12-10T08:00:00'),
    (10, 8, 0.1, N'2026-12-10T08:00:00'),
    (11, 16, 1.5, N'2026-12-11T08:00:00'),
    (11, 2, 0.495, N'2026-12-11T08:00:00'),
    (11, 3, 0.4, N'2026-12-11T08:00:00'),
    (11, 9, 0.1, N'2026-12-11T08:00:00'),
    (12, 16, 1.5, N'2026-12-12T08:00:00'),
    (12, 2, 0.62, N'2026-12-12T08:00:00'),
    (12, 3, 0.4, N'2026-12-12T08:00:00'),
    (12, 10, 0.1, N'2026-12-12T08:00:00'),
    (13, 16, 1.5, N'2026-12-13T08:00:00'),
    (13, 2, 0.495, N'2026-12-13T08:00:00'),
    (13, 3, 0.4, N'2026-12-13T08:00:00'),
    (13, 11, 0.1, N'2026-12-13T08:00:00'),
    (14, 16, 1.5, N'2026-12-14T08:00:00'),
    (14, 2, 0.505, N'2026-12-14T08:00:00'),
    (14, 3, 0.4, N'2026-12-14T08:00:00'),
    (14, 12, 0.1, N'2026-12-14T08:00:00'),
    (15, 16, 1.5, N'2026-12-15T08:00:00'),
    (15, 2, 0.495, N'2026-12-15T08:00:00'),
    (15, 3, 0.4, N'2026-12-15T08:00:00'),
    (15, 13, 0.1, N'2026-12-15T08:00:00'),
    (16, 16, 1.5, N'2026-12-16T08:00:00'),
    (16, 2, 0.505, N'2026-12-16T08:00:00'),
    (16, 3, 0.4, N'2026-12-16T08:00:00'),
    (16, 14, 0.1, N'2026-12-16T08:00:00'),
    (17, 16, 1.5, N'2026-12-17T08:00:00'),
    (17, 2, 0.495, N'2026-12-17T08:00:00'),
    (17, 3, 0.4, N'2026-12-17T08:00:00'),
    (17, 15, 0.1, N'2026-12-17T08:00:00'),
    (18, 16, 1.5, N'2026-12-18T08:00:00'),
    (18, 2, 0.505, N'2026-12-18T08:00:00'),
    (18, 3, 0.4, N'2026-12-18T08:00:00'),
    (18, 4, 0.1, N'2026-12-18T08:00:00'),
    (19, 16, 1.5, N'2026-12-19T08:00:00'),
    (19, 2, 0.495, N'2026-12-19T08:00:00'),
    (19, 3, 0.4, N'2026-12-19T08:00:00'),
    (19, 5, 0.1, N'2026-12-19T08:00:00'),
    (20, 16, 1.5, N'2026-12-20T08:00:00'),
    (20, 2, 0.505, N'2026-12-20T08:00:00'),
    (20, 3, 0.4, N'2026-12-20T08:00:00'),
    (20, 7, 0.1, N'2026-12-20T08:00:00');

-- Waiting stock - create SH15 for a later dispatch.
INSERT dbo.Shipment (ShipmentReference,DistributorID,DispatchDateTime) VALUES
    (N'SH01', 1, N'2026-12-21T08:00:00'),
    (N'SH02', 2, N'2026-12-21T08:00:00'),
    (N'SH03', 3, N'2026-12-21T08:00:00'),
    (N'SH04', 4, N'2026-12-21T08:00:00'),
    (N'SH05', 5, N'2026-12-21T08:00:00'),
    (N'SH06', 6, N'2026-12-21T08:00:00'),
    (N'SH07', 7, N'2026-12-21T08:00:00'),
    (N'SH08', 8, N'2026-12-21T08:00:00'),
    (N'SH09', 9, N'2026-12-21T08:00:00'),
    (N'SH10', 10, N'2026-12-21T08:00:00'),
    (N'SH11', 11, N'2026-12-21T08:00:00'),
    (N'SH12', 12, N'2026-12-21T08:00:00'),
    (N'SH13', 13, N'2026-12-21T08:00:00'),
    (N'SH14', 14, N'2026-12-21T08:00:00'),
    (N'SH15', 15, N'2026-12-24T08:00:00');

-- Two pallets - SH01 takes P01 and P02. Waiting stock leaves P17 unassigned.
INSERT dbo.Pallet (PalletCode,ShipmentID,CreatedAtDateTime,PalletStatus) VALUES
    (N'P01', 1, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P02', 1, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P03', 2, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P04', 3, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P05', 4, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P06', 5, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P07', 6, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P08', 7, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P09', 8, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P10', 9, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P11', 10, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P12', 11, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P13', 12, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P14', 13, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P15', 14, N'2026-12-20T16:00:00', N'Dispatched'),
    (N'P16', 15, N'2026-12-20T16:00:00', N'Ready'),
    (N'P17', NULL, N'2026-12-20T16:00:00', N'Ready');

-- Mixed pallet - P01 combines batches. Waiting stock includes loose pack K24.
INSERT dbo.Pack (PackCode,BatchID,PalletID,PackingDateTime,NetMassKg,PackStatus) VALUES
    (N'K01', 1, 1, N'2026-12-01T12:00:00', 1, N'Delivered'),
    (N'K02', 2, 1, N'2026-12-02T12:00:00', 1, N'Delivered'),
    (N'K03', 3, 1, N'2026-12-03T12:00:00', 1, N'Delivered'),
    (N'K04', 4, 2, N'2026-12-04T12:00:00', 1, N'Dispatched'),
    (N'K05', 5, 5, N'2026-12-05T12:00:00', 1, N'Delivered'),
    (N'K06', 6, 6, N'2026-12-06T12:00:00', 1, N'Delivered'),
    (N'K07', 7, 7, N'2026-12-07T12:00:00', 1, N'Delivered'),
    (N'K08', 8, 8, N'2026-12-08T12:00:00', 1, N'Delivered'),
    (N'K09', 9, 9, N'2026-12-09T12:00:00', 1, N'Delivered'),
    (N'K10', 10, 10, N'2026-12-10T12:00:00', 1, N'Delivered'),
    (N'K11', 11, 11, N'2026-12-11T12:00:00', 1, N'Delivered'),
    (N'K12', 12, 12, N'2026-12-12T12:00:00', 1, N'Delivered'),
    (N'K13', 13, 13, N'2026-12-13T12:00:00', 1, N'Delivered'),
    (N'K14', 14, 14, N'2026-12-14T12:00:00', 1, N'Delivered'),
    (N'K15', 15, 15, N'2026-12-15T12:00:00', 1, N'Delivered'),
    (N'K16', 16, 1, N'2026-12-16T12:00:00', 1, N'Delivered'),
    (N'K17', 17, 2, N'2026-12-17T12:00:00', 1, N'Delivered'),
    (N'K18', 18, 3, N'2026-12-18T12:00:00', 1, N'Delivered'),
    (N'K19', 19, 4, N'2026-12-19T12:00:00', 1, N'Delivered'),
    (N'K20', 20, 5, N'2026-12-20T12:00:00', 1, N'Delivered'),
    (N'K21', 1, 3, N'2026-12-01T12:00:00', 1, N'Dispatched'),
    (N'K22', 2, 16, N'2026-12-02T12:00:00', 1, N'Available'),
    (N'K23', 3, 17, N'2026-12-03T12:00:00', 1, N'Available'),
    (N'K24', 4, NULL, N'2026-12-04T12:00:00', 1, N'Available'),
    (N'K25', 5, 10, N'2026-12-05T12:00:00', 1, N'Dispatched'),
    (N'K26', 6, 11, N'2026-12-06T12:00:00', 1, N'Dispatched'),
    (N'K27', 7, 12, N'2026-12-07T12:00:00', 1, N'Dispatched'),
    (N'K28', 8, 13, N'2026-12-08T12:00:00', 1, N'Dispatched'),
    (N'K29', 9, 14, N'2026-12-09T12:00:00', 1, N'Dispatched'),
    (N'K30', 10, 15, N'2026-12-10T12:00:00', 1, N'Dispatched'),
    (N'K31', 11, 1, N'2026-12-11T12:00:00', 1, N'Dispatched'),
    (N'K32', 12, 2, N'2026-12-12T12:00:00', 1, N'Dispatched'),
    (N'K33', 13, 3, N'2026-12-13T12:00:00', 1, N'Dispatched'),
    (N'K34', 14, 4, N'2026-12-14T12:00:00', 1, N'Dispatched'),
    (N'K35', 15, 5, N'2026-12-15T12:00:00', 1, N'Dispatched'),
    (N'K36', 16, 6, N'2026-12-16T12:00:00', 1, N'Dispatched'),
    (N'K37', 17, 7, N'2026-12-17T12:00:00', 1, N'Dispatched'),
    (N'K38', 18, 8, N'2026-12-18T12:00:00', 1, N'Dispatched'),
    (N'K39', 19, 9, N'2026-12-19T12:00:00', 1, N'Dispatched'),
    (N'K40', 20, 10, N'2026-12-20T12:00:00', 1, N'Dispatched');

-- Diamond and chain - paths meet at B04 and continue to B05 and B06.
INSERT dbo.ReworkTransfer (SourceBatchID,DestinationBatchID,TransferDateTime,TransferQtyKg,Reason) VALUES
    (1, 2, N'2026-12-01T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (1, 3, N'2026-12-01T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (2, 3, N'2026-12-02T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (2, 4, N'2026-12-02T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (3, 4, N'2026-12-03T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (4, 5, N'2026-12-04T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (5, 6, N'2026-12-05T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (7, 8, N'2026-12-07T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (8, 9, N'2026-12-08T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (9, 10, N'2026-12-09T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (10, 11, N'2026-12-10T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (11, 12, N'2026-12-11T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (12, 13, N'2026-12-12T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (13, 14, N'2026-12-13T11:00:00', 0.05, N'Chilled trim from biscuit line'),
    (14, 15, N'2026-12-14T11:00:00', 0.05, N'Chilled trim from biscuit line');
-- Waiting stock - leave SH15 planned with P16 on it.
UPDATE dbo.Shipment SET ShipmentStatus='Dispatched' WHERE ShipmentID<15;

-- Shop coverage - S01 can record a receipt.
INSERT dbo.Shop (ShopCode,ShopName,Address) VALUES
    (N'S01', N'Jasmine Market', N'11 Talaat Harb St, Cairo'),
    (N'S02', N'Palm Market', N'12 Qasr El Nil St, Cairo'),
    (N'S03', N'Citrus Market', N'13 Abbas El Akkad St, Cairo'),
    (N'S04', N'Almond Market', N'14 Makram Ebeid St, Cairo'),
    (N'S05', N'Lotus Market', N'15 El Merghany St, Cairo'),
    (N'S06', N'Sunrise Market', N'16 Road 9 St, Cairo'),
    (N'S07', N'Oasis Market', N'17 El Hegaz St, Cairo'),
    (N'S08', N'Beacon Market', N'18 Fouad St, Alexandria'),
    (N'S09', N'Seaside Market', N'19 Port Said St, Alexandria'),
    (N'S10', N'Bluebay Market', N'20 Sidi Gaber St, Alexandria'),
    (N'S11', N'Sand Market', N'21 Salah Salem St, Alexandria'),
    (N'S12', N'Pearl Market', N'22 El Horreya St, Alexandria'),
    (N'S13', N'Marina Market', N'23 Safeya Zaghloul St, Alexandria'),
    (N'S14', N'Olive Market', N'24 El Nabi Daniel St, Alexandria'),
    (N'S15', N'Lighthouse Market', N'25 Victor Emanuel St, Alexandria');

-- Shop coverage - K01 reaches S01 while K04 has no receipt.
INSERT dbo.Delivery (PackID,DistributorID,ShopID,DeliveryDateTime,DeliveryReference) VALUES
    (1, 1, 1, N'2026-12-22T10:00:00', N'D01'),
    (2, 1, 2, N'2026-12-22T10:00:00', N'D02'),
    (3, 1, 3, N'2026-12-22T10:00:00', N'D03'),
    (5, 4, 5, N'2026-12-22T10:00:00', N'D05'),
    (6, 5, 6, N'2026-12-22T10:00:00', N'D06'),
    (7, 6, 7, N'2026-12-22T10:00:00', N'D07'),
    (8, 7, 8, N'2026-12-22T10:00:00', N'D08'),
    (9, 8, 9, N'2026-12-22T10:00:00', N'D09'),
    (10, 9, 10, N'2026-12-22T10:00:00', N'D10'),
    (11, 10, 11, N'2026-12-22T10:00:00', N'D11'),
    (12, 11, 12, N'2026-12-22T10:00:00', N'D12'),
    (13, 12, 13, N'2026-12-22T10:00:00', N'D13'),
    (14, 13, 14, N'2026-12-22T10:00:00', N'D14'),
    (15, 14, 15, N'2026-12-22T10:00:00', N'D15'),
    (16, 1, 1, N'2026-12-22T10:00:00', N'D16'),
    (17, 1, 2, N'2026-12-22T10:00:00', N'D17'),
    (18, 2, 3, N'2026-12-22T10:00:00', N'D18'),
    (19, 3, 4, N'2026-12-22T10:00:00', N'D19'),
    (20, 4, 5, N'2026-12-22T10:00:00', N'D20');

-- Quarantine history - start Q1 and Q2 so one can later close.
INSERT dbo.QuarantineAction (ActionReference,Reason,StartDateTime) VALUES
    (N'Q1', N'Seal inspection', N'2026-12-23T10:00:00'),
    (N'Q2', N'Seal inspection on earlier stock', N'2026-12-22T11:00:00');

-- Quarantine history - Q1 holds lot L15.
INSERT dbo.QuarantineIngredientLot (QuarantineActionID,IngredientLotID) VALUES
    (1, 15),
    (2, 1);

-- Quarantine history - Q1 also holds batch B18.
INSERT dbo.QuarantineProductionBatch (QuarantineActionID,BatchID) VALUES
    (1, 18),
    (2, 1);

-- Quarantine history - Q1 names pack K23 directly.
INSERT dbo.QuarantinePack (QuarantineActionID,PackID) VALUES
    (1, 23),
    (2, 1);

-- Quarantine history - Q1 covers pallet P17.
INSERT dbo.QuarantinePallet (QuarantineActionID,PalletID) VALUES
    (1, 17),
    (2, 1);
-- Quarantine history - activate both cases after adding targets.
UPDATE dbo.QuarantineAction SET ActionStatus='Active';
-- Quarantine history - close Q2 and leave Q1 active.
UPDATE dbo.QuarantineAction SET ActionStatus='Closed',ClosedDateTime='20261223' WHERE QuarantineActionID=2;

-- Recall history - open two cases for label corrections.
INSERT dbo.RecallAction (RecallReference,Reason,StartDateTime) VALUES
    (N'R1', N'Label correction', N'2026-12-23T10:00:00'),
    (N'R2', N'Label correction on earlier stock', N'2026-12-22T11:00:00');

-- Recall history - R1 names K04.
INSERT dbo.RecallPack (RecallActionID,PackID) VALUES
    (1, 4),
    (2, 1);

-- Recall history - R1 also covers P16.
INSERT dbo.RecallPallet (RecallActionID,PalletID) VALUES
    (1, 16),
    (2, 1);
-- Recall history - activate the cases with their targets in place.
UPDATE dbo.RecallAction SET ActionStatus='Active';
-- Recall history - close R2 and keep R1 active.
UPDATE dbo.RecallAction SET ActionStatus='Closed',ClosedDateTime='20261223' WHERE RecallActionID=2;
COMMIT;
