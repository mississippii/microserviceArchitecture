-- Tax ID (e-TIN, 12 digits). Optional: many small shops don't have one yet.
ALTER TABLE sellers ADD COLUMN tin_number VARCHAR(12) CHECK (tin_number ~ '^[0-9]{12}$');
