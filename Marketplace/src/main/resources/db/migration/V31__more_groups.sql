-- Product groups for every kind of shop (super shop, variety store, electronics, pharmacy…), each with its photo
-- in Web/public/categories. A group that already exists keeps its own photo if it has one.

INSERT INTO categories (name, image_url)
SELECT v.name, v.img FROM (VALUES
    ('Bakery', '/categories/bakery.webp'),
    ('Beverages', '/categories/beverages.webp'),
    ('Dairy & Eggs', '/categories/dairy-eggs.webp'),
    ('Snacks', '/categories/snacks.webp'),
    ('Frozen Food', '/categories/frozen-food.webp'),
    ('Personal Care', '/categories/personal-care.webp'),
    ('Beauty & Cosmetics', '/categories/beauty.webp'),
    ('Health & Wellness', '/categories/health.webp'),
    ('Household', '/categories/household.webp'),
    ('Kitchenware', '/categories/kitchenware.webp'),
    ('Home Appliances', '/categories/home-appliances.webp'),
    ('Electronics', '/categories/electronics.webp'),
    ('Gadgets', '/categories/gadgets.webp'),
    ('Stationery', '/categories/stationery.webp'),
    ('Toys & Kids', '/categories/toys.webp'),
    ('Sports & Fitness', '/categories/sports.webp'),
    ('Pet Care', '/categories/pet-care.webp'),
    ('Tools & Hardware', '/categories/tools-hardware.webp')
) AS v(name, img)
WHERE NOT EXISTS (SELECT 1 FROM categories c WHERE c.name = v.name);

UPDATE categories c SET image_url = v.img FROM (VALUES
    ('Bakery', '/categories/bakery.webp'),
    ('Beverages', '/categories/beverages.webp'),
    ('Dairy & Eggs', '/categories/dairy-eggs.webp'),
    ('Snacks', '/categories/snacks.webp'),
    ('Personal Care', '/categories/personal-care.webp'),
    ('Household', '/categories/household.webp'),
    ('Stationery', '/categories/stationery.webp')
) AS v(name, img)
WHERE c.name = v.name AND c.image_url IS NULL;

-- A few common products per new group, so a shop can stock it at once; more come through product requests.
INSERT INTO products (category_id, name)
SELECT (SELECT id FROM categories c WHERE c.name = v.grp AND c.parent_id IS NULL ORDER BY id LIMIT 1), v.name
FROM (VALUES
    ('Frozen Food', 'Chicken Nuggets'), ('Frozen Food', 'French Fries'), ('Frozen Food', 'Paratha'), ('Frozen Food', 'Samosa'),
    ('Frozen Food', 'Sausage'), ('Frozen Food', 'Ice Cream'),
    ('Beauty & Cosmetics', 'Lipstick'), ('Beauty & Cosmetics', 'Face Powder'), ('Beauty & Cosmetics', 'Foundation'), ('Beauty & Cosmetics', 'Kajal'),
    ('Beauty & Cosmetics', 'Nail Polish'), ('Beauty & Cosmetics', 'Perfume'), ('Beauty & Cosmetics', 'Face Cream'),
    ('Health & Wellness', 'Oral Saline'), ('Health & Wellness', 'Bandage'), ('Health & Wellness', 'Thermometer'), ('Health & Wellness', 'Face Mask'),
    ('Health & Wellness', 'Hand Sanitizer'), ('Health & Wellness', 'Vitamin Tablets'), ('Health & Wellness', 'Blood Pressure Monitor'),
    ('Kitchenware', 'Frying Pan'), ('Kitchenware', 'Cooking Pot'), ('Kitchenware', 'Pressure Cooker'), ('Kitchenware', 'Dinner Plate'),
    ('Kitchenware', 'Glass'), ('Kitchenware', 'Kitchen Knife'), ('Kitchenware', 'Food Container'),
    ('Home Appliances', 'Blender'), ('Home Appliances', 'Rice Cooker'), ('Home Appliances', 'Electric Iron'), ('Home Appliances', 'Electric Kettle'),
    ('Home Appliances', 'Microwave Oven'), ('Home Appliances', 'Induction Cooker'), ('Home Appliances', 'Hair Dryer'),
    ('Electronics', 'LED Bulb'), ('Electronics', 'Table Fan'), ('Electronics', 'Rechargeable Lamp'), ('Electronics', 'Extension Board'),
    ('Electronics', 'Battery'), ('Electronics', 'Remote Control'), ('Electronics', 'Television'),
    ('Gadgets', 'Earphones'), ('Gadgets', 'Headphones'), ('Gadgets', 'Power Bank'), ('Gadgets', 'Phone Charger'),
    ('Gadgets', 'USB Cable'), ('Gadgets', 'Smart Watch'), ('Gadgets', 'Bluetooth Speaker'), ('Gadgets', 'Memory Card'), ('Gadgets', 'Phone Cover'),
    ('Toys & Kids', 'Teddy Bear'), ('Toys & Kids', 'Toy Car'), ('Toys & Kids', 'Building Blocks'), ('Toys & Kids', 'Doll'),
    ('Toys & Kids', 'Puzzle'), ('Toys & Kids', 'Ball'),
    ('Sports & Fitness', 'Cricket Bat'), ('Sports & Fitness', 'Cricket Ball'), ('Sports & Fitness', 'Football'), ('Sports & Fitness', 'Badminton Racket'),
    ('Sports & Fitness', 'Shuttlecock'), ('Sports & Fitness', 'Dumbbell'), ('Sports & Fitness', 'Skipping Rope'), ('Sports & Fitness', 'Yoga Mat'),
    ('Pet Care', 'Cat Food'), ('Pet Care', 'Dog Food'), ('Pet Care', 'Bird Seed'), ('Pet Care', 'Pet Shampoo'), ('Pet Care', 'Pet Collar'),
    ('Tools & Hardware', 'Hammer'), ('Tools & Hardware', 'Screwdriver'), ('Tools & Hardware', 'Pliers'), ('Tools & Hardware', 'Measuring Tape'),
    ('Tools & Hardware', 'Padlock'), ('Tools & Hardware', 'Nails'), ('Tools & Hardware', 'Electrical Tape'), ('Tools & Hardware', 'Paint Brush')
) AS v(grp, name)
WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.name = v.name AND p.parent_id IS NULL);
