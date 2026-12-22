# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

Mobile-first responsive website, installable as a PWA. No native apps (confirmed by the user).

## Users

- **Customers (primary):** urban smartphone shoppers in Bangladesh, first city Chattogram or Dhaka. They are tired of fake products, inflated prices and scam Facebook pages, and want a guaranteed-original product from a verified seller near them, delivered fast. Mostly on phones, often on mobile data.
- **Sellers:** small shops, F-commerce (Facebook) sellers, home-based and women entrepreneurs, resellers of regional products. Often non-technical, using the site on their phones. Job: list products, keep stock right, accept and fulfil orders, get verified.
- **Admins / verifiers (staff):** approve seller verification requests, manage categories and the shared product catalogue.

## Product Purpose

A location-based multi-vendor marketplace for **any product**, where every seller is verified and the platform itself guarantees authenticity. A customer searches for a product and sees the verified sellers near them who have it in stock, compared by **nearest**, **best price** and **best quality**. Success: customers trust that what they buy is original, sellers get a free business dashboard and more sales, and repeat purchases grow.

## Positioning

The platform, not the seller, is responsible for originality ("not original → full refund"). Sellers are verified before they can list, every listing carries its batch source, and reviews come only from delivered orders. Prices from several nearby verified sellers of the *same* product sit side by side, so unfair pricing becomes visible.

## Operating Context

