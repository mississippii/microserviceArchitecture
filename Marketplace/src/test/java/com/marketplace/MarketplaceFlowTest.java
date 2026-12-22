package com.marketplace;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.http.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

/** End-to-end happy path + the rules that protect money, stock and trust. Needs Docker. */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Testcontainers
class MarketplaceFlowTest {

    @Container
    @ServiceConnection
    static PostgreSQLContainer<?> db = new PostgreSQLContainer<>(
            DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"));

    @Autowired TestRestTemplate http;
    @Autowired JdbcTemplate jdbc;
    @Autowired com.marketplace.catalog.CatalogService catalogService;

    /** Every product's stock is exactly what is left in its batches. */
    private void assertBatchesMatchStock() {
        assertThat(jdbc.queryForObject("""
                select count(*) from listings l
                where l.stock <> coalesce((select sum(b.remaining) from stock_batches b where b.listing_id = l.id), 0)
                """, Integer.class)).isZero();
    }

    @Test
    void fullOrderFlow() {
        register("01711111111", "SELLER");
        register("01722222222", "CUSTOMER");
        register("01733333333", "CUSTOMER");
        jdbc.update("update users set role = 'ADMIN' where phone = '01733333333'"); // admins are promoted, not self-registered
        var seller = login("01711111111");
        var customer = login("01722222222");
        var admin = login("01733333333");

        // Email login (staff accounts): created directly in DB, case-insensitive match
        jdbc.update("update users set email = 'Staff@Example.com' where phone = '01733333333'");
        assertThat(login("staff@example.com")).isNotNull();

        // the same number in international form logs in too
        assertThat(login("+880 1711-111111")).isNotNull();

        // Seller opens a shop in Chattogram (5 km delivery radius)
        var shopBody = new java.util.HashMap<String, Object>(Map.of(
                "shopName", "Ctg Mango House", "address", "GEC", "upazila", "Panchlaish", "district", "Chattogram",
                "lat", 22.3590, "lng", 91.8210, "deliveryRadiusM", 5000, "nidNumber", "1234567890"));
        // A shop needs an NID and somewhere to be paid: mobile banking, a bank account, or both
        assertThat(call(HttpMethod.POST, "/api/sellers", seller, shopBody).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        shopBody.put("bankAccountNumber", "1002003004"); // bank account without bank name
        assertThat(call(HttpMethod.POST, "/api/sellers", seller, shopBody).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        shopBody.remove("bankAccountNumber");
        shopBody.put("mobileBankingProvider", "BKASH");
        shopBody.put("mobileBankingNumber", "01711111111");
        var shop = call(HttpMethod.POST, "/api/sellers", seller, shopBody);
        assertThat(shop.getStatusCode()).isEqualTo(HttpStatus.CREATED);

        // Admin creates catalog
        var group = call(HttpMethod.POST, "/api/catalog/categories", admin, Map.of("name", "Food"));
        var cat = call(HttpMethod.POST, "/api/catalog/categories", admin, Map.of("name", "Test fruits", "parentId", id(group)));
        assertThat(((Number) cat.getBody().get("parentId")).longValue()).isEqualTo(id(group));
        // only two levels: a category can't be put under a category that is itself inside a group
        assertThat(call(HttpMethod.POST, "/api/catalog/categories", admin, Map.of("name", "Mango", "parentId", id(cat)))
                .getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        var product = call(HttpMethod.POST, "/api/catalog/products", admin, Map.of(
                "categoryId", id(cat), "name", "Rajshahi Mango - Himsagar 1kg", "originRegion", "Rajshahi"));
        var productId = id(product);
        // Varieties: one level under a product, in the product's category; stored as "হিমসাগর", shown as "আম - হিমসাগর"
        var mango = call(HttpMethod.POST, "/api/catalog/products", admin, Map.of("categoryId", id(group), "name", "আম"));
        var himsagar = call(HttpMethod.POST, "/api/catalog/products", admin, Map.of("categoryId", id(group), "parentId", id(mango), "name", "হিমসাগর"));
        assertThat(himsagar.getBody().get("name")).isEqualTo("আম - হিমসাগর");
        assertThat(((Number) himsagar.getBody().get("categoryId")).longValue()).isEqualTo(id(group));
        // renaming the product renames how its varieties read
        call(HttpMethod.PUT, "/api/catalog/products/" + id(mango), admin, Map.of("categoryId", id(group), "name", "Mango"));
        assertThat(call(HttpMethod.GET, "/api/catalog/products/" + id(himsagar), null, null).getBody().get("name")).isEqualTo("Mango - হিমসাগর");
        call(HttpMethod.PUT, "/api/catalog/products/" + id(mango), admin, Map.of("categoryId", id(group), "name", "আম"));
        assertThat(call(HttpMethod.POST, "/api/catalog/products", admin, Map.of("categoryId", id(cat), "parentId", id(himsagar), "name", "x"))
                .getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        // Remove: a product with varieties can't go until they do; an unused variety can
        assertThat(call(HttpMethod.DELETE, "/api/catalog/products/" + id(mango), admin, null).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(call(HttpMethod.DELETE, "/api/catalog/products/" + id(himsagar), admin, null).getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        assertThat(call(HttpMethod.DELETE, "/api/catalog/products/" + id(mango), admin, null).getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        var listingBody = Map.of("productId", productId, "price", 150.00, "stock", 2, "sourceNote", "Batch from Bagha orchard", "costPrice", 100.00);

        // Unverified seller cannot list
        assertThat(call(HttpMethod.PUT, "/api/listings", seller, listingBody).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);

        // Verification: seller submits, admin approves
        var req = call(HttpMethod.POST, "/api/verifications", seller, Map.of("documentUrl", "https://example.com/trade-license.pdf"));
        call(HttpMethod.POST, "/api/verifications/" + id(req) + "/decision", admin, Map.of("approve", true));
        assertThat(call(HttpMethod.GET, "/api/verifications/me", seller, null).getBody().get("status")).isEqualTo("APPROVED");

        var listing = call(HttpMethod.PUT, "/api/listings", seller, listingBody);
        assertThat(call(HttpMethod.DELETE, "/api/catalog/products/" + productId, admin, null).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(listing.getStatusCode()).isEqualTo(HttpStatus.OK);
        var listingId = id(listing);

        // Nearby customer (~2 km) sees the offer; customer in Dhaka does not
        assertThat(offers(productId, 22.3400, 91.8150)).hasSize(1);
        var nearby = http.getForObject("/api/catalog/products/nearby?lat=22.34&lng=91.815&q=mango", List.class);
        assertThat(nearby).hasSize(1);
        assertThat(((Number) ((Map<?, ?>) nearby.get(0)).get("minPrice")).doubleValue()).isEqualTo(150.0);
        assertThat(http.getForObject("/api/catalog/products/nearby?lat=23.81&lng=90.41", List.class)).isEmpty();
        assertThat(offers(productId, 23.8103, 90.4125)).isEmpty();
        // No location needed: everyone sees every in-stock product and its sellers, with price
        var everywhere = http.getForObject("/api/catalog/products/nearby", List.class);
        assertThat(everywhere).hasSize(1);
        assertThat(((Map<?, ?>) everywhere.get(0)).get("nearestM")).isNull();
        assertThat(http.getForObject("/api/catalog/products/" + productId + "/offers", List.class)).hasSize(1);
        assertThat(http.getForEntity("/api/catalog/products/nearby?lat=22.3", String.class).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);

        // Cannot oversell: ordering 3 with stock 2 fails and stock stays 2
        var tooMany = call(HttpMethod.POST, "/api/orders", customer, order(listingId, 3));
        assertThat(tooMany.getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(stock(listingId)).isEqualTo(2);

        var placed = call(HttpMethod.POST, "/api/orders", customer, order(listingId, 2));
        assertThat(placed.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var orderMap = (Map<?, ?>) placed.getBody().get("order");
        var orderId = ((Number) orderMap.get("id")).longValue();
        assertThat(((Number) orderMap.get("total")).doubleValue()).isEqualTo(300.0);
        assertThat(stock(listingId)).isZero();

        // Review before delivery is rejected (verified purchases only)
        var early = call(HttpMethod.POST, "/api/reviews", customer, Map.of("orderId", orderId, "rating", 5));
        assertThat(early.getStatusCode()).isEqualTo(HttpStatus.CONFLICT);

        // Seller cannot skip steps
        assertThat(status(seller, orderId, "DELIVERED").getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        for (var s : List.of("ACCEPTED", "SHIPPED", "DELIVERED")) {
            assertThat(status(seller, orderId, s).getStatusCode()).isEqualTo(HttpStatus.OK);
        }
        assertThat(jdbc.queryForObject("select status from payments where order_id = ?", String.class, orderId))
                .isEqualTo("RELEASED");

        // Review after delivery updates seller quality score; second review rejected
        var review = call(HttpMethod.POST, "/api/reviews", customer, Map.of("orderId", orderId, "rating", 4));
        assertThat(review.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(jdbc.queryForObject("select quality_score from sellers", Double.class)).isEqualTo(80.0);
        assertThat(call(HttpMethod.POST, "/api/reviews", customer, Map.of("orderId", orderId, "rating", 1))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);

        // Seller sees payment + customer contact on orders; edits shop; admin sees all orders and shops
        var sellerOrders = http.exchange("/api/orders/seller", HttpMethod.GET, auth(seller), List.class).getBody();
        var first = (Map<?, ?>) sellerOrders.get(0);
        assertThat(((Map<?, ?>) first.get("customer")).get("phone")).isEqualTo("01722222222");
        assertThat(((Map<?, ?>) first.get("payment")).get("status")).isEqualTo("RELEASED");
        shopBody.put("shopName", "Ctg Mango House 2");
        shopBody.put("deliveryRadiusM", 8000);
        shopBody.put("bankName", "Islami Bank");
        shopBody.put("bankAccountName", "Test Seller");
        shopBody.put("bankAccountNumber", "1002003004");
        var edited = call(HttpMethod.PUT, "/api/sellers/me", seller, shopBody);
        assertThat(edited.getBody().get("deliveryRadiusM")).isEqualTo(8000);
        assertThat(edited.getBody().get("bankAccountNumber")).isEqualTo("1002003004");
        // the verified NID can't be changed any more
        shopBody.put("nidNumber", "9999999999");
        assertThat(call(HttpMethod.PUT, "/api/sellers/me", seller, shopBody).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        shopBody.put("nidNumber", "1234567890");

        // Commission (8% of 300) is fixed on the order; the seller holds the COD cash, so they owe it
        assertThat(jdbc.queryForObject("select commission_amount from orders where id = ?", Double.class, orderId)).isEqualTo(24.0);
        var money = call(HttpMethod.GET, "/api/orders/seller/money", seller, null).getBody();
        assertThat(((Number) ((Map<?, ?>) money.get("balance")).get("amount")).doubleValue()).isEqualTo(-24.0);
        // Timeline has one event per step; cost price is visible to the seller, hidden from the customer
        assertThat((List<?>) first.get("events")).hasSize(4);
        assertThat(((Number) ((Map<?, ?>) ((List<?>) first.get("items")).get(0)).get("unitCost")).doubleValue()).isEqualTo(100.0);
        // Stock history: +2 restock, -2 failed attempt rolled back (not recorded), -2 sale
        var moves = http.exchange("/api/listings/" + listingId + "/movements", HttpMethod.GET, auth(seller), List.class).getBody();
        assertThat(moves).hasSize(2);
        // Expenses
        var expense = call(HttpMethod.POST, "/api/sellers/me/expenses", seller, Map.of("category", "TRANSPORT", "amount", 50, "spentOn", java.time.LocalDate.now().toString()));
        assertThat(expense.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(http.exchange("/api/sellers/me/expenses", HttpMethod.GET, auth(seller), List.class).getBody()).hasSize(1);
        // Seller got notifications (new order, verified…); customer was told about each step
        assertThat(http.exchange("/api/notifications", HttpMethod.GET, auth(seller), List.class).getBody()).isNotEmpty();
        assertThat(http.exchange("/api/notifications", HttpMethod.GET, auth(customer), List.class).getBody()).hasSize(3);
        // Product request: seller asks, admin approves, product exists
        var wish = call(HttpMethod.POST, "/api/product-requests", seller, Map.of("name", "Rajshahi Mango - Fazli 1kg", "categoryId", id(cat)));
        assertThat(wish.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var approved = call(HttpMethod.POST, "/api/product-requests/" + id(wish) + "/decision", admin, Map.of("approve", true));
        assertThat(approved.getBody().get("productId")).isNotNull();
        assertThat(http.exchange("/api/orders", HttpMethod.GET, auth(admin), List.class).getBody()).hasSize(1);
        assertThat(http.exchange("/api/orders", HttpMethod.GET, auth(seller), Map.class).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(http.exchange("/api/sellers", HttpMethod.GET, auth(admin), List.class).getBody()).hasSize(1);

        // Customer's orders carry product name + shop name
        var mine = (Map<?, ?>) http.exchange("/api/orders/me", HttpMethod.GET, auth(customer), List.class).getBody().get(0);
        assertThat(mine.get("shopName")).isEqualTo("Ctg Mango House 2");
        assertThat(((Map<?, ?>) ((List<?>) mine.get("items")).get(0)).get("productName")).isEqualTo("Rajshahi Mango - Himsagar 1kg");
        assertThat(((Map<?, ?>) ((List<?>) mine.get("items")).get(0)).get("unitCost")).isNull();

        // Customer dashboard: profile, saved address, cart → checkout makes an order with the recipient copied in
        assertThat(call(HttpMethod.GET, "/api/auth/me", customer, null).getBody().get("phone")).isEqualTo("01722222222");
        var address = call(HttpMethod.POST, "/api/addresses", customer, Map.of(
                "label", "Home", "recipientName", "Rahim", "phone", "01744444444", "address", "Nasirabad, Chattogram"));
        assertThat(address.getBody().get("default")).isEqualTo(true); // first address becomes the default
        call(HttpMethod.PUT, "/api/listings", seller, listingBody); // restock 2
        assertThat(call(HttpMethod.POST, "/api/cart", customer, Map.of("listingId", listingId, "quantity", 3)).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        var headers = new HttpHeaders();
        headers.setBearerAuth(customer);
        headers.setContentType(MediaType.APPLICATION_JSON);
        var cartNow = http.exchange("/api/cart", HttpMethod.POST, new HttpEntity<>(Map.of("listingId", listingId, "quantity", 1), headers), List.class);
        assertThat(cartNow.getBody()).hasSize(1);
        var checkout = call(HttpMethod.POST, "/api/cart/checkout", customer, Map.of("addressId", id(address), "paymentMethod", "COD"));
        assertThat(checkout.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var cartOrderId = ((Number) ((List<?>) checkout.getBody().get("orderIds")).get(0)).longValue();
        assertThat(jdbc.queryForObject("select recipient_phone from orders where id = ?", String.class, cartOrderId)).isEqualTo("01744444444");
        assertThat(http.exchange("/api/cart", HttpMethod.GET, auth(customer), List.class).getBody()).isEmpty();
        assertThat(stock(listingId)).isEqualTo(1);

        // Counter sale (walk-in customer) takes the same stock; short stock rolls back; void puts it back
        var counter = Map.of("items", List.of(Map.of("listingId", listingId, "quantity", 2, "unitPrice", 140)), "paymentMethod", "CASH");
        assertThat(call(HttpMethod.POST, "/api/shop-sales", seller, counter).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(call(HttpMethod.POST, "/api/shop-sales", customer, counter).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        var shopSale = call(HttpMethod.POST, "/api/shop-sales", seller, Map.of(
                "items", List.of(Map.of("listingId", listingId, "quantity", 0.5, "unitPrice", 280)), "paymentMethod", "BKASH", "buyerPhone", "01755555555"));
        assertThat(shopSale.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var saleId = ((Number) ((Map<?, ?>) shopSale.getBody().get("sale")).get("id")).longValue();
        assertThat(jdbc.queryForObject("select total from shop_sales where id = ?", Double.class, saleId)).isEqualTo(140.0);
        assertThat(jdbc.queryForObject("select stock from listings where id = ?", Double.class, listingId)).isEqualTo(0.5);
        assertThat(call(HttpMethod.POST, "/api/shop-sales/" + saleId + "/void", seller, null).getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(call(HttpMethod.POST, "/api/shop-sales/" + saleId + "/void", seller, null).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(stock(listingId)).isEqualTo(1);
        // An online sale needs the buyer; the phone fills in a registered buyer's name
        assertThat(call(HttpMethod.POST, "/api/shop-sales", seller, Map.of("items", List.of(Map.of("listingId", listingId, "quantity", 1, "unitPrice", 140)),
                "paymentMethod", "CASH", "channel", "ONLINE", "buyerPhone", "01722222222")).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(call(HttpMethod.GET, "/api/shop-sales/buyer?phone=01722222222", seller, null).getBody().get("name")).isEqualTo("Test CUSTOMER");
        assertThat(call(HttpMethod.GET, "/api/shop-sales/buyer?phone=01799999999", seller, null).getBody().get("name")).isNull();

        // Goods received are added on top of the current count
        assertThat(((Number) call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00, "addStock", 4, "note", "Bagha orchard"))
                .getBody().get("stock")).doubleValue()).isEqualTo(5.0);
        assertThat(stock(listingId)).isEqualTo(5);
        // The unit can't change while there is stock counted in the old one
        assertThat(call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00, "unit", "KG", "addStock", 1))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        var register = http.exchange("/api/listings/me/movements", HttpMethod.GET, auth(seller), List.class).getBody();
        assertThat(((Map<?, ?>) register.get(0)).get("note")).isEqualTo("Bagha orchard");
        // Price and settings alone leave the count as it is; a count and a receipt together are refused
        assertThat(((Number) call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00)).getBody().get("stock")).doubleValue()).isEqualTo(5.0);
        assertThat(call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00, "stock", 1, "addStock", 1)).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00, "stock", 1, "costPrice", 100.00));

        // ----- The seller's books: buy stock, sell on due, collect; the accounts work themselves out -----
        // Buy 4 at ৳120 for ৳480 cash: average cost (1×100 + 4×120) / 5 = 116
        var bought = call(HttpMethod.POST, "/api/books/purchases", seller, Map.of(
                "items", List.of(Map.of("productId", productId, "quantity", 4, "unitCost", 120,
                        "expiresOn", java.time.LocalDate.now(java.time.ZoneId.of("Asia/Dhaka")).plusDays(3).toString())), "paymentMethod", "CASH", "note", "Bagha orchard"));
        assertThat(bought.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        // The shipment is its own batch with its expiry date; the morning job warns 3 days ahead
        var openBatches = http.exchange("/api/listings/me/batches", HttpMethod.GET, auth(seller), List.class).getBody();
        assertThat(((Map<?, ?>) openBatches.get(openBatches.size() - 1)).get("expiresOn")).isNotNull();
        assertBatchesMatchStock();
        catalogService.expiryAlerts();
        assertThat(http.exchange("/api/notifications", HttpMethod.GET, auth(seller), List.class).getBody().toString()).contains("Expires in 3 days");
        assertThat(stock(listingId)).isEqualTo(5);
        assertThat(jdbc.queryForObject("select cost_price from listings where id = ?", Double.class, listingId)).isEqualTo(116.0);
        // Sell 2 to a new customer: ৳300 − ৳20 discount = ৳280, pays ৳100, owes ৳180; the account is opened from the phone
        call(HttpMethod.PUT, "/api/listings", seller, Map.of("productId", productId, "price", 150.00, "reorderLevel", 4)); // low at 4
        var dueLine = List.of(Map.of("listingId", listingId, "quantity", 2, "unitPrice", 150));
        assertThat(call(HttpMethod.POST, "/api/shop-sales", seller, Map.of("items", dueLine, "paymentMethod", "CASH", "paid", 0))
                .getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST); // a due needs the customer
        assertThat(call(HttpMethod.POST, "/api/shop-sales", seller, Map.of("items", dueLine, "paymentMethod", "CASH", "discount", 20, "paid", 100,
                "buyerPhone", "01788888888", "buyerName", "Karim")).getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(stock(listingId)).isEqualTo(3);
        // Oldest first: the sale took the 1 old unit, then 1 of the shipment's 4. The shipment sold 1 for ৳140 (150 less its share of the discount)
        var shipmentLine = (Map<?, ?>) ((List<?>) ((Map<?, ?>) http.exchange("/api/books/purchases", HttpMethod.GET, auth(seller), List.class).getBody().get(0)).get("items")).get(0);
        assertThat(((Number) shipmentLine.get("remaining")).doubleValue()).isEqualTo(3.0);
        assertThat(((Number) shipmentLine.get("sold")).doubleValue()).isEqualTo(1.0);
        assertThat(((Number) shipmentLine.get("revenue")).doubleValue()).isEqualTo(140.0);
        assertBatchesMatchStock();
        assertThat(call(HttpMethod.GET, "/api/shop-sales/buyer?phone=01788888888", seller, null).getBody().get("customerId")).isNotNull();
        var customers = http.exchange("/api/books/customers", HttpMethod.GET, auth(seller), List.class).getBody();
        assertThat(customers).hasSize(1);
        var karim = (Map<?, ?>) customers.get(0);
        assertThat(((Number) karim.get("balance")).doubleValue()).isEqualTo(180.0);
        var karimId = ((Number) karim.get("id")).longValue();
        var collected = call(HttpMethod.POST, "/api/books/customers/" + karimId + "/payments", seller, Map.of("amount", 80, "paymentMethod", "BKASH"));
        assertThat(collected.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        // Statement: newest first, each line with the balance after it
        var statement = call(HttpMethod.GET, "/api/books/customers/" + karimId, seller, null).getBody();
        var lines = (List<?>) statement.get("lines");
        assertThat(lines).hasSize(2);
        assertThat(((Number) ((Map<?, ?>) lines.get(0)).get("balance")).doubleValue()).isEqualTo(100.0);
        assertThat(call(HttpMethod.GET, "/api/books/customers/" + karimId, customer, null).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        // A purchase can be edited any time, even after some of it sold: 4 → 5 at ৳120 (৳600). Stock 3 → 4, cost (3×116 − 4×120 + 5×120) / 4 = 117
        var purchaseId = ((Number) ((Map<?, ?>) bought.getBody().get("purchase")).get("id")).longValue();
        var itemId = ((Map<?, ?>) ((List<?>) bought.getBody().get("items")).get(0)).get("id");
        var editedBuy = call(HttpMethod.PUT, "/api/books/purchases/" + purchaseId, seller, Map.of(
                "items", List.of(Map.of("id", itemId, "quantity", 5, "unitCost", 120)), "paymentMethod", "CASH"));
        assertThat(((Number) ((Map<?, ?>) editedBuy.getBody().get("purchase")).get("total")).doubleValue()).isEqualTo(600.0);
        assertThat(stock(listingId)).isEqualTo(4);
        assertThat(jdbc.queryForObject("select cost_price from listings where id = ?", Double.class, listingId)).isEqualTo(117.0);
        assertBatchesMatchStock();
        // The low-stock alert came on its own when the sale took stock from 5 to 3, below its level of 4
        assertThat(http.exchange("/api/notifications", HttpMethod.GET, auth(seller), List.class).getBody().toString()).contains("Low stock");

        // Today's summary. Sales: ৳300 online + ৳280 in the shop (the voided sale doesn't count).
        // Cost: 2 × 100 online + 2 × 116 in the shop = ৳432. Count corrections at cost: +2 found (−200), −4 lost (+400) = ৳200 loss.
        // Profit: 580 − 432 − 24 commission − 50 expenses − 200 stock loss = −126.
        var today = java.time.LocalDate.now(java.time.ZoneId.of("Asia/Dhaka"));
        var summary = call(HttpMethod.GET, "/api/books/summary?from=" + today + "&to=" + today, seller, null).getBody();
        assertThat(((Number) summary.get("sales")).doubleValue()).isEqualTo(580.0);
        assertThat(((Number) summary.get("discounts")).doubleValue()).isEqualTo(20.0);
        assertThat(((Number) summary.get("costOfGoods")).doubleValue()).isEqualTo(432.0);
        assertThat(((Number) summary.get("stockLoss")).doubleValue()).isEqualTo(200.0);
        assertThat(((Number) summary.get("netProfit")).doubleValue()).isEqualTo(-126.0);
        assertThat(((Number) summary.get("soldOnCredit")).doubleValue()).isEqualTo(180.0);
        assertThat(((Number) summary.get("customersOwe")).doubleValue()).isEqualTo(100.0);
        // Money by method: cash in = ৳100 at the counter + ৳300 COD; cash out = ৳600 stock + ৳50 expense; bKash in ৳80
        var methods = new java.util.HashMap<Object, Map<?, ?>>();
        ((List<?>) summary.get("byMethod")).forEach(m -> methods.put(((Map<?, ?>) m).get("method"), (Map<?, ?>) m));
        assertThat(((Number) methods.get("CASH").get("moneyIn")).doubleValue()).isEqualTo(400.0);
        assertThat(((Number) methods.get("CASH").get("moneyOut")).doubleValue()).isEqualTo(650.0);
        assertThat(((Number) methods.get("BKASH").get("moneyIn")).doubleValue()).isEqualTo(80.0);
        var ledger = http.exchange("/api/books/ledger?from=" + today + "&to=" + today, HttpMethod.GET, auth(seller), List.class).getBody();
        assertThat(ledger.stream().map(e -> ((Map<?, ?>) e).get("kind")).distinct().toList())
                .contains("SALE", "ORDER", "RECEIVED", "PURCHASE", "EXPENSE");
        // A payment entered by mistake is voided and the due comes back
        call(HttpMethod.POST, "/api/books/payments/" + id(collected) + "/void", seller, null);
        var after = (Map<?, ?>) call(HttpMethod.GET, "/api/books/customers/" + karimId, seller, null).getBody().get("customer");
        assertThat(((Number) after.get("balance")).doubleValue()).isEqualTo(180.0);
        // A shipment carries its own costs (counted as expenses) and can reprice its products
        var withCost = call(HttpMethod.POST, "/api/books/purchases/" + purchaseId + "/costs", seller, Map.of("category", "TRANSPORT", "amount", 30, "paymentMethod", "CASH"));
        assertThat(withCost.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat((List<?>) withCost.getBody().get("costs")).hasSize(1);
        var repriced = http.exchange("/api/books/purchases/" + purchaseId + "/prices", HttpMethod.PUT,
                new HttpEntity<>(List.of(Map.of("listingId", listingId, "price", 160)), auth(seller).getHeaders()), Map.class);
        assertThat(((Number) ((Map<?, ?>) ((List<?>) repriced.getBody().get("items")).get(0)).get("price")).doubleValue()).isEqualTo(160.0);
        assertThat(call(HttpMethod.POST, "/api/books/purchases/" + purchaseId + "/costs", customer, Map.of("category", "TRANSPORT", "amount", 30, "paymentMethod", "CASH"))
                .getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        // Deleting a purchase is always allowed: its 5 come off stock, which stops at 0 (4 were left), and its money stops counting
        assertThat(call(HttpMethod.DELETE, "/api/books/purchases/" + purchaseId, seller, null).getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        assertThat(stock(listingId)).isZero();
        assertThat(http.exchange("/api/books/purchases", HttpMethod.GET, auth(seller), List.class).getBody()).isEmpty();
        assertThat(jdbc.queryForObject("select count(*) from expenses where purchase_id = ?", Integer.class, purchaseId)).isZero(); // its costs went with it
        // A product can be removed from the shop (history stays) and comes back when stocked again
        assertThat(call(HttpMethod.DELETE, "/api/listings/" + listingId, seller, null).getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        assertThat(http.exchange("/api/listings/me", HttpMethod.GET, auth(seller), List.class).getBody()).isEmpty();
        assertThat(call(HttpMethod.DELETE, "/api/listings/" + listingId, customer, null).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        call(HttpMethod.PUT, "/api/listings", seller, listingBody);
        assertThat(http.exchange("/api/listings/me", HttpMethod.GET, auth(seller), List.class).getBody()).hasSize(1);
        assertThat(stock(listingId)).isEqualTo(2);
        assertBatchesMatchStock();

        // "Not original? Full refund": customer claims, admin refunds even though the payment was already released
        var claim = call(HttpMethod.POST, "/api/claims", customer, Map.of("orderId", orderId, "reason", "NOT_ORIGINAL",
                "details", "Tastes like a different variety", "evidenceUrl", "https://example.com/photo.jpg"));
        assertThat(claim.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(call(HttpMethod.POST, "/api/claims", customer, Map.of("orderId", orderId, "reason", "DAMAGED", "details", "again"))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(call(HttpMethod.POST, "/api/claims/" + id(claim) + "/decision", seller, Map.of("refund", true, "note", "x"))
                .getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(call(HttpMethod.POST, "/api/claims/" + id(claim) + "/decision", admin, Map.of("refund", true, "note", "Batch not Himsagar"))
                .getBody().get("status")).isEqualTo("REFUNDED");
        assertThat(jdbc.queryForObject("select status from payments where order_id = ?", String.class, orderId)).isEqualTo("REFUNDED");
        var sellerViews = http.exchange("/api/orders/seller", HttpMethod.GET, auth(seller), List.class).getBody();
        var sellerView = (Map<?, ?>) sellerViews.get(sellerViews.size() - 1);
        assertThat(((Map<?, ?>) sellerView.get("claim")).get("status")).isEqualTo("REFUNDED");

        // Settlement: we refunded a COD order whose cash the seller holds, so the seller now owes all ৳300
        var balances = http.exchange("/api/orders/balances", HttpMethod.GET, auth(admin), List.class).getBody();
        assertThat(((Number) ((Map<?, ?>) balances.get(0)).get("amount")).doubleValue()).isEqualTo(-300.0);
        var settled = call(HttpMethod.POST, "/api/orders/settlements", admin, Map.of("sellerId", id(shop), "reference", "TRX123"));
        assertThat(((Number) settled.getBody().get("amount")).doubleValue()).isEqualTo(-300.0);
        assertThat(call(HttpMethod.POST, "/api/orders/settlements", admin, Map.of("sellerId", id(shop), "reference", "TRX124"))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT); // nothing left to settle
        assertThat(http.exchange("/api/audit", HttpMethod.GET, auth(admin), List.class).getBody()).isNotEmpty();

        // Public shop page: no login, no address or coordinates; exact location is staff-only
        var page = http.getForObject("/api/catalog/shops/" + id(shop), Map.class);
        assertThat(page.get("shopName")).isEqualTo("Ctg Mango House 2");
        assertThat(page).doesNotContainKeys("address", "lat", "lng");
        assertThat(call(HttpMethod.GET, "/api/sellers/" + id(shop), customer, null).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);

        // Suspension hides the shop from customers; reinstating brings it back; a pending shop can't be reinstated
        var shopId = id(shop);
        assertThat(call(HttpMethod.POST, "/api/sellers/" + shopId + "/suspension", seller, Map.of("suspended", true))
                .getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(call(HttpMethod.POST, "/api/sellers/" + shopId + "/suspension", admin, Map.of("suspended", true))
                .getBody().get("status")).isEqualTo("SUSPENDED");
        assertThat(http.getForObject("/api/catalog/products/nearby?lat=22.34&lng=91.815", List.class)).isEmpty();
        assertThat(http.getForEntity("/api/catalog/shops/" + shopId, Map.class).getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
        assertThat(call(HttpMethod.POST, "/api/sellers/" + shopId + "/suspension", admin, Map.of("suspended", false))
                .getBody().get("status")).isEqualTo("VERIFIED");
        assertThat(call(HttpMethod.POST, "/api/sellers/" + shopId + "/suspension", admin, Map.of("suspended", false))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);

        // Expired goods are never sold: 3 arrive already past their date beside the 2 good ones
        var yesterday = java.time.LocalDate.now(java.time.ZoneId.of("Asia/Dhaka")).minusDays(1).toString();
        assertThat(call(HttpMethod.POST, "/api/books/purchases", seller, Map.of(
                "items", List.of(Map.of("productId", productId, "quantity", 3, "unitCost", 100, "expiresOn", yesterday)), "paymentMethod", "CASH")).getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(stock(listingId)).isEqualTo(5);
        assertThat(call(HttpMethod.POST, "/api/shop-sales", seller, Map.of("items", List.of(Map.of("listingId", listingId, "quantity", 3, "unitPrice", 150)), "paymentMethod", "CASH"))
                .getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(call(HttpMethod.POST, "/api/orders", customer, order(listingId, 3)).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(stock(listingId)).isEqualTo(5); // the refused sales changed nothing
        catalogService.writeOffExpired(); // the nightly job takes them off the shelf
        assertThat(stock(listingId)).isEqualTo(2);
        assertBatchesMatchStock();
        assertThat(http.exchange("/api/notifications", HttpMethod.GET, auth(seller), List.class).getBody().toString()).contains("Expired: ");

        // The seller adds a photo and details to their offer; customers can read them, nobody else can change them
        var photo = new org.springframework.core.io.ByteArrayResource(new byte[]{1, 2, 3}) { @Override public String getFilename() { return "mango.html"; } };
        var part = new HttpHeaders();
        part.setContentType(MediaType.IMAGE_JPEG);
        var form = new org.springframework.util.LinkedMultiValueMap<String, Object>();
        form.add("file", new HttpEntity<>(photo, part));
        var formHeaders = new HttpHeaders();
        formHeaders.setContentType(MediaType.MULTIPART_FORM_DATA);
        formHeaders.setBearerAuth(seller);
        var uploaded = http.postForEntity("/api/uploads", new HttpEntity<>(form, formHeaders), Map.class);
        assertThat(uploaded.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var photoUrl = (String) uploaded.getBody().get("url");
        assertThat(photoUrl).startsWith("/uploads/").endsWith(".jpg"); // named by us, never by the client's file name
        assertThat(http.getForEntity(photoUrl, byte[].class).getBody()).hasSize(3);
        part.setContentType(MediaType.TEXT_HTML);
        assertThat(http.postForEntity("/api/uploads", new HttpEntity<>(form, formHeaders), Map.class).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        var details = Map.of("description", "Picked this week", "ingredients", "Mango", "imageUrls", List.of(photoUrl));
        assertThat(call(HttpMethod.PUT, "/api/listings/" + listingId + "/details", seller, details).getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(call(HttpMethod.PUT, "/api/listings/" + listingId + "/details", customer, details).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(call(HttpMethod.PUT, "/api/listings/" + listingId + "/details", seller, Map.of("imageUrls", List.of("javascript:alert(1)"))).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        var shown = http.getForObject("/api/catalog/listings/" + listingId, Map.class);
        assertThat(shown.get("ingredients")).isEqualTo("Mango");
        assertThat(shown.get("imageUrls")).isEqualTo(List.of(photoUrl));
        assertThat(shown).doesNotContainKeys("costPrice", "stock");
        assertThat(((Map<?, ?>) http.getForObject("/api/catalog/products/" + productId + "/offers", List.class).get(0)).get("hasDetails")).isEqualTo(true);

        // A shipment can be just a product and a quantity. Without a price it is in stock but not on sale; pricing it puts it on sale
        var lychee = call(HttpMethod.POST, "/api/catalog/products", admin, Map.of("categoryId", id(cat), "name", "Lychee"));
        var quick = call(HttpMethod.POST, "/api/books/purchases", seller, Map.of(
                "items", List.of(Map.of("productId", id(lychee), "quantity", 10, "unit", "KG")), "paymentMethod", "CASH"));
        assertThat(quick.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(((Number) ((Map<?, ?>) quick.getBody().get("purchase")).get("total")).doubleValue()).isZero();
        var quickLine = (Map<?, ?>) ((List<?>) quick.getBody().get("items")).get(0);
        assertThat(quickLine.get("price")).isNull();
        assertThat(quickLine.get("unitCost")).isNull();
        var lycheeListing = ((Number) quickLine.get("listingId")).longValue();
        assertThat(http.getForObject("/api/catalog/products/" + id(lychee) + "/offers", List.class)).isEmpty();
        assertThat(call(HttpMethod.POST, "/api/orders", customer, order(lycheeListing, 1)).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        var quickId = ((Number) ((Map<?, ?>) quick.getBody().get("purchase")).get("id")).longValue();
        // the quantity can be corrected before any cost is known: 10 → 12 kg, still no cost
        var recountedQty = call(HttpMethod.PUT, "/api/books/purchases/" + quickId, seller, Map.of(
                "items", List.of(Map.of("id", quickLine.get("id"), "quantity", 12)), "paymentMethod", "CASH"));
        assertThat(recountedQty.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(((Map<?, ?>) ((List<?>) recountedQty.getBody().get("items")).get(0)).get("unitCost")).isNull();
        assertThat(stock(lycheeListing)).isEqualTo(12);
        call(HttpMethod.PUT, "/api/books/purchases/" + quickId, seller, Map.of(
                "items", List.of(Map.of("id", quickLine.get("id"), "quantity", 10)), "paymentMethod", "CASH"));
                // later, from the shipment: the cost (the bill becomes ৳800), then the price
        var costed = call(HttpMethod.PUT, "/api/books/purchases/" + quickId, seller, Map.of(
                "items", List.of(Map.of("id", quickLine.get("id"), "quantity", 10, "unitCost", 80)), "paymentMethod", "CASH"));
        assertThat(((Number) ((Map<?, ?>) costed.getBody().get("purchase")).get("total")).doubleValue()).isEqualTo(800.0);
        assertThat(jdbc.queryForObject("select cost_price from listings where id = ?", Double.class, lycheeListing)).isEqualTo(80.0);
        http.exchange("/api/books/purchases/" + quickId + "/prices", HttpMethod.PUT,
                new HttpEntity<>(List.of(Map.of("listingId", lycheeListing, "price", 120)), auth(seller).getHeaders()), Map.class);
        assertThat(http.getForObject("/api/catalog/products/" + id(lychee) + "/offers", List.class)).hasSize(1);
        assertBatchesMatchStock();

        // Stock already in the shop can be recounted in another unit: 10 kg at ৳80 become 20 packs at ৳40, priced again per pack
        var recounted = call(HttpMethod.POST, "/api/listings/" + lycheeListing + "/unit", seller, Map.of("unit", "PACK", "perOld", 2, "price", 70));
        assertThat(recounted.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(recounted.getBody().get("unit")).isEqualTo("PACK");
        assertThat(((Number) recounted.getBody().get("stock")).doubleValue()).isEqualTo(20.0);
        assertThat(((Number) recounted.getBody().get("costPrice")).doubleValue()).isEqualTo(40.0);
        assertThat(((Number) recounted.getBody().get("price")).doubleValue()).isEqualTo(70.0);
        assertBatchesMatchStock();
        var recountedLine = (Map<?, ?>) ((List<?>) ((Map<?, ?>) http.exchange("/api/books/purchases", HttpMethod.GET, auth(seller), List.class).getBody().get(0)).get("items")).get(0);
        assertThat(((Number) recountedLine.get("quantity")).doubleValue()).isEqualTo(20.0);
        assertThat(call(HttpMethod.POST, "/api/listings/" + lycheeListing + "/unit", customer, Map.of("unit", "KG", "perOld", 1, "price", 70)).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);

        // Another customer's token can't see this order
        assertThat(call(HttpMethod.GET, "/api/orders/" + orderId, admin, null).getStatusCode())
                .isEqualTo(HttpStatus.FORBIDDEN); // admin lacks CUSTOMER role

        // Create shop from the login page: owner and shop together, or neither
        var newShop = new java.util.HashMap<String, Object>(Map.of("shopName", "Bagha Fruits", "address", "Bagha", "upazila", "Bagha", "district", "Rajshahi",
                "lat", 24.19, "lng", 88.84, "deliveryRadiusM", 5000, "nidNumber", "1234567890", // NID already used by Ctg Mango House
                "tinNumber", "123456789012", "mobileBankingProvider", "NAGAD"));
        newShop.put("mobileBankingNumber", "01755555555");
        var signUp = new java.util.HashMap<String, Object>(Map.of("ownerName", "Rahim", "phone", "01755555555",
                "email", "rahim@example.com", "password", "password123", "shop", newShop));
        assertThat(call(HttpMethod.POST, "/api/sellers/register", null, signUp).getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
        assertThat(jdbc.queryForObject("select count(*) from users where phone = '01755555555'", Integer.class)).isZero(); // rolled back
        newShop.put("tinNumber", "12345"); // a TIN is 12 digits
        newShop.put("nidNumber", "9876543210");
        assertThat(call(HttpMethod.POST, "/api/sellers/register", null, signUp).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        newShop.put("tinNumber", "123456789012");
        newShop.remove("nidNumber"); // NID, TIN and trade licence are asked for but not required yet
        newShop.put("tradeLicenceNumber", "TRAD/DNCC/012345/2026");
        newShop.put("tradeLicenceExpiry", "2027-06-30");
        var opened = call(HttpMethod.POST, "/api/sellers/register", null, signUp);
        assertThat(opened.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(opened.getBody().get("status")).isEqualTo("PENDING");
        var owner = login("01755555555");
        var ownShop = call(HttpMethod.GET, "/api/sellers/me", owner, null).getBody();
        assertThat(ownShop.get("tinNumber")).isEqualTo("123456789012");
        assertThat(ownShop.get("nidNumber")).isNull();
        assertThat(ownShop.get("tradeLicenceNumber")).isEqualTo("TRAD/DNCC/012345/2026");
        assertThat(ownShop.get("tradeLicenceExpiry")).isEqualTo("2027-06-30");
        assertThat(ownShop.get("district")).isEqualTo("Rajshahi");

        // Staff verify a pending shop straight from the seller list, without a documents link
        var ownShopId = ((Number) ownShop.get("id")).longValue();
        var direct = "/api/verifications/shops/" + ownShopId + "/decision";
        assertThat(call(HttpMethod.POST, direct, owner, Map.of("approve", true)).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(call(HttpMethod.POST, direct, admin, Map.of("approve", false)).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST); // reject needs a note
        assertThat(call(HttpMethod.POST, direct, admin, Map.of("approve", true)).getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(call(HttpMethod.GET, "/api/sellers/me", owner, null).getBody().get("status")).isEqualTo("VERIFIED");
        assertThat(call(HttpMethod.GET, "/api/verifications/me", owner, null).getBody().get("status")).isEqualTo("APPROVED");
        assertThat(call(HttpMethod.POST, direct, admin, Map.of("approve", true)).getStatusCode()).isEqualTo(HttpStatus.CONFLICT); // already verified

        // Priced by weight: crates on the shelf, price per kg, each sale weighed (crates aren't all the same weight)
        var weighedBuy = call(HttpMethod.POST, "/api/books/purchases", owner, Map.of("paymentMethod", "CASH", "items", List.of(Map.of(
                "productId", id(lychee), "quantity", 10, "unitCost", 1500, "price", 90, "unit", "CRATE", "priceUnit", "KG"))));
        assertThat(weighedBuy.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        var weighedListing = ((Number) ((Map<?, ?>) ((List<?>) weighedBuy.getBody().get("items")).get(0)).get("listingId")).longValue();
        assertThat(jdbc.queryForObject("select price_unit from listings where id = ?", String.class, weighedListing)).isEqualTo("KG");
        var noWeight = Map.of("listingId", weighedListing, "quantity", 2, "unitPrice", 90);
        assertThat(call(HttpMethod.POST, "/api/shop-sales", owner, Map.of("items", List.of(noWeight), "paymentMethod", "CASH")).getStatusCode())
                .isEqualTo(HttpStatus.BAD_REQUEST);
        var weighedSale = call(HttpMethod.POST, "/api/shop-sales", owner, Map.of("paymentMethod", "CASH",
                "items", List.of(Map.of("listingId", weighedListing, "quantity", 2, "weight", 37.5, "unitPrice", 90))));
        assertThat(weighedSale.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(((Number) ((Map<?, ?>) weighedSale.getBody().get("sale")).get("total")).doubleValue()).isEqualTo(3375.0); // 37.5 kg × ৳90
        assertThat(jdbc.queryForObject("select stock from listings where id = ?", Double.class, weighedListing)).isEqualTo(8.0); // crates
        var weighedLine = (Map<?, ?>) ((List<?>) weighedSale.getBody().get("items")).get(0);
        assertThat(weighedLine.get("priceUnit")).isEqualTo("KG");
        assertThat(((Number) weighedLine.get("weight")).doubleValue()).isEqualTo(37.5);
        assertThat(call(HttpMethod.POST, "/api/orders", customer, order(weighedListing, 1)).getStatusCode()).isEqualTo(HttpStatus.CONFLICT); // not online
        assertBatchesMatchStock();

        // Admin deletes a shop: the owner's account and everything that is theirs go, other people stay
        var oldShopId = id(shop);
        assertThat(jdbc.queryForObject("select count(*) from orders where seller_id = ?", Integer.class, oldShopId)).isPositive();
        assertThat(call(HttpMethod.DELETE, "/api/sellers/" + oldShopId, seller, null).getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(call(HttpMethod.DELETE, "/api/sellers/" + oldShopId, admin, null).getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
        assertThat(jdbc.queryForObject("select count(*) from users where phone = '01711111111'", Integer.class)).isZero();
        for (var table : List.of("listings", "orders", "shop_sales", "customers", "purchases", "expenses", "payouts", "claims", "reviews")) {
            assertThat(jdbc.queryForObject("select count(*) from " + table + " where seller_id = ?", Integer.class, oldShopId)).as(table).isZero();
        }
        assertThat(jdbc.queryForObject("select count(*) from users where phone in ('01722222222', '01733333333', '01755555555')", Integer.class)).isEqualTo(3);
        assertThat(jdbc.queryForObject("select count(*) from audit_log where action = 'ACCOUNT_DELETED'", Integer.class)).isEqualTo(1);
        assertThat(call(HttpMethod.DELETE, "/api/sellers/" + oldShopId, admin, null).getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }

    // ---------- helpers ----------

    private void register(String phone, String role) {
        var body = new java.util.HashMap<String, Object>(Map.of("phone", phone, "name", "Test " + role, "password", "password123", "role", role));
        if (role.equals("SELLER")) {
            // a seller account needs an email
            assertThat(call(HttpMethod.POST, "/api/auth/register", null, body).getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
            body.put("email", "seller" + phone + "@example.com");
        }
        var r = call(HttpMethod.POST, "/api/auth/register", null, body);
        assertThat(r.getStatusCode()).isEqualTo(HttpStatus.CREATED);
    }

    private String login(String phone) {
        var r = call(HttpMethod.POST, "/api/auth/login", null, Map.of("login", phone, "password", "password123"));
        return (String) r.getBody().get("token");
    }

    private Map<String, Object> order(long listingId, int qty) {
        return Map.of("items", List.of(Map.of("listingId", listingId, "quantity", qty)),
                "deliveryAddress", "Nasirabad, Chattogram", "paymentMethod", "COD");
    }

    private ResponseEntity<Map> status(String token, long orderId, String status) {
        return call(HttpMethod.POST, "/api/orders/" + orderId + "/status", token, Map.of("status", status));
    }

    private List<?> offers(long productId, double lat, double lng) {
        return http.getForObject("/api/catalog/products/{id}/offers?lat={lat}&lng={lng}", List.class, productId, lat, lng);
    }

    private int stock(long listingId) {
        return jdbc.queryForObject("select stock from listings where id = ?", Integer.class, listingId);
    }

    private static long id(ResponseEntity<Map> r) {
        return ((Number) r.getBody().get("id")).longValue();
    }

    private static HttpEntity<Void> auth(String token) {
        var headers = new HttpHeaders();
        headers.setBearerAuth(token);
        return new HttpEntity<>(headers);
    }

    private ResponseEntity<Map> call(HttpMethod method, String url, String token, Object body) {
        var headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);
        if (token != null) headers.setBearerAuth(token);
        return http.exchange(url, method, new HttpEntity<>(body, headers), Map.class);
    }
}
