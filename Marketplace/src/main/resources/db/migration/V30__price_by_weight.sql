-- Goods counted in one unit but priced in another, with no fixed size (crates of mango, priced per kg; each crate weighs what it weighs).
-- price_unit: what listings.price is per; NULL = the stock unit (the usual case).
ALTER TABLE listings ADD COLUMN price_unit VARCHAR(10) CHECK (price_unit IN ('PCS', 'KG', 'LITRE', 'DOZEN', 'BOX', 'CRATE', 'BAG', 'PACK'));
-- A sale line of such goods: quantity = stock units taken (2 crates), weight = what they weighed (37.5 kg),
-- unit_price = per price unit (per kg). The line is worth weight × unit_price; without weight, quantity × unit_price.
ALTER TABLE shop_sale_items ADD COLUMN weight NUMERIC(12, 3) CHECK (weight > 0);
