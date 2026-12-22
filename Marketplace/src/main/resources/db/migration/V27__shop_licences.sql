-- Government papers a shop should hold. All optional for now (user decision): the form asks, nothing is forced.
ALTER TABLE sellers
    ALTER COLUMN nid_number DROP NOT NULL,
    ADD COLUMN trade_licence_number VARCHAR(50),
    ADD COLUMN trade_licence_expiry DATE,
    -- where the shop is: address = village/area/road; upazila and district as on the trade licence. Country is always Bangladesh.
    ADD COLUMN upazila  VARCHAR(100),
    ADD COLUMN district VARCHAR(100);