- Entry (user decision, Dec 2026): the site opens on the login page with two options, Log in or Create shop. Create shop takes owner name, mobile, email, password, shop name, address (village/area), upazila, district and location, the government papers (NID, TIN 12 digits, trade licence number and its expiry; all asked for but optional for now, user decision) and a payout account in one form, and creates the account and the shop together (`POST /api/sellers/register`). The customer storefront is unlinked for now (pages kept in `Web/src/pages`, not routed).
- Customers: search → set delivery location → compare offers → Buy now, or add to cart and check out to a saved address (one order per shop) → track each step with times → review after delivery, or report "not original / not as described" for a full refund. Account page: profile, password, saved addresses. Bell in the header for order updates.
- Sellers (Seller Centre sections: Home = inventory (opens on one photo card per product group the shop stocks (Grocery, Snacks…) with its product count and how many are out, only groups with something in stock (user decision: a group with zero stock is not shown; search still finds its products); groups cover every kind of shop: food, electronics, gadgets, appliances, beauty, health, toys, sports, pet care, tools…; tapping a card shows that group's products as a list with a back arrow; searching looks across all groups; with cost, price, stock and a Sell button that opens a sale with that item in it; totals at cost and at price; low stock), Sells = record a shop sale on a full-screen counter (pick Group, then Product: the product list holds only that group's items in stock, with price and what is left; the group stays for the next item; newest item on top; a weighed item jumps to its Weight; cash handed over shows the change; each sale starts on Cash; the buyer is optional and folds away unless needed; after a sale the screen stays open for the next customer; discount, paid now, rest on the customer's due) + one list of all sales (today's total, received and due), tap a sale to open its receipt, where it can be printed or voided, Stock = shipments (filtered by a Group dropdown, then a Product dropdown holding only that group's products; both start on All): Add stock: one product per shipment, "+ Add" per variety; each item is the unit received and how many (required), then a price section (optional): sell per the unit received (per crate) or custom: another sell unit, either with a fixed size (20 kg per crate: stock is converted to kg) or with none, for goods that are not the same weight per unit (stock stays in crates, the price is per kg, and each counter sale takes crates plus their weight: line = weight × price; such goods are shop-only, not sold online), with cost and price; expiry, photos, video, description and ingredients sit under "More details" (optional, can be filled in later from the shipment), each shipment its own batch sold oldest first, with % sold and profit so far; goods past their expiry date can't be sold and come off stock overnight; stock can be recounted in another unit (crates → kg), Customers = dues to collect and statements, Accounts = profit and loss, money by method, platform balance, expenses, product profit, Day book = one day's money entry by entry. Accounts, Day book and customer statements export to CSV (Excel); online orders print an invoice. Swiping back out of the Seller Centre asks whether to log out. Phones show Home, Sells, Stock, Customers and a More sheet. For now the shop sells only to walk-in (offline) customers (user decision, Dec 2026): the seller UI has no online sale type, no Orders tab, no "sell online" switch, no delivery radius, no customer reviews and no platform balance; every counter sale is recorded as offline. The online order backend stays. No suppliers (user decision): sellers buy their own stock and pay for it on the spot. Cost is a weighted average updated by every receipt; profit, dues, low-stock alerts and the books are worked out automatically from what the seller records): register → open shop with location and delivery radius → submit verification documents (link; a rejection shows the reviewer's note) → once verified, manage listings (price, private cost, stock; inventory totals at cost and at price), record walk-in sales in the physical shop from the same stock (paid on the spot: cash, bKash, Nagad, Rocket or card; no platform commission; voiding one returns its stock), handle orders (accept → ship → deliver, or cancel; customer name + phone to call), see sales (online, in shop, or both), profit (sales − product cost − commission − expenses), expenses, their balance with the platform and past settlements, stock history, reviews; request a product missing from the catalogue; edit shop details; share a public shop link (`/s/:id`, no address). A seller must give: name, mobile, email, password, shop/business name, address and location, NID number, and a payout account (mobile banking, bank account, or both).
- Admins (Overview, Verification, Claims, Sellers, Orders, Catalogue): approve/reject verifications with a note, decide claims (refund in full or reject, note required), suspend/reinstate shops, see each seller's NID and payout account, record settlements (commission owed on cash-on-delivery orders), see all orders, approve product requests, set commission per category, manage category groups and products, review the audit trail. Verifiers see Verification and Sellers only.
- Currency is BDT (৳). Phone numbers are Bangladeshi mobile numbers (01XXXXXXXXX). Staff log in by email.

## Capabilities and Constraints

- Stack: React 19 + Vite 6 + Tailwind CSS 4 in `Web/`; backend Spring Boot REST API in `Marketplace/` (see `BACKEND_ARCHITECTURE.md`).
- Browsing needs no location (user decision): every visitor sees every in-stock product from verified shops, with prices, and a product lists all its sellers (cheapest first). The home page shows one card per product; its varieties (আম → হিমসাগর, ল্যাংড়া) are listed after a tap, each with its own sellers. There is no "Deliver to" picker. The catalogue API still accepts an optional lat/lng for distance filtering.
- Payments: only cash on delivery works today; bKash / Nagad / card are planned, not live. Do not present them as available.
- Sellers upload photos and a video for their own offer (stored on the server disk for now). The shared catalogue photo and seller documents are still URLs.
- Not built yet: courier tracking, SMS / push notifications (in-app only), automatic payouts, subscriptions, OTP login, claim time window and seller penalties, returns of part of a sale, credit limits, barcodes.
- Terminology: *product* (shared catalogue item), *listing* / *offer* (one seller's price + stock for a product), *verified seller*, *quality score* (0–100, from ratings).

## Brand Commitments

- **Name: undecided.** The UI uses a placeholder name defined in one place (`Web/src/brand.js`) so it can be replaced.
- **Language: English** interface (confirmed). Product names may contain Bangla.
- Voice: plain, trustworthy, direct. No hype.

## Evidence on Hand

- No real customers, sellers, testimonials, ratings, sales figures, press or partner logos exist yet. Never fabricate any of them.
- Business plan: `BUSINESS_PLAN.md`. Backend design: `BACKEND_ARCHITECTURE.md`.

## Product Principles

1. **Trust is the product.** Verification status, batch source and the originality guarantee must be visible where decisions are made.
2. **Honest comparison.** Distance, price and quality are shown together for the same product; never hide a cheaper or nearer verified seller.
3. **Phone-first for both sides.** Every flow must work one-handed on a small screen over a slow connection.
4. **Simple enough for non-technical sellers.** Plain words, few steps, obvious next action.
5. **Never claim what isn't built.** Unavailable payment methods, features or proof are not shown as real.

## Accessibility & Inclusion

Target WCAG 2.1 AA. Many users are on low-end Android phones and mobile data: keep pages light, touch targets ≥ 44px, readable sizes, good contrast in bright outdoor light.
