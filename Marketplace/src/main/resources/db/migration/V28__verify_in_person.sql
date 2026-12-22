-- Staff can verify a shop they checked in person, without a documents link: that request has no document_url.
ALTER TABLE verification_requests ALTER COLUMN document_url DROP NOT NULL;
