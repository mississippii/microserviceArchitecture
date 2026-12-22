-- The shared catalogue: groups, products and their varieties, with the photos in Web/public.
-- Sellers stock these; customers only see a product once a seller has priced it.
-- Every insert is skipped when the name already exists, so a filled database is left alone.

INSERT INTO categories (name, image_url)
SELECT v.name, v.img FROM (VALUES
    ('Fruits', '/categories/fruits.webp'),
    ('Vegetables', '/categories/vegetables.webp'),
    ('Meat & Fish', '/categories/fish.webp'),
    ('Spices', '/categories/spices.webp'),
    ('Grocery', '/categories/grocery.webp'),
    ('Baby Care', '/categories/baby-care.webp')
) AS v(name, img)
WHERE NOT EXISTS (SELECT 1 FROM categories c WHERE c.name = v.name);

-- Products: (group, name, photo, origin)
INSERT INTO products (category_id, name, image_url, origin_region)
SELECT (SELECT id FROM categories c WHERE c.name = v.grp AND c.parent_id IS NULL ORDER BY id LIMIT 1),
       v.name, CASE WHEN v.file IS NULL THEN NULL ELSE '/products/' || v.file || '.webp' END, v.origin
FROM (VALUES
    ('Fruits', 'আম', 'mango', 'Rajshahi'),
    ('Fruits', 'লিচু', 'lychee', 'Dinajpur'),
    ('Fruits', 'কলা', 'banana', NULL),
    ('Fruits', 'পেঁপে', 'papaya', NULL),
    ('Fruits', 'আনারস', 'pineapple', 'Madhupur'),
    ('Fruits', 'তরমুজ', 'watermelon', NULL),
    ('Fruits', 'বাঙ্গি', 'melon', NULL),
    ('Fruits', 'পেয়ারা', 'guava', 'Barishal'),
    ('Fruits', 'মাল্টা', 'orange', NULL),
    ('Fruits', 'কমলা', 'orange', NULL),
    ('Fruits', 'আঙুর', 'grape', NULL),
    ('Fruits', 'ড্রাগন ফল', 'dragon_fruit', NULL),
    ('Fruits', 'খেজুর', 'dates', NULL),

    ('Vegetables', 'আলু', 'potato', NULL),
    ('Vegetables', 'টমেটো', 'tomato', NULL),
    ('Vegetables', 'কাঁচা মরিচ', 'green_chilli', NULL),
    ('Vegetables', 'বেগুন', 'eggplant', NULL),
    ('Vegetables', 'লাউ', 'bottle_gourd', NULL),
    ('Vegetables', 'পটল', 'pointed_gourd', NULL),
    ('Vegetables', 'ঢেঁড়স', 'okra', NULL),
    ('Vegetables', 'করলা', 'bitter_gourd', NULL),
    ('Vegetables', 'চিচিঙ্গা', 'snake_gourd', NULL),
    ('Vegetables', 'শসা', 'cucumber', NULL),
    ('Vegetables', 'মারফা', 'marfa', 'Chittagong Hill Tracts'),
    ('Vegetables', 'কুমড়া', 'pumpkin', NULL),
    ('Vegetables', 'গাজর', 'carrot', NULL),
    ('Vegetables', 'ফুলকপি', 'cauliflower', NULL),
    ('Vegetables', 'বাঁধাকপি', 'cabbage', NULL),
    ('Vegetables', 'ব্রকলি', 'broccoli', NULL),
    ('Vegetables', 'আদা', 'ginger', NULL),
    ('Vegetables', 'রসুন', 'garlic', NULL),

    ('Meat & Fish', 'ইলিশ', 'hilsa', 'Chandpur'),
    ('Meat & Fish', 'কাতলা', 'catla', NULL),
    ('Meat & Fish', 'বোয়াল', 'boal', NULL),
    ('Meat & Fish', 'বাইম', 'baim', NULL),
    ('Meat & Fish', 'কোরাল', 'barramundi', NULL),
    ('Meat & Fish', 'কই', 'climbing_perch', NULL),
    ('Meat & Fish', 'গরুর মাংস', NULL, NULL),
    ('Meat & Fish', 'খাসির মাংস', NULL, NULL),
    ('Meat & Fish', 'দেশি মুরগি', NULL, NULL),

    ('Spices', 'জিরা', 'cumin', NULL),
    ('Spices', 'জিরা গুঁড়া', 'cumin_powder', NULL),
    ('Spices', 'ধনিয়া', 'coriander', NULL),
    ('Spices', 'ধনিয়া গুঁড়া', 'coriander_powder', NULL),
    ('Spices', 'মরিচ গুঁড়া', 'chilli_powder', NULL),
    ('Spices', 'এলাচ', 'cardamom', NULL),
    ('Spices', 'লবঙ্গ', 'clove', NULL),
    ('Spices', 'দারুচিনি', 'cinnamon', NULL),
    ('Spices', 'তেজপাতা', 'bay_leaf', NULL),
    ('Spices', 'গোলমরিচ', 'black_pepper', NULL),
    ('Spices', 'কালোজিরা', 'black_cumin', NULL),
    ('Spices', 'মেথি', 'fenugreek', NULL),

    ('Grocery', 'চাল', 'rice', NULL),
    ('Grocery', 'আটা', 'atta', NULL),
    ('Grocery', 'চিনি', 'sugar', NULL),
    ('Grocery', 'তেল', 'olive_oil', NULL),
    ('Grocery', 'ঘি', 'ghee', 'Sirajganj'),
    ('Grocery', 'মধু', 'honey', NULL),
    ('Grocery', 'বাদাম', 'peanut', NULL),
    ('Grocery', 'ছোলা', 'chickpea', NULL),

    ('Baby Care', 'বেবি ডায়াপার', 'diaper', NULL),
    ('Baby Care', 'বেবি লোশন', 'baby_lotion', NULL),
    ('Baby Care', 'বেবি শ্যাম্পু', 'baby_shampoo', NULL),
    ('Baby Care', 'বেবি অয়েল', 'baby_oil', NULL),
    ('Baby Care', 'বেবি পাউডার', 'baby_powder', NULL),
    ('Baby Care', 'বেবি ফিডার', 'baby_bottle', NULL),

    ('Artisan Craft', 'নকশী কাঁথা', NULL, 'Jessore'),
    ('Artisan Craft', 'শীতল পাটি', NULL, 'Sylhet'),
    ('Artisan Craft', 'মাটির হাঁড়ি', NULL, NULL),
    ('Artisan Craft', 'বাঁশ-বেতের ঝুড়ি', NULL, NULL),
    ('Artisan Craft', 'পাটের ব্যাগ', NULL, NULL),

    ('Fashion', 'জামদানি শাড়ি', NULL, 'Narayanganj'),
    ('Fashion', 'তাঁতের শাড়ি', NULL, 'Tangail'),
    ('Fashion', 'পাঞ্জাবি', NULL, NULL),
    ('Fashion', 'লুঙ্গি', NULL, NULL),
    ('Fashion', 'গামছা', NULL, NULL)
) AS v(grp, name, file, origin)
WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.name = v.name AND p.parent_id IS NULL);

