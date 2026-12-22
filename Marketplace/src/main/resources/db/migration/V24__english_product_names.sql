-- Catalogue names in English (Mango, Himsagar), as the shop shows them. Matched by the Bangla name the seed (V22) gave,
-- so a product an admin has renamed since is left alone. Varieties first: they are found through their product's Bangla name.
UPDATE products v SET name = t.en
FROM (VALUES
    ('আম', 'হিমসাগর', 'Himsagar'), ('আম', 'ল্যাংড়া', 'Langra'), ('আম', 'গোপালভোগ', 'Gopalbhog'), ('আম', 'হাড়িভাঙা', 'Haribhanga'),
    ('আম', 'আম্রপালি', 'Amrapali'), ('আম', 'ফজলি', 'Fazli'), ('আম', 'কাটিমন', 'Katimon'), ('আম', 'বারি-৪', 'BARI-4'),
    ('লিচু', 'বোম্বাই', 'Bombai'), ('লিচু', 'চায়না-৩', 'China-3'), ('লিচু', 'মাদ্রাজি', 'Madraji'),
    ('পেয়ারা', 'থাই পেয়ারা', 'Thai'), ('পেয়ারা', 'কাজী পেয়ারা', 'Kazi'),
    ('খেজুর', 'আজওয়া', 'Ajwa'), ('খেজুর', 'মেডজুল', 'Medjool'), ('খেজুর', 'মারিয়াম', 'Mariam'), ('খেজুর', 'সুক্কারি', 'Sukkari'),
    ('খেজুর', 'সাফাওয়ি', 'Safawi'), ('খেজুর', 'মাবরুম', 'Mabroom'), ('খেজুর', 'আম্বার', 'Ambar'), ('খেজুর', 'কালমী', 'Kalmi'),
    ('আলু', 'ডায়মন্ড', 'Diamond'), ('আলু', 'গ্রানোলা', 'Granola'),
    ('চাল', 'মিনিকেট', 'Miniket'), ('চাল', 'নাজিরশাইল', 'Nazirshail'), ('চাল', 'চিনিগুঁড়া', 'Chinigura'), ('চাল', 'বাসমতি', 'Basmati'),
    ('চাল', 'ব্রাউন রাইস', 'Brown Rice'),
    ('তেল', 'সরিষার তেল', 'Mustard Oil'), ('তেল', 'সয়াবিন তেল', 'Soybean Oil'), ('তেল', 'সূর্যমুখী তেল', 'Sunflower Oil'),
    ('তেল', 'অলিভ অয়েল', 'Olive Oil'), ('তেল', 'নারিকেল তেল', 'Coconut Oil'),
    ('মধু', 'সুন্দরবন চাক', 'Sundarban Chak'), ('মধু', 'সরিষা', 'Mustard'), ('মধু', 'লিচু', 'Lychee'), ('মধু', 'কালোজিরা', 'Black Cumin'),
    ('বাদাম', 'চিনাবাদাম', 'Peanut'), ('বাদাম', 'কাজুবাদাম', 'Cashew'), ('বাদাম', 'কাঠবাদাম', 'Almond')
) AS t(parent, bn, en)
JOIN products p ON p.name = t.parent AND p.parent_id IS NULL
WHERE v.parent_id = p.id AND v.name = t.bn;

UPDATE products p SET name = t.en
FROM (VALUES
    ('আম', 'Mango'), ('লিচু', 'Lychee'), ('কলা', 'Banana'), ('পেঁপে', 'Papaya'), ('আনারস', 'Pineapple'), ('তরমুজ', 'Watermelon'),
    ('বাঙ্গি', 'Melon'), ('পেয়ারা', 'Guava'), ('মাল্টা', 'Malta'), ('কমলা', 'Orange'), ('আঙুর', 'Grapes'), ('ড্রাগন ফল', 'Dragon Fruit'),
    ('খেজুর', 'Dates'),
    ('আলু', 'Potato'), ('টমেটো', 'Tomato'), ('কাঁচা মরিচ', 'Green Chilli'), ('বেগুন', 'Eggplant'), ('লাউ', 'Bottle Gourd'),
    ('পটল', 'Pointed Gourd'), ('ঢেঁড়স', 'Okra'), ('করলা', 'Bitter Gourd'), ('চিচিঙ্গা', 'Snake Gourd'), ('শসা', 'Cucumber'),
    ('মারফা', 'Marfa'), ('কুমড়া', 'Pumpkin'), ('গাজর', 'Carrot'), ('ফুলকপি', 'Cauliflower'), ('বাঁধাকপি', 'Cabbage'),
    ('ব্রকলি', 'Broccoli'), ('আদা', 'Ginger'), ('রসুন', 'Garlic'),
    ('ইলিশ', 'Hilsa'), ('কাতলা', 'Catla'), ('বোয়াল', 'Boal'), ('বাইম', 'Baim'), ('কোরাল', 'Coral'), ('কই', 'Koi'),
    ('গরুর মাংস', 'Beef'), ('খাসির মাংস', 'Mutton'), ('দেশি মুরগি', 'Deshi Chicken'),
    ('জিরা', 'Cumin'), ('জিরা গুঁড়া', 'Cumin Powder'), ('ধনিয়া', 'Coriander Seeds'), ('ধনিয়া গুঁড়া', 'Coriander Powder'),
    ('মরিচ গুঁড়া', 'Chilli Powder'), ('এলাচ', 'Cardamom'), ('লবঙ্গ', 'Clove'), ('দারুচিনি', 'Cinnamon'), ('তেজপাতা', 'Bay Leaf'),
    ('গোলমরিচ', 'Black Pepper'), ('কালোজিরা', 'Black Cumin'), ('মেথি', 'Fenugreek'),
    ('চাল', 'Rice'), ('আটা', 'Atta'), ('চিনি', 'Sugar'), ('তেল', 'Oil'), ('ঘি', 'Ghee'), ('মধু', 'Honey'), ('বাদাম', 'Nuts'),
    ('ছোলা', 'Chickpeas'),
    ('বেবি ডায়াপার', 'Baby Diaper'), ('বেবি লোশন', 'Baby Lotion'), ('বেবি শ্যাম্পু', 'Baby Shampoo'), ('বেবি অয়েল', 'Baby Oil'),
    ('বেবি পাউডার', 'Baby Powder'), ('বেবি ফিডার', 'Baby Feeder'),
    ('নকশী কাঁথা', 'Nakshi Kantha'), ('শীতল পাটি', 'Shital Pati'), ('মাটির হাঁড়ি', 'Clay Pot'), ('বাঁশ-বেতের ঝুড়ি', 'Bamboo Basket'),
    ('পাটের ব্যাগ', 'Jute Bag'),
    ('জামদানি শাড়ি', 'Jamdani Saree'), ('তাঁতের শাড়ি', 'Tant Saree'), ('পাঞ্জাবি', 'Panjabi'), ('লুঙ্গি', 'Lungi'), ('গামছা', 'Gamchha')
) AS t(bn, en)
WHERE p.name = t.bn AND p.parent_id IS NULL;
