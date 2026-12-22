-- Proper English for local words in the catalogue (Atta → Wheat Flour). Variety names stay as they are known (Himsagar, Basmati).
-- Only renames a product that still has the V24 name, so a later admin change is kept.
UPDATE products p SET name = t.en
FROM (VALUES
    ('Atta', 'Wheat Flour'),
    ('Oil', 'Cooking Oil'),
    ('Malta', 'Sweet Orange'),
    ('Orange', 'Mandarin Orange'),
    ('Melon', 'Muskmelon'),
    ('Marfa', 'Hill Cucumber'),
    ('Boal', 'Wallago Catfish'),
    ('Baim', 'Spiny Eel'),
    ('Coral', 'Barramundi'),
    ('Koi', 'Climbing Perch'),
    ('Mutton', 'Goat Meat'),
    ('Deshi Chicken', 'Free-range Chicken'),
    ('Baby Diaper', 'Baby Diapers'),
    ('Baby Feeder', 'Baby Feeding Bottle'),
    ('Nakshi Kantha', 'Embroidered Quilt'),
    ('Shital Pati', 'Cane Floor Mat'),
    ('Bamboo Basket', 'Bamboo and Cane Basket'),
    ('Tant Saree', 'Handloom Saree'),
    ('Panjabi', 'Kurta'),
    ('Lungi', 'Sarong'),
    ('Gamchha', 'Cotton Towel')
) AS t(old, en)
WHERE p.name = t.old AND p.parent_id IS NULL;

UPDATE products v SET name = 'Sundarbans Wild'
FROM products p
WHERE v.parent_id = p.id AND p.name = 'Honey' AND v.name = 'Sundarban Chak';
