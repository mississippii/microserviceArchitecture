package com.marketplace.catalog;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.Setter;

/** Shared product ("আম", "Pant"). A variety is a product with a parent: হিমসাগর under আম, Chino under Pant. Sellers offer it through Listings. */
@Entity
@Table(name = "products")
@Getter
@Setter
public class Product {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long categoryId;
    @Column(name = "parent_id")
    private Long parentId; // set on a variety

    @JsonIgnore
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "parent_id", insertable = false, updatable = false)
    private Product parent;

    @Getter(AccessLevel.NONE)
    private String name; // stored short: "হিমসাগর" on a variety
    private String description;
    private String originRegion;
    private String imageUrl;

    /** The name as shown everywhere (API, receipts, notifications): "আম - হিমসাগর" for a variety. */
    public String getName() {
        return parent == null ? name : parent.name + " - " + name;
    }

    /** The stored name only: "হিমসাগর". */
    @JsonIgnore
    public String getOwnName() {
        return name;
    }
}