-- Varieties: only their own name (হিমসাগর) under their product (আম), in its group, with its photo.
INSERT INTO products (category_id, parent_id, name, image_url, origin_region)
SELECT p.category_id, p.id, v.variety, p.image_url, COALESCE(v.origin, p.origin_region)
FROM (VALUES
    ('আম', 'হিমসাগর', NULL),
    ('আম', 'ল্যাংড়া', NULL),
    ('আম', 'গোপালভোগ', NULL),
    ('আম', 'হাড়িভাঙা', 'Rangpur'),
    ('আম', 'আম্রপালি', NULL),
    ('আম', 'ফজলি', NULL),
    ('আম', 'কাটিমন', NULL),
    ('আম', 'বারি-৪', NULL),
    ('লিচু', 'বোম্বাই', NULL),
    ('লিচু', 'চায়না-৩', NULL),
    ('লিচু', 'মাদ্রাজি', NULL),
    ('পেয়ারা', 'থাই পেয়ারা', NULL),
    ('পেয়ারা', 'কাজী পেয়ারা', NULL),
    ('খেজুর', 'আজওয়া', 'Saudi Arabia'),
    ('খেজুর', 'মেডজুল', NULL),
    ('খেজুর', 'মারিয়াম', NULL),
    ('খেজুর', 'সুক্কারি', NULL),
    ('খেজুর', 'সাফাওয়ি', NULL),
    ('খেজুর', 'মাবরুম', NULL),
    ('খেজুর', 'আম্বার', NULL),
    ('খেজুর', 'কালমী', NULL),
    ('আলু', 'ডায়মন্ড', NULL),
    ('আলু', 'গ্রানোলা', NULL),
    ('চাল', 'মিনিকেট', NULL),
    ('চাল', 'নাজিরশাইল', NULL),
    ('চাল', 'চিনিগুঁড়া', NULL),
    ('চাল', 'বাসমতি', NULL),
    ('চাল', 'ব্রাউন রাইস', NULL),
    ('তেল', 'সরিষার তেল', NULL),
    ('তেল', 'সয়াবিন তেল', NULL),
    ('তেল', 'সূর্যমুখী তেল', NULL),
    ('তেল', 'অলিভ অয়েল', NULL),
    ('তেল', 'নারিকেল তেল', NULL),
    ('মধু', 'সুন্দরবন চাক', 'Sundarbans'),
    ('মধু', 'সরিষা', NULL),
    ('মধু', 'লিচু', NULL),
    ('মধু', 'কালোজিরা', NULL),
    ('বাদাম', 'চিনাবাদাম', NULL),
    ('বাদাম', 'কাজুবাদাম', NULL),
    ('বাদাম', 'কাঠবাদাম', NULL)
) AS v(parent, variety, origin)
JOIN products p ON p.name = v.parent AND p.parent_id IS NULL
WHERE NOT EXISTS (SELECT 1 FROM products x WHERE x.parent_id = p.id AND x.name IN (v.variety, p.name || ' - ' || v.variety));

-- Nut varieties have their own photos.
UPDATE products SET image_url = '/products/cashew.webp' WHERE name IN ('কাজুবাদাম', 'বাদাম - কাজুবাদাম') AND image_url = '/products/peanut.webp';
UPDATE products SET image_url = '/products/almond.webp' WHERE name IN ('কাঠবাদাম', 'বাদাম - কাঠবাদাম') AND image_url = '/products/peanut.webp';
