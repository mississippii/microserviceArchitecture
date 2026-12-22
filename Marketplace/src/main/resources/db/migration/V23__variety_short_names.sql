-- A variety stores only its own name: "আম - হিমসাগর" becomes "হিমসাগর" under আম.
-- The app shows "আম - হিমসাগর" by joining the parent, so renaming আম renames its varieties too.
UPDATE products v SET name = substring(v.name FROM char_length(p.name) + 4)
FROM products p
WHERE v.parent_id = p.id AND v.name LIKE p.name || ' - %';
