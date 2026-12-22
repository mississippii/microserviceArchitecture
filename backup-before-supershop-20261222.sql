--
-- PostgreSQL database dump
--

-- Dumped from database version 16.4 (Debian 16.4-1.pgdg110+2)
-- Dumped by pg_dump version 16.4 (Debian 16.4-1.pgdg110+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: addresses; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.addresses (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    label character varying(30) NOT NULL,
    recipient_name character varying(100) NOT NULL,
    phone character varying(11) NOT NULL,
    address character varying(300) NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT addresses_phone_check CHECK (((phone)::text ~ '^01[3-9]\d{8}$'::text))
);


ALTER TABLE public.addresses OWNER TO veer;

--
-- Name: addresses_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.addresses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.addresses_id_seq OWNER TO veer;

--
-- Name: addresses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.addresses_id_seq OWNED BY public.addresses.id;


--
-- Name: audit_log; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.audit_log (
    id bigint NOT NULL,
    actor_id bigint,
    action character varying(50) NOT NULL,
    entity character varying(30) NOT NULL,
    entity_id bigint NOT NULL,
    details character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.audit_log OWNER TO veer;

--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.audit_log_id_seq OWNER TO veer;

--
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.audit_log_id_seq OWNED BY public.audit_log.id;


--
-- Name: cart_items; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.cart_items (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    listing_id bigint NOT NULL,
    quantity integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT cart_items_quantity_check CHECK (((quantity >= 1) AND (quantity <= 1000)))
);


ALTER TABLE public.cart_items OWNER TO veer;

--
-- Name: cart_items_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.cart_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cart_items_id_seq OWNER TO veer;

--
-- Name: cart_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.cart_items_id_seq OWNED BY public.cart_items.id;


--
-- Name: categories; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.categories (
    id bigint NOT NULL,
    name character varying(100) NOT NULL,
    image_url character varying(500),
    parent_id bigint,
    commission_rate numeric(4,2) DEFAULT 8 NOT NULL,
    CONSTRAINT categories_commission_rate_check CHECK (((commission_rate >= (0)::numeric) AND (commission_rate <= (30)::numeric))),
    CONSTRAINT categories_not_own_parent CHECK (((parent_id IS NULL) OR (parent_id <> id)))
);


ALTER TABLE public.categories OWNER TO veer;

--
-- Name: categories_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categories_id_seq OWNER TO veer;

--
-- Name: categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.categories_id_seq OWNED BY public.categories.id;


--
-- Name: claims; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.claims (
    id bigint NOT NULL,
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    seller_id bigint NOT NULL,
    reason character varying(20) NOT NULL,
    details character varying(1000) NOT NULL,
    evidence_url character varying(500),
    status character varying(20) DEFAULT 'OPEN'::character varying NOT NULL,
    resolution_note character varying(500),
    reviewer_id bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    resolved_at timestamp with time zone,
    CONSTRAINT claims_check CHECK ((((status)::text = 'OPEN'::text) = (resolved_at IS NULL))),
    CONSTRAINT claims_reason_check CHECK (((reason)::text = ANY ((ARRAY['NOT_ORIGINAL'::character varying, 'NOT_AS_DESCRIBED'::character varying, 'DAMAGED'::character varying])::text[]))),
    CONSTRAINT claims_status_check CHECK (((status)::text = ANY ((ARRAY['OPEN'::character varying, 'REFUNDED'::character varying, 'REJECTED'::character varying])::text[])))
);


ALTER TABLE public.claims OWNER TO veer;

--
-- Name: claims_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.claims_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.claims_id_seq OWNER TO veer;

--
-- Name: claims_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.claims_id_seq OWNED BY public.claims.id;


--
-- Name: customer_payments; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.customer_payments (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    amount numeric(12,2) NOT NULL,
    payment_method character varying(10) NOT NULL,
    note character varying(200),
    voided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT party_payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT party_payments_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['CASH'::character varying, 'BKASH'::character varying, 'NAGAD'::character varying, 'ROCKET'::character varying, 'CARD'::character varying, 'BANK'::character varying])::text[])))
);


ALTER TABLE public.customer_payments OWNER TO veer;

--
-- Name: customers; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.customers (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    phone character varying(11),
    address character varying(300),
    opening_balance numeric(12,2) DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT parties_phone_check CHECK (((phone)::text ~ '^01[3-9]\d{8}$'::text))
);


ALTER TABLE public.customers OWNER TO veer;

--
-- Name: expenses; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.expenses (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    category character varying(20) NOT NULL,
    amount numeric(12,2) NOT NULL,
    note character varying(200),
    spent_on date NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    payment_method character varying(10) DEFAULT 'CASH'::character varying NOT NULL,
    purchase_id bigint,
    CONSTRAINT expenses_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT expenses_category_check CHECK (((category)::text = ANY ((ARRAY['RENT'::character varying, 'TRANSPORT'::character varying, 'PACKAGING'::character varying, 'SALARY'::character varying, 'UTILITIES'::character varying, 'MARKETING'::character varying, 'OTHER'::character varying])::text[]))),
    CONSTRAINT expenses_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['CASH'::character varying, 'BKASH'::character varying, 'NAGAD'::character varying, 'ROCKET'::character varying, 'CARD'::character varying, 'BANK'::character varying])::text[])))
);


ALTER TABLE public.expenses OWNER TO veer;

--
-- Name: expenses_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.expenses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.expenses_id_seq OWNER TO veer;

--
-- Name: expenses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.expenses_id_seq OWNED BY public.expenses.id;


--
-- Name: flyway_schema_history; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.flyway_schema_history (
    installed_rank integer NOT NULL,
    version character varying(50),
    description character varying(200) NOT NULL,
    type character varying(20) NOT NULL,
    script character varying(1000) NOT NULL,
    checksum integer,
    installed_by character varying(100) NOT NULL,
    installed_on timestamp without time zone DEFAULT now() NOT NULL,
    execution_time integer NOT NULL,
    success boolean NOT NULL
);


ALTER TABLE public.flyway_schema_history OWNER TO veer;

--
-- Name: listings; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.listings (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    product_id bigint NOT NULL,
    price numeric(12,2),
    stock numeric(12,3) NOT NULL,
    source_note character varying(500),
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    cost_price numeric(12,2),
    unit character varying(10) DEFAULT 'PCS'::character varying NOT NULL,
    reorder_level numeric(12,3),
    deleted_at timestamp with time zone,
    description character varying(2000),
    ingredients character varying(2000),
    image_urls text[] DEFAULT '{}'::text[] NOT NULL,
    video_url character varying(500),
    price_unit character varying(10),
    CONSTRAINT listings_cost_price_check CHECK ((cost_price >= (0)::numeric)),
    CONSTRAINT listings_price_check CHECK ((price > (0)::numeric)),
    CONSTRAINT listings_price_unit_check CHECK (((price_unit)::text = ANY ((ARRAY['PCS'::character varying, 'KG'::character varying, 'LITRE'::character varying, 'DOZEN'::character varying, 'BOX'::character varying, 'CRATE'::character varying, 'BAG'::character varying, 'PACK'::character varying])::text[]))),
    CONSTRAINT listings_priced_to_sell CHECK (((price IS NOT NULL) OR (NOT active))),
    CONSTRAINT listings_reorder_level_check CHECK ((reorder_level >= (0)::numeric)),
    CONSTRAINT listings_stock_check CHECK ((stock >= (0)::numeric)),
    CONSTRAINT listings_unit_check CHECK (((unit)::text = ANY ((ARRAY['PCS'::character varying, 'KG'::character varying, 'LITRE'::character varying, 'DOZEN'::character varying, 'BOX'::character varying, 'CRATE'::character varying, 'BAG'::character varying, 'PACK'::character varying])::text[])))
);


ALTER TABLE public.listings OWNER TO veer;

--
-- Name: listings_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.listings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.listings_id_seq OWNER TO veer;

--
-- Name: listings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.listings_id_seq OWNED BY public.listings.id;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    title character varying(150) NOT NULL,
    body character varying(500),
    link character varying(200),
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.notifications OWNER TO veer;

--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.notifications_id_seq OWNER TO veer;

--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- Name: order_events; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.order_events (
    id bigint NOT NULL,
    order_id bigint NOT NULL,
    status character varying(20) NOT NULL,
    actor_id bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT order_events_status_check CHECK (((status)::text = ANY ((ARRAY['PLACED'::character varying, 'ACCEPTED'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[])))
);


ALTER TABLE public.order_events OWNER TO veer;

--
-- Name: order_events_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.order_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_events_id_seq OWNER TO veer;

--
-- Name: order_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.order_events_id_seq OWNED BY public.order_events.id;


--
-- Name: order_items; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.order_items (
    id bigint NOT NULL,
    order_id bigint NOT NULL,
    listing_id bigint NOT NULL,
    quantity integer NOT NULL,
    unit_price numeric(12,2) NOT NULL,
    unit_cost numeric(12,2),
    CONSTRAINT order_items_quantity_check CHECK ((quantity > 0)),
    CONSTRAINT order_items_unit_price_check CHECK ((unit_price > (0)::numeric))
);


ALTER TABLE public.order_items OWNER TO veer;

--
-- Name: order_items_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.order_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_items_id_seq OWNER TO veer;

--
-- Name: order_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.order_items_id_seq OWNED BY public.order_items.id;


--
-- Name: orders; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.orders (
    id bigint NOT NULL,
    customer_id bigint NOT NULL,
    seller_id bigint NOT NULL,
    status character varying(20) DEFAULT 'PLACED'::character varying NOT NULL,
    total numeric(12,2) NOT NULL,
    delivery_address character varying(300) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    recipient_name character varying(100),
    recipient_phone character varying(11),
    commission_amount numeric(12,2) DEFAULT 0 NOT NULL,
    payout_id bigint,
    CONSTRAINT orders_commission_amount_check CHECK ((commission_amount >= (0)::numeric)),
    CONSTRAINT orders_status_check CHECK (((status)::text = ANY ((ARRAY['PLACED'::character varying, 'ACCEPTED'::character varying, 'SHIPPED'::character varying, 'DELIVERED'::character varying, 'CANCELLED'::character varying])::text[]))),
    CONSTRAINT orders_total_check CHECK ((total > (0)::numeric))
);


ALTER TABLE public.orders OWNER TO veer;

--
-- Name: orders_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.orders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.orders_id_seq OWNER TO veer;

--
-- Name: orders_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.orders_id_seq OWNED BY public.orders.id;


--
-- Name: parties_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.parties_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.parties_id_seq OWNER TO veer;

--
-- Name: parties_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.parties_id_seq OWNED BY public.customers.id;


--
-- Name: party_payments_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.party_payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.party_payments_id_seq OWNER TO veer;

--
-- Name: party_payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.party_payments_id_seq OWNED BY public.customer_payments.id;


--
-- Name: payments; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.payments (
    id bigint NOT NULL,
    order_id bigint NOT NULL,
    method character varying(20) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    amount numeric(12,2) NOT NULL,
    gateway_ref character varying(100),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT payments_method_check CHECK (((method)::text = ANY ((ARRAY['COD'::character varying, 'BKASH'::character varying, 'NAGAD'::character varying, 'CARD'::character varying])::text[]))),
    CONSTRAINT payments_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'HELD'::character varying, 'RELEASED'::character varying, 'REFUNDED'::character varying])::text[])))
);


ALTER TABLE public.payments OWNER TO veer;

--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.payments_id_seq OWNER TO veer;

--
-- Name: payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.payments_id_seq OWNED BY public.payments.id;


--
-- Name: payouts; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.payouts (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    amount numeric(12,2) NOT NULL,
    order_count integer NOT NULL,
    reference character varying(100) NOT NULL,
    created_by bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT payouts_order_count_check CHECK ((order_count > 0))
);


ALTER TABLE public.payouts OWNER TO veer;

--
-- Name: payouts_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.payouts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.payouts_id_seq OWNER TO veer;

--
-- Name: payouts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.payouts_id_seq OWNED BY public.payouts.id;


--
-- Name: product_requests; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.product_requests (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    name character varying(200) NOT NULL,
    category_id bigint,
    note character varying(500),
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    product_id bigint,
    admin_note character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT product_requests_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'APPROVED'::character varying, 'REJECTED'::character varying])::text[])))
);


ALTER TABLE public.product_requests OWNER TO veer;

--
-- Name: product_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.product_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_requests_id_seq OWNER TO veer;

--
-- Name: product_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.product_requests_id_seq OWNED BY public.product_requests.id;


--
-- Name: products; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.products (
    id bigint NOT NULL,
    category_id bigint NOT NULL,
    name character varying(200) NOT NULL,
    description character varying(2000),
    origin_region character varying(100),
    image_url character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    parent_id bigint,
    CONSTRAINT products_not_own_parent CHECK (((parent_id IS NULL) OR (parent_id <> id)))
);


ALTER TABLE public.products OWNER TO veer;

--
-- Name: products_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.products_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.products_id_seq OWNER TO veer;

--
-- Name: products_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.products_id_seq OWNED BY public.products.id;


--
-- Name: purchase_items; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.purchase_items (
    id bigint NOT NULL,
    purchase_id bigint NOT NULL,
    listing_id bigint NOT NULL,
    quantity numeric(12,3) NOT NULL,
    unit_cost numeric(12,2),
    batch_id bigint,
    CONSTRAINT purchase_items_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT purchase_items_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE public.purchase_items OWNER TO veer;

--
-- Name: purchase_items_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.purchase_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.purchase_items_id_seq OWNER TO veer;

--
-- Name: purchase_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.purchase_items_id_seq OWNED BY public.purchase_items.id;


--
-- Name: purchases; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.purchases (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    total numeric(12,2) NOT NULL,
    payment_method character varying(10) NOT NULL,
    note character varying(200),
    cancelled_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT purchases_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['CASH'::character varying, 'BKASH'::character varying, 'NAGAD'::character varying, 'ROCKET'::character varying, 'CARD'::character varying, 'BANK'::character varying])::text[]))),
    CONSTRAINT purchases_total_check CHECK ((total >= (0)::numeric))
);


ALTER TABLE public.purchases OWNER TO veer;

--
-- Name: purchases_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.purchases_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.purchases_id_seq OWNER TO veer;

--
-- Name: purchases_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.purchases_id_seq OWNED BY public.purchases.id;


--
-- Name: reviews; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.reviews (
    id bigint NOT NULL,
    order_id bigint NOT NULL,
    customer_id bigint NOT NULL,
    seller_id bigint NOT NULL,
    rating smallint NOT NULL,
    comment character varying(1000),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT reviews_rating_check CHECK (((rating >= 1) AND (rating <= 5)))
);


ALTER TABLE public.reviews OWNER TO veer;

--
-- Name: reviews_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.reviews_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.reviews_id_seq OWNER TO veer;

--
-- Name: reviews_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.reviews_id_seq OWNED BY public.reviews.id;


--
-- Name: sellers; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.sellers (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    shop_name character varying(150) NOT NULL,
    address character varying(300) NOT NULL,
    lat double precision NOT NULL,
    lng double precision NOT NULL,
    location public.geography(Point,4326) GENERATED ALWAYS AS ((public.st_setsrid(public.st_makepoint(lng, lat), 4326))::public.geography) STORED,
    delivery_radius_m integer DEFAULT 5000 NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    quality_score numeric(5,2) DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    nid_number character varying(17),
    mobile_banking_provider character varying(10),
    mobile_banking_number character varying(11),
    bank_name character varying(100),
    bank_account_name character varying(100),
    bank_account_number character varying(30),
    bank_branch character varying(100),
    tin_number character varying(12),
    trade_licence_number character varying(50),
    trade_licence_expiry date,
    upazila character varying(100),
    district character varying(100),
    CONSTRAINT sellers_bank_complete CHECK ((((bank_account_number IS NULL) AND (bank_name IS NULL) AND (bank_account_name IS NULL)) OR ((bank_account_number IS NOT NULL) AND (bank_name IS NOT NULL) AND (bank_account_name IS NOT NULL)))),
    CONSTRAINT sellers_delivery_radius_m_check CHECK (((delivery_radius_m >= 100) AND (delivery_radius_m <= 100000))),
    CONSTRAINT sellers_lat_check CHECK (((lat >= ('-90'::integer)::double precision) AND (lat <= (90)::double precision))),
    CONSTRAINT sellers_lng_check CHECK (((lng >= ('-180'::integer)::double precision) AND (lng <= (180)::double precision))),
    CONSTRAINT sellers_mobile_format CHECK (((mobile_banking_number)::text ~ '^01[3-9]\d{8}$'::text)),
    CONSTRAINT sellers_mobile_pair CHECK (((mobile_banking_provider IS NULL) = (mobile_banking_number IS NULL))),
    CONSTRAINT sellers_mobile_provider CHECK (((mobile_banking_provider)::text = ANY ((ARRAY['BKASH'::character varying, 'NAGAD'::character varying, 'ROCKET'::character varying])::text[]))),
    CONSTRAINT sellers_nid_format CHECK (((nid_number)::text ~ '^(\d{10}|\d{13}|\d{17})$'::text)),
    CONSTRAINT sellers_payout_required CHECK (((mobile_banking_number IS NOT NULL) OR (bank_account_number IS NOT NULL))),
    CONSTRAINT sellers_quality_score_check CHECK (((quality_score >= (0)::numeric) AND (quality_score <= (100)::numeric))),
    CONSTRAINT sellers_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'VERIFIED'::character varying, 'SUSPENDED'::character varying])::text[]))),
    CONSTRAINT sellers_tin_number_check CHECK (((tin_number)::text ~ '^[0-9]{12}$'::text))
);


ALTER TABLE public.sellers OWNER TO veer;

--
-- Name: sellers_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.sellers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sellers_id_seq OWNER TO veer;

--
-- Name: sellers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.sellers_id_seq OWNED BY public.sellers.id;


--
-- Name: shop_sale_items; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.shop_sale_items (
    id bigint NOT NULL,
    sale_id bigint NOT NULL,
    listing_id bigint NOT NULL,
    quantity numeric(12,3) NOT NULL,
    unit_price numeric(12,2) NOT NULL,
    unit_cost numeric(12,2),
    weight numeric(12,3),
    CONSTRAINT shop_sale_items_quantity_check CHECK (((quantity > (0)::numeric) AND (quantity <= (100000)::numeric))),
    CONSTRAINT shop_sale_items_unit_price_check CHECK ((unit_price >= (0)::numeric)),
    CONSTRAINT shop_sale_items_weight_check CHECK ((weight > (0)::numeric))
);


ALTER TABLE public.shop_sale_items OWNER TO veer;

--
-- Name: shop_sale_items_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.shop_sale_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.shop_sale_items_id_seq OWNER TO veer;

--
-- Name: shop_sale_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.shop_sale_items_id_seq OWNED BY public.shop_sale_items.id;


--
-- Name: shop_sales; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.shop_sales (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    buyer_name character varying(100),
    buyer_phone character varying(11),
    payment_method character varying(10) NOT NULL,
    total numeric(12,2) NOT NULL,
    voided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    channel character varying(10) DEFAULT 'OFFLINE'::character varying NOT NULL,
    customer_id bigint,
    discount numeric(12,2) DEFAULT 0 NOT NULL,
    paid numeric(12,2) NOT NULL,
    CONSTRAINT shop_sales_buyer_phone_check CHECK (((buyer_phone)::text ~ '^01[3-9]\d{8}$'::text)),
    CONSTRAINT shop_sales_channel_check CHECK (((channel)::text = ANY ((ARRAY['OFFLINE'::character varying, 'ONLINE'::character varying])::text[]))),
    CONSTRAINT shop_sales_discount_check CHECK ((discount >= (0)::numeric)),
    CONSTRAINT shop_sales_due_needs_customer CHECK (((customer_id IS NOT NULL) OR (paid = total))),
    CONSTRAINT shop_sales_paid CHECK (((paid >= (0)::numeric) AND (paid <= total))),
    CONSTRAINT shop_sales_payment_method_check CHECK (((payment_method)::text = ANY ((ARRAY['CASH'::character varying, 'BKASH'::character varying, 'NAGAD'::character varying, 'ROCKET'::character varying, 'CARD'::character varying, 'BANK'::character varying])::text[]))),
    CONSTRAINT shop_sales_total_check CHECK ((total >= (0)::numeric))
);


ALTER TABLE public.shop_sales OWNER TO veer;

--
-- Name: shop_sales_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.shop_sales_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.shop_sales_id_seq OWNER TO veer;

--
-- Name: shop_sales_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.shop_sales_id_seq OWNED BY public.shop_sales.id;


--
-- Name: stock_allocations; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.stock_allocations (
    id bigint NOT NULL,
    batch_id bigint NOT NULL,
    ref_kind character varying(10) NOT NULL,
    ref_id bigint NOT NULL,
    quantity numeric(12,3) NOT NULL,
    unit_price numeric(12,2) NOT NULL,
    CONSTRAINT stock_allocations_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT stock_allocations_ref_kind_check CHECK (((ref_kind)::text = ANY ((ARRAY['ORDER'::character varying, 'SHOP_SALE'::character varying])::text[])))
);


ALTER TABLE public.stock_allocations OWNER TO veer;

--
-- Name: stock_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.stock_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.stock_allocations_id_seq OWNER TO veer;

--
-- Name: stock_allocations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.stock_allocations_id_seq OWNED BY public.stock_allocations.id;


--
-- Name: stock_batches; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.stock_batches (
    id bigint NOT NULL,
    listing_id bigint NOT NULL,
    received numeric(12,3) NOT NULL,
    remaining numeric(12,3) NOT NULL,
    unit_cost numeric(12,2),
    expires_on date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT stock_batches_received_check CHECK ((received >= (0)::numeric)),
    CONSTRAINT stock_batches_remaining_check CHECK ((remaining >= (0)::numeric))
);


ALTER TABLE public.stock_batches OWNER TO veer;

--
-- Name: stock_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.stock_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.stock_batches_id_seq OWNER TO veer;

--
-- Name: stock_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.stock_batches_id_seq OWNED BY public.stock_batches.id;


--
-- Name: stock_movements; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.stock_movements (
    id bigint NOT NULL,
    listing_id bigint NOT NULL,
    change numeric(12,3) NOT NULL,
    reason character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    unit_cost numeric(12,2),
    note character varying(200),
    CONSTRAINT stock_movements_change_check CHECK ((change <> (0)::numeric)),
    CONSTRAINT stock_movements_reason_check CHECK (((reason)::text = ANY ((ARRAY['RESTOCK'::character varying, 'ADJUSTMENT'::character varying, 'SALE'::character varying, 'CANCELLED'::character varying, 'SHOP_SALE'::character varying, 'SHOP_SALE_VOID'::character varying, 'PURCHASE_CANCEL'::character varying])::text[]))),
    CONSTRAINT stock_movements_unit_cost_check CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE public.stock_movements OWNER TO veer;

--
-- Name: stock_movements_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.stock_movements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.stock_movements_id_seq OWNER TO veer;

--
-- Name: stock_movements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.stock_movements_id_seq OWNED BY public.stock_movements.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    phone character varying(20),
    name character varying(100) NOT NULL,
    password_hash character varying(100) NOT NULL,
    role character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    email character varying(255),
    CONSTRAINT users_phone_or_email CHECK (((phone IS NOT NULL) OR (email IS NOT NULL))),
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['CUSTOMER'::character varying, 'SELLER'::character varying, 'ADMIN'::character varying, 'VERIFIER'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO veer;

--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO veer;

--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: verification_requests; Type: TABLE; Schema: public; Owner: veer
--

CREATE TABLE public.verification_requests (
    id bigint NOT NULL,
    seller_id bigint NOT NULL,
    document_url character varying(500),
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    reviewer_id bigint,
    note character varying(500),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT verification_requests_status_check CHECK (((status)::text = ANY ((ARRAY['PENDING'::character varying, 'APPROVED'::character varying, 'REJECTED'::character varying])::text[])))
);


ALTER TABLE public.verification_requests OWNER TO veer;

--
-- Name: verification_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: veer
--

CREATE SEQUENCE public.verification_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.verification_requests_id_seq OWNER TO veer;

--
-- Name: verification_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: veer
--

ALTER SEQUENCE public.verification_requests_id_seq OWNED BY public.verification_requests.id;


--
-- Name: addresses id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.addresses ALTER COLUMN id SET DEFAULT nextval('public.addresses_id_seq'::regclass);


--
-- Name: audit_log id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.audit_log ALTER COLUMN id SET DEFAULT nextval('public.audit_log_id_seq'::regclass);


--
-- Name: cart_items id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.cart_items ALTER COLUMN id SET DEFAULT nextval('public.cart_items_id_seq'::regclass);


--
-- Name: categories id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.categories ALTER COLUMN id SET DEFAULT nextval('public.categories_id_seq'::regclass);


--
-- Name: claims id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims ALTER COLUMN id SET DEFAULT nextval('public.claims_id_seq'::regclass);


--
-- Name: customer_payments id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customer_payments ALTER COLUMN id SET DEFAULT nextval('public.party_payments_id_seq'::regclass);


--
-- Name: customers id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customers ALTER COLUMN id SET DEFAULT nextval('public.parties_id_seq'::regclass);


--
-- Name: expenses id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.expenses ALTER COLUMN id SET DEFAULT nextval('public.expenses_id_seq'::regclass);


--
-- Name: listings id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.listings ALTER COLUMN id SET DEFAULT nextval('public.listings_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- Name: order_events id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_events ALTER COLUMN id SET DEFAULT nextval('public.order_events_id_seq'::regclass);


--
-- Name: order_items id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_items ALTER COLUMN id SET DEFAULT nextval('public.order_items_id_seq'::regclass);


--
-- Name: orders id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.orders ALTER COLUMN id SET DEFAULT nextval('public.orders_id_seq'::regclass);


--
-- Name: payments id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payments ALTER COLUMN id SET DEFAULT nextval('public.payments_id_seq'::regclass);


--
-- Name: payouts id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payouts ALTER COLUMN id SET DEFAULT nextval('public.payouts_id_seq'::regclass);


--
-- Name: product_requests id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.product_requests ALTER COLUMN id SET DEFAULT nextval('public.product_requests_id_seq'::regclass);


--
-- Name: products id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.products ALTER COLUMN id SET DEFAULT nextval('public.products_id_seq'::regclass);


--
-- Name: purchase_items id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchase_items ALTER COLUMN id SET DEFAULT nextval('public.purchase_items_id_seq'::regclass);


--
-- Name: purchases id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchases ALTER COLUMN id SET DEFAULT nextval('public.purchases_id_seq'::regclass);


--
-- Name: reviews id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews ALTER COLUMN id SET DEFAULT nextval('public.reviews_id_seq'::regclass);


--
-- Name: sellers id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.sellers ALTER COLUMN id SET DEFAULT nextval('public.sellers_id_seq'::regclass);


--
-- Name: shop_sale_items id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sale_items ALTER COLUMN id SET DEFAULT nextval('public.shop_sale_items_id_seq'::regclass);


--
-- Name: shop_sales id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sales ALTER COLUMN id SET DEFAULT nextval('public.shop_sales_id_seq'::regclass);


--
-- Name: stock_allocations id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_allocations ALTER COLUMN id SET DEFAULT nextval('public.stock_allocations_id_seq'::regclass);


--
-- Name: stock_batches id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_batches ALTER COLUMN id SET DEFAULT nextval('public.stock_batches_id_seq'::regclass);


--
-- Name: stock_movements id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_movements ALTER COLUMN id SET DEFAULT nextval('public.stock_movements_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: verification_requests id; Type: DEFAULT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.verification_requests ALTER COLUMN id SET DEFAULT nextval('public.verification_requests_id_seq'::regclass);


--
-- Data for Name: addresses; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.addresses (id, user_id, label, recipient_name, phone, address, is_default, created_at) FROM stdin;
\.


--
-- Data for Name: audit_log; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.audit_log (id, actor_id, action, entity, entity_id, details, created_at) FROM stdin;
1	2	SELLER_VERIFIED	seller	1	\N	2026-11-16 12:50:11.298562+00
2	2	SELLER_VERIFIED	seller	2	\N	2026-12-21 20:20:50.23528+00
3	2	ACCOUNT_DELETED	seller	2	Raisa Store	2026-12-21 20:26:50.714605+00
4	2	SELLER_VERIFIED	seller	3	\N	2026-12-21 20:30:36.574639+00
\.


--
-- Data for Name: cart_items; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.cart_items (id, user_id, listing_id, quantity, created_at) FROM stdin;
\.


--
-- Data for Name: categories; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.categories (id, name, image_url, parent_id, commission_rate) FROM stdin;
1	Artisan Craft	/categories/artisan-craft.webp	\N	8.00
2	Fashion	/categories/fashion.webp	\N	8.00
3	Vegetables	/categories/vegetables.webp	\N	8.00
4	Fruits	/categories/fruits.webp	\N	8.00
5	Baby Care	/categories/baby-care.webp	\N	8.00
6	Grocery	/categories/grocery.webp	\N	8.00
7	Spices	/categories/spices.webp	\N	8.00
8	Meat & Fish	/categories/fish.webp	\N	8.00
\.


--
-- Data for Name: claims; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.claims (id, order_id, customer_id, seller_id, reason, details, evidence_url, status, resolution_note, reviewer_id, created_at, resolved_at) FROM stdin;
\.


--
-- Data for Name: customer_payments; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.customer_payments (id, seller_id, customer_id, amount, payment_method, note, voided_at, created_at) FROM stdin;
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.customers (id, seller_id, name, phone, address, opening_balance, created_at) FROM stdin;
\.


--
-- Data for Name: expenses; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.expenses (id, seller_id, category, amount, note, spent_on, created_at, payment_method, purchase_id) FROM stdin;
\.


--
-- Data for Name: flyway_schema_history; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.flyway_schema_history (installed_rank, version, description, type, script, checksum, installed_by, installed_on, execution_time, success) FROM stdin;
1	1	init	SQL	V1__init.sql	-155956670	veer	2026-11-16 18:37:15.827824	761	t
2	2	user email login	SQL	V2__user_email_login.sql	1355990382	veer	2026-11-16 18:37:16.643416	23	t
3	3	category image	SQL	V3__category_image.sql	-632821306	veer	2026-11-16 18:37:16.694488	10	t
4	4	category groups	SQL	V4__category_groups.sql	1432081058	veer	2026-11-16 18:37:16.719397	3	t
5	5	claims	SQL	V5__claims.sql	-185771727	veer	2026-11-16 18:37:16.73774	41	t
6	6	business tables	SQL	V6__business_tables.sql	873969362	veer	2026-11-16 18:37:16.794551	230	t
7	7	shop sales	SQL	V7__shop_sales.sql	-785037465	veer	2026-11-16 18:37:17.05199	67	t
8	8	stock units	SQL	V8__stock_units.sql	1136697528	veer	2026-11-16 18:37:17.15156	94	t
9	9	product varieties	SQL	V9__product_varieties.sql	475984468	veer	2026-11-16 18:37:17.27815	19	t
10	10	shop sale channel	SQL	V10__shop_sale_channel.sql	-1868839505	veer	2026-11-16 18:37:17.325846	7	t
11	11	seller books	SQL	V11__seller_books.sql	-949829223	veer	2026-11-16 18:37:17.363504	129	t
12	12	no suppliers	SQL	V12__no_suppliers.sql	-2067958768	veer	2026-11-16 18:37:17.522482	25	t
13	13	product photos	SQL	V13__product_photos.sql	229417685	veer	2026-11-16 18:37:17.561179	5	t
14	14	fruits photo	SQL	V14__fruits_photo.sql	449267535	veer	2026-11-16 18:37:17.580438	2	t
15	15	category mix photos	SQL	V15__category_mix_photos.sql	-192643665	veer	2026-11-16 18:37:17.591911	3	t
16	16	shipment costs	SQL	V16__shipment_costs.sql	1010139084	veer	2026-11-16 18:37:17.604082	14	t
17	17	stock batches	SQL	V17__stock_batches.sql	-1131285263	veer	2026-11-16 18:37:17.631063	58	t
18	18	listing details	SQL	V18__listing_details.sql	547392821	veer	2026-11-16 18:37:17.704581	4	t
19	19	price and cost later	SQL	V19__price_and_cost_later.sql	-1656632340	veer	2026-11-16 18:37:17.725854	5	t
20	20	group photos	SQL	V20__group_photos.sql	-521148761	veer	2026-11-16 18:37:17.745339	3	t
21	21	fashion group	SQL	V21__fashion_group.sql	-1550859931	veer	2026-11-16 18:37:17.762023	3	t
22	22	catalogue seed	SQL	V22__catalogue_seed.sql	-1526114990	veer	2026-11-16 19:03:51.179034	18	t
23	23	variety short names	SQL	V23__variety_short_names.sql	745571799	veer	2026-11-16 19:03:51.236269	3	t
24	24	english product names	SQL	V24__english_product_names.sql	-961336045	veer	2026-11-16 19:13:39.433054	21	t
25	25	proper english names	SQL	V25__proper_english_names.sql	2035078641	veer	2026-12-22 01:54:09.155444	26	t
26	26	seller tin	SQL	V26__seller_tin.sql	1524698856	veer	2026-12-22 01:57:47.446313	21	t
27	27	shop licences	SQL	V27__shop_licences.sql	1462271826	veer	2026-12-22 02:14:01.817722	13	t
28	28	verify in person	SQL	V28__verify_in_person.sql	-1848431925	veer	2026-12-22 02:20:28.169281	8	t
29	29	account deletion	SQL	V29__account_deletion.sql	127625012	veer	2026-12-22 02:26:04.629858	105	t
30	30	price by weight	SQL	V30__price_by_weight.sql	1791672371	veer	2026-12-22 02:49:29.559724	11	t
\.


--
-- Data for Name: listings; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.listings (id, seller_id, product_id, price, stock, source_note, active, created_at, cost_price, unit, reorder_level, deleted_at, description, ingredients, image_urls, video_url, price_unit) FROM stdin;
2	3	78	1800.00	5.000	\N	t	2026-12-21 20:36:21.607003+00	1400.00	CRATE	\N	\N	\N	\N	{}	\N	\N
3	3	103	60.00	3.000	\N	t	2026-12-21 20:49:53.070922+00	1000.00	CRATE	\N	\N	\N	\N	{}	\N	KG
1	3	79	90.00	199.000	\N	t	2026-12-21 20:36:21.607003+00	75.00	KG	\N	\N	\N	\N	{}	\N	\N
\.


--
-- Data for Name: notifications; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.notifications (id, user_id, title, body, link, read_at, created_at) FROM stdin;
3	4	Your shop is verified	You can now add products and start selling.	/seller	2026-12-21 20:33:49.949793+00	2026-12-21 20:30:36.581626+00
\.


--
-- Data for Name: order_events; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.order_events (id, order_id, status, actor_id, created_at) FROM stdin;
\.


--
-- Data for Name: order_items; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.order_items (id, order_id, listing_id, quantity, unit_price, unit_cost) FROM stdin;
\.


--
-- Data for Name: orders; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.orders (id, customer_id, seller_id, status, total, delivery_address, created_at, recipient_name, recipient_phone, commission_amount, payout_id) FROM stdin;
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.payments (id, order_id, method, status, amount, gateway_ref, created_at) FROM stdin;
\.


--
-- Data for Name: payouts; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.payouts (id, seller_id, amount, order_count, reference, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: product_requests; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.product_requests (id, seller_id, name, category_id, note, status, product_id, admin_note, created_at) FROM stdin;
\.


--
-- Data for Name: products; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.products (id, category_id, name, description, origin_region, image_url, created_at, parent_id) FROM stdin;
1	6	Wheat Flour	\N	\N	/products/atta.webp	2026-11-16 12:43:44.35677+00	\N
2	8	Climbing Perch	\N	\N	/products/climbing_perch.webp	2026-11-16 12:43:44.35677+00	\N
7	4	Mandarin Orange	\N	\N	/products/orange.webp	2026-11-16 12:43:44.35677+00	\N
64	8	Spiny Eel	\N	\N	/products/baim.webp	2026-11-16 12:43:44.35677+00	\N
74	1	Bamboo and Cane Basket	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
3	7	Bay Leaf	\N	\N	/products/bay_leaf.webp	2026-11-16 12:43:44.35677+00	\N
4	4	Banana	\N	\N	/products/banana.webp	2026-11-16 12:43:44.35677+00	\N
5	7	Cumin	\N	\N	/products/cumin.webp	2026-11-16 12:43:44.35677+00	\N
6	5	Baby Lotion	\N	\N	/products/baby_lotion.webp	2026-11-16 12:43:44.35677+00	\N
8	6	Ghee	\N	Sirajganj	/products/ghee.webp	2026-11-16 12:43:44.35677+00	\N
18	8	Beef	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
104	6	Sundarbans Wild	\N	Sundarbans	/products/honey.webp	2026-11-16 12:43:44.365146+00	33
77	4	Katimon	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
78	4	BARI-4	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
79	4	Amrapali	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
80	4	Kalmi	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
81	6	Brown Rice	\N	\N	/products/rice.webp	2026-11-16 12:43:44.365146+00	69
82	3	Granola	\N	\N	/products/potato.webp	2026-11-16 12:43:44.365146+00	13
83	4	Haribhanga	\N	Rangpur	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
84	4	Himsagar	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
85	4	Ajwa	\N	Saudi Arabia	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
86	3	Diamond	\N	\N	/products/potato.webp	2026-11-16 12:43:44.365146+00	13
87	6	Lychee	\N	\N	/products/honey.webp	2026-11-16 12:43:44.365146+00	33
88	6	Mustard Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.365146+00	34
89	4	Gopalbhog	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
90	4	Langra	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
91	4	Mabroom	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
92	4	Safawi	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
93	4	China-3	\N	Dinajpur	/products/lychee.webp	2026-11-16 12:43:44.365146+00	67
94	4	Mariam	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
95	4	Bombai	\N	Dinajpur	/products/lychee.webp	2026-11-16 12:43:44.365146+00	67
97	4	Madraji	\N	Dinajpur	/products/lychee.webp	2026-11-16 12:43:44.365146+00	67
98	6	Olive Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.365146+00	34
99	6	Nazirshail	\N	\N	/products/rice.webp	2026-11-16 12:43:44.365146+00	69
100	6	Sunflower Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.365146+00	34
101	6	Miniket	\N	\N	/products/rice.webp	2026-11-16 12:43:44.365146+00	69
102	4	Medjool	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
103	4	Kazi	\N	Barishal	/products/guava.webp	2026-11-16 12:43:44.365146+00	29
105	6	Coconut Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.365146+00	34
106	4	Ambar	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
107	6	Peanut	\N	\N	/products/peanut.webp	2026-11-16 12:43:44.365146+00	32
108	6	Basmati	\N	\N	/products/rice.webp	2026-11-16 12:43:44.365146+00	69
117	4	Strawberry	\N	\N	\N	2026-11-16 13:10:34.374753+00	\N
109	4	Thai	\N	Barishal	/products/guava.webp	2026-11-16 12:43:44.365146+00	29
110	4	Sukkari	\N	\N	/products/dates.webp	2026-11-16 12:43:44.365146+00	52
112	6	Black Cumin	\N	\N	/products/honey.webp	2026-11-16 12:43:44.365146+00	33
113	6	Chinigura	\N	\N	/products/rice.webp	2026-11-16 12:43:44.365146+00	69
114	4	Fazli	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.365146+00	68
115	6	Soybean Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.365146+00	34
116	6	Mustard	\N	\N	/products/honey.webp	2026-11-16 12:43:44.365146+00	33
96	6	Cashew	\N	\N	/products/cashew.webp	2026-11-16 12:43:44.365146+00	32
111	6	Almond	\N	\N	/products/almond.webp	2026-11-16 12:43:44.365146+00	32
9	3	Tomato	\N	\N	/products/tomato.webp	2026-11-16 12:43:44.35677+00	\N
10	4	Papaya	\N	\N	/products/papaya.webp	2026-11-16 12:43:44.35677+00	\N
11	6	Sugar	\N	\N	/products/sugar.webp	2026-11-16 12:43:44.35677+00	\N
12	7	Chilli Powder	\N	\N	/products/chilli_powder.webp	2026-11-16 12:43:44.35677+00	\N
13	3	Potato	\N	\N	/products/potato.webp	2026-11-16 12:43:44.35677+00	\N
15	3	Green Chilli	\N	\N	/products/green_chilli.webp	2026-11-16 12:43:44.35677+00	\N
16	3	Cauliflower	\N	\N	/products/cauliflower.webp	2026-11-16 12:43:44.35677+00	\N
17	4	Grapes	\N	\N	/products/grape.webp	2026-11-16 12:43:44.35677+00	\N
21	3	Ginger	\N	\N	/products/ginger.webp	2026-11-16 12:43:44.35677+00	\N
23	2	Jamdani Saree	\N	Narayanganj	\N	2026-11-16 12:43:44.35677+00	\N
24	3	Broccoli	\N	\N	/products/broccoli.webp	2026-11-16 12:43:44.35677+00	\N
25	3	Carrot	\N	\N	/products/carrot.webp	2026-11-16 12:43:44.35677+00	\N
27	3	Snake Gourd	\N	\N	/products/snake_gourd.webp	2026-11-16 12:43:44.35677+00	\N
29	4	Guava	\N	Barishal	/products/guava.webp	2026-11-16 12:43:44.35677+00	\N
30	3	Bitter Gourd	\N	\N	/products/bitter_gourd.webp	2026-11-16 12:43:44.35677+00	\N
32	6	Nuts	\N	\N	/products/peanut.webp	2026-11-16 12:43:44.35677+00	\N
33	6	Honey	\N	\N	/products/honey.webp	2026-11-16 12:43:44.35677+00	\N
35	8	Hilsa	\N	Chandpur	/products/hilsa.webp	2026-11-16 12:43:44.35677+00	\N
36	7	Coriander Seeds	\N	\N	/products/coriander.webp	2026-11-16 12:43:44.35677+00	\N
38	7	Cumin Powder	\N	\N	/products/cumin_powder.webp	2026-11-16 12:43:44.35677+00	\N
39	7	Fenugreek	\N	\N	/products/fenugreek.webp	2026-11-16 12:43:44.35677+00	\N
40	3	Cabbage	\N	\N	/products/cabbage.webp	2026-11-16 12:43:44.35677+00	\N
42	7	Black Cumin	\N	\N	/products/black_cumin.webp	2026-11-16 12:43:44.35677+00	\N
43	7	Clove	\N	\N	/products/clove.webp	2026-11-16 12:43:44.35677+00	\N
44	5	Baby Shampoo	\N	\N	/products/baby_shampoo.webp	2026-11-16 12:43:44.35677+00	\N
45	7	Coriander Powder	\N	\N	/products/coriander_powder.webp	2026-11-16 12:43:44.35677+00	\N
46	3	Okra	\N	\N	/products/okra.webp	2026-11-16 12:43:44.35677+00	\N
47	4	Watermelon	\N	\N	/products/watermelon.webp	2026-11-16 12:43:44.35677+00	\N
48	7	Cardamom	\N	\N	/products/cardamom.webp	2026-11-16 12:43:44.35677+00	\N
50	3	Eggplant	\N	\N	/products/eggplant.webp	2026-11-16 12:43:44.35677+00	\N
52	4	Dates	\N	\N	/products/dates.webp	2026-11-16 12:43:44.35677+00	\N
53	1	Jute Bag	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
57	8	Catla	\N	\N	/products/catla.webp	2026-11-16 12:43:44.35677+00	\N
59	3	Bottle Gourd	\N	\N	/products/bottle_gourd.webp	2026-11-16 12:43:44.35677+00	\N
60	7	Black Pepper	\N	\N	/products/black_pepper.webp	2026-11-16 12:43:44.35677+00	\N
61	3	Cucumber	\N	\N	/products/cucumber.webp	2026-11-16 12:43:44.35677+00	\N
62	6	Chickpeas	\N	\N	/products/chickpea.webp	2026-11-16 12:43:44.35677+00	\N
63	5	Baby Powder	\N	\N	/products/baby_powder.webp	2026-11-16 12:43:44.35677+00	\N
65	4	Dragon Fruit	\N	\N	/products/dragon_fruit.webp	2026-11-16 12:43:44.35677+00	\N
66	3	Garlic	\N	\N	/products/garlic.webp	2026-11-16 12:43:44.35677+00	\N
67	4	Lychee	\N	Dinajpur	/products/lychee.webp	2026-11-16 12:43:44.35677+00	\N
68	4	Mango	\N	Rajshahi	/products/mango.webp	2026-11-16 12:43:44.35677+00	\N
69	6	Rice	\N	\N	/products/rice.webp	2026-11-16 12:43:44.35677+00	\N
70	7	Cinnamon	\N	\N	/products/cinnamon.webp	2026-11-16 12:43:44.35677+00	\N
71	3	Pointed Gourd	\N	\N	/products/pointed_gourd.webp	2026-11-16 12:43:44.35677+00	\N
72	4	Pineapple	\N	Madhupur	/products/pineapple.webp	2026-11-16 12:43:44.35677+00	\N
73	3	Pumpkin	\N	\N	/products/pumpkin.webp	2026-11-16 12:43:44.35677+00	\N
75	1	Clay Pot	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
76	5	Baby Oil	\N	\N	/products/baby_oil.webp	2026-11-16 12:43:44.35677+00	\N
14	4	Muskmelon	\N	\N	/products/melon.webp	2026-11-16 12:43:44.35677+00	\N
19	2	Cotton Towel	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
20	8	Wallago Catfish	\N	\N	/products/boal.webp	2026-11-16 12:43:44.35677+00	\N
22	1	Embroidered Quilt	\N	Jessore	\N	2026-11-16 12:43:44.35677+00	\N
26	5	Baby Feeding Bottle	\N	\N	/products/baby_bottle.webp	2026-11-16 12:43:44.35677+00	\N
28	3	Hill Cucumber	\N	Chittagong Hill Tracts	/products/marfa.webp	2026-11-16 12:43:44.35677+00	\N
31	8	Barramundi	\N	\N	/products/barramundi.webp	2026-11-16 12:43:44.35677+00	\N
34	6	Cooking Oil	\N	\N	/products/olive_oil.webp	2026-11-16 12:43:44.35677+00	\N
37	5	Baby Diapers	\N	\N	/products/diaper.webp	2026-11-16 12:43:44.35677+00	\N
41	4	Sweet Orange	\N	\N	/products/orange.webp	2026-11-16 12:43:44.35677+00	\N
49	2	Kurta	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
51	8	Free-range Chicken	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
54	1	Cane Floor Mat	\N	Sylhet	\N	2026-11-16 12:43:44.35677+00	\N
55	8	Goat Meat	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
56	2	Sarong	\N	\N	\N	2026-11-16 12:43:44.35677+00	\N
58	2	Handloom Saree	\N	Tangail	\N	2026-11-16 12:43:44.35677+00	\N
\.


--
-- Data for Name: purchase_items; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.purchase_items (id, purchase_id, listing_id, quantity, unit_cost, batch_id) FROM stdin;
1	1	1	200.000	75.00	1
2	1	2	5.000	1400.00	2
3	2	3	5.000	1000.00	3
\.


--
-- Data for Name: purchases; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.purchases (id, seller_id, total, payment_method, note, cancelled_at, created_at) FROM stdin;
1	3	22000.00	CASH	\N	\N	2026-12-21 20:36:21.610138+00
2	3	5000.00	CASH	\N	\N	2026-12-21 20:49:53.08257+00
\.


--
-- Data for Name: reviews; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.reviews (id, order_id, customer_id, seller_id, rating, comment, created_at) FROM stdin;
\.


--
-- Data for Name: sellers; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.sellers (id, user_id, shop_name, address, lat, lng, delivery_radius_m, status, quality_score, created_at, nid_number, mobile_banking_provider, mobile_banking_number, bank_name, bank_account_name, bank_account_number, bank_branch, tin_number, trade_licence_number, trade_licence_expiry, upazila, district) FROM stdin;
3	4	Raisa Store	Nimsar	21.38	24.8	5000	VERIFIED	0.00	2026-12-21 20:29:46.996818+00	1026191955	BKASH	01932590638	\N	\N	\N	\N	\N	\N	\N	Burichong	Cumilla
\.


--
-- Data for Name: shop_sale_items; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.shop_sale_items (id, sale_id, listing_id, quantity, unit_price, unit_cost, weight) FROM stdin;
1	1	1	1.000	90.00	75.00	\N
2	2	3	2.000	60.00	1000.00	41.500
3	3	3	1.000	60.00	1000.00	20.500
4	3	1	2.000	90.00	75.00	\N
\.


--
-- Data for Name: shop_sales; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.shop_sales (id, seller_id, buyer_name, buyer_phone, payment_method, total, voided_at, created_at, channel, customer_id, discount, paid) FROM stdin;
1	3	\N	\N	CASH	90.00	\N	2026-12-21 20:38:56.665537+00	OFFLINE	\N	0.00	90.00
2	3	\N	\N	CASH	2490.00	\N	2026-12-21 20:50:04.713535+00	OFFLINE	\N	0.00	2490.00
3	3	\N	\N	CASH	1410.00	2026-12-21 20:58:26.056241+00	2026-12-21 20:58:04.465185+00	OFFLINE	\N	0.00	1410.00
\.


--
-- Data for Name: spatial_ref_sys; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.spatial_ref_sys (srid, auth_name, auth_srid, srtext, proj4text) FROM stdin;
\.


--
-- Data for Name: stock_allocations; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.stock_allocations (id, batch_id, ref_kind, ref_id, quantity, unit_price) FROM stdin;
1	1	SHOP_SALE	1	1.000	90.00
2	3	SHOP_SALE	2	2.000	1245.00
\.


--
-- Data for Name: stock_batches; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.stock_batches (id, listing_id, received, remaining, unit_cost, expires_on, created_at) FROM stdin;
2	2	5.000	5.000	1400.00	\N	2026-12-21 20:36:21.778951+00
3	3	5.000	3.000	1000.00	\N	2026-12-21 20:49:53.189122+00
1	1	200.000	199.000	75.00	\N	2026-12-21 20:36:21.735542+00
\.


--
-- Data for Name: stock_movements; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.stock_movements (id, listing_id, change, reason, created_at, unit_cost, note) FROM stdin;
1	1	200.000	RESTOCK	2026-12-21 20:36:21.714785+00	75.00	Purchase #1
2	2	5.000	RESTOCK	2026-12-21 20:36:21.774729+00	1400.00	Purchase #1
3	1	-1.000	SHOP_SALE	2026-12-21 20:38:56.676601+00	\N	\N
4	3	5.000	RESTOCK	2026-12-21 20:49:53.180189+00	1000.00	Purchase #2
5	3	-2.000	SHOP_SALE	2026-12-21 20:50:04.731107+00	\N	\N
6	3	-1.000	SHOP_SALE	2026-12-21 20:58:04.470485+00	\N	\N
7	1	-2.000	SHOP_SALE	2026-12-21 20:58:04.482852+00	\N	\N
8	3	1.000	SHOP_SALE_VOID	2026-12-21 20:58:26.062082+00	\N	\N
9	1	2.000	SHOP_SALE_VOID	2026-12-21 20:58:26.076133+00	\N	\N
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.users (id, phone, name, password_hash, role, created_at, email) FROM stdin;
2	\N	Admin	$2a$10$v2GujovMCqHF0Zei9XSlB.mxY7rH1vibfRLzMsmyCWG/xV0zx2R46	ADMIN	2026-11-16 12:49:48.106017+00	veer.cuet@gmail.com
4	01932590638	Sirazul Islam	$2a$10$oQHPnxqrF5/ciZmQ/QQLYeZXIbgwG5SwtRiqzQN7vTuj5ZHQq9QwS	SELLER	2026-12-21 20:29:46.996818+00	hasantanvir313@gmail.com
\.


--
-- Data for Name: verification_requests; Type: TABLE DATA; Schema: public; Owner: veer
--

COPY public.verification_requests (id, seller_id, document_url, status, reviewer_id, note, created_at) FROM stdin;
3	3	https://drive.google.com/file/d/1SfebOLgo3JuL7En--eDFyc7p7SA9-kWf/view?usp=sharing	APPROVED	2	\N	2026-12-21 20:29:58.376113+00
\.


--
-- Name: addresses_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.addresses_id_seq', 1, false);


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 4, true);


--
-- Name: cart_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.cart_items_id_seq', 1, false);


--
-- Name: categories_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.categories_id_seq', 8, true);


--
-- Name: claims_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.claims_id_seq', 1, false);


--
-- Name: expenses_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.expenses_id_seq', 1, false);


--
-- Name: listings_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.listings_id_seq', 3, true);


--
-- Name: notifications_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.notifications_id_seq', 3, true);


--
-- Name: order_events_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.order_events_id_seq', 1, false);


--
-- Name: order_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.order_items_id_seq', 1, false);


--
-- Name: orders_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.orders_id_seq', 1, false);


--
-- Name: parties_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.parties_id_seq', 1, false);


--
-- Name: party_payments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.party_payments_id_seq', 1, false);


--
-- Name: payments_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.payments_id_seq', 1, false);


--
-- Name: payouts_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.payouts_id_seq', 1, false);


--
-- Name: product_requests_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.product_requests_id_seq', 1, false);


--
-- Name: products_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.products_id_seq', 117, true);


--
-- Name: purchase_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.purchase_items_id_seq', 3, true);


--
-- Name: purchases_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.purchases_id_seq', 2, true);


--
-- Name: reviews_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.reviews_id_seq', 1, false);


--
-- Name: sellers_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.sellers_id_seq', 3, true);


--
-- Name: shop_sale_items_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.shop_sale_items_id_seq', 4, true);


--
-- Name: shop_sales_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.shop_sales_id_seq', 3, true);


--
-- Name: stock_allocations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.stock_allocations_id_seq', 4, true);


--
-- Name: stock_batches_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.stock_batches_id_seq', 3, true);


--
-- Name: stock_movements_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.stock_movements_id_seq', 9, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.users_id_seq', 4, true);


--
-- Name: verification_requests_id_seq; Type: SEQUENCE SET; Schema: public; Owner: veer
--

SELECT pg_catalog.setval('public.verification_requests_id_seq', 3, true);


--
-- Name: addresses addresses_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_pkey PRIMARY KEY (id);


--
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);


--
-- Name: cart_items cart_items_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_pkey PRIMARY KEY (id);


--
-- Name: cart_items cart_items_user_id_listing_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_user_id_listing_id_key UNIQUE (user_id, listing_id);


--
-- Name: categories categories_name_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_name_key UNIQUE (name);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: claims claims_order_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_order_id_key UNIQUE (order_id);


--
-- Name: claims claims_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_pkey PRIMARY KEY (id);


--
-- Name: expenses expenses_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_pkey PRIMARY KEY (id);


--
-- Name: flyway_schema_history flyway_schema_history_pk; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.flyway_schema_history
    ADD CONSTRAINT flyway_schema_history_pk PRIMARY KEY (installed_rank);


--
-- Name: listings listings_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.listings
    ADD CONSTRAINT listings_pkey PRIMARY KEY (id);


--
-- Name: listings listings_seller_id_product_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.listings
    ADD CONSTRAINT listings_seller_id_product_id_key UNIQUE (seller_id, product_id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: order_events order_events_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_pkey PRIMARY KEY (id);


--
-- Name: order_items order_items_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_pkey PRIMARY KEY (id);


--
-- Name: orders orders_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (id);


--
-- Name: customers parties_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT parties_pkey PRIMARY KEY (id);


--
-- Name: customer_payments party_payments_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customer_payments
    ADD CONSTRAINT party_payments_pkey PRIMARY KEY (id);


--
-- Name: payments payments_order_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_order_id_key UNIQUE (order_id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: payouts payouts_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_pkey PRIMARY KEY (id);


--
-- Name: product_requests product_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.product_requests
    ADD CONSTRAINT product_requests_pkey PRIMARY KEY (id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: purchase_items purchase_items_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchase_items
    ADD CONSTRAINT purchase_items_pkey PRIMARY KEY (id);


--
-- Name: purchases purchases_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchases
    ADD CONSTRAINT purchases_pkey PRIMARY KEY (id);


--
-- Name: reviews reviews_order_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT reviews_order_id_key UNIQUE (order_id);


--
-- Name: reviews reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT reviews_pkey PRIMARY KEY (id);


--
-- Name: sellers sellers_nid_unique; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.sellers
    ADD CONSTRAINT sellers_nid_unique UNIQUE (nid_number);


--
-- Name: sellers sellers_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.sellers
    ADD CONSTRAINT sellers_pkey PRIMARY KEY (id);


--
-- Name: sellers sellers_user_id_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.sellers
    ADD CONSTRAINT sellers_user_id_key UNIQUE (user_id);


--
-- Name: shop_sale_items shop_sale_items_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sale_items
    ADD CONSTRAINT shop_sale_items_pkey PRIMARY KEY (id);


--
-- Name: shop_sales shop_sales_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sales
    ADD CONSTRAINT shop_sales_pkey PRIMARY KEY (id);


--
-- Name: stock_allocations stock_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_pkey PRIMARY KEY (id);


--
-- Name: stock_batches stock_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_batches
    ADD CONSTRAINT stock_batches_pkey PRIMARY KEY (id);


--
-- Name: stock_movements stock_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (id);


--
-- Name: users users_phone_key; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_phone_key UNIQUE (phone);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: verification_requests verification_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.verification_requests
    ADD CONSTRAINT verification_requests_pkey PRIMARY KEY (id);


--
-- Name: flyway_schema_history_s_idx; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX flyway_schema_history_s_idx ON public.flyway_schema_history USING btree (success);


--
-- Name: idx_addresses_one_default; Type: INDEX; Schema: public; Owner: veer
--

CREATE UNIQUE INDEX idx_addresses_one_default ON public.addresses USING btree (user_id) WHERE is_default;


--
-- Name: idx_addresses_user; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_addresses_user ON public.addresses USING btree (user_id);


--
-- Name: idx_audit_entity; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_audit_entity ON public.audit_log USING btree (entity, entity_id);


--
-- Name: idx_claims_open; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_claims_open ON public.claims USING btree (id) WHERE ((status)::text = 'OPEN'::text);


--
-- Name: idx_claims_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_claims_seller ON public.claims USING btree (seller_id);


--
-- Name: idx_customer_payments_customer; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_customer_payments_customer ON public.customer_payments USING btree (customer_id);


--
-- Name: idx_customers_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_customers_seller ON public.customers USING btree (seller_id);


--
-- Name: idx_expenses_purchase; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_expenses_purchase ON public.expenses USING btree (purchase_id);


--
-- Name: idx_expenses_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_expenses_seller ON public.expenses USING btree (seller_id, spent_on);


--
-- Name: idx_listings_product; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_listings_product ON public.listings USING btree (product_id) WHERE active;


--
-- Name: idx_notifications_user; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_notifications_user ON public.notifications USING btree (user_id, id DESC);


--
-- Name: idx_order_events_order; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_order_events_order ON public.order_events USING btree (order_id);


--
-- Name: idx_orders_customer; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_orders_customer ON public.orders USING btree (customer_id);


--
-- Name: idx_orders_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_orders_seller ON public.orders USING btree (seller_id);


--
-- Name: idx_orders_unsettled; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_orders_unsettled ON public.orders USING btree (seller_id) WHERE (payout_id IS NULL);


--
-- Name: idx_payouts_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_payouts_seller ON public.payouts USING btree (seller_id);


--
-- Name: idx_products_parent; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_products_parent ON public.products USING btree (parent_id);


--
-- Name: idx_purchase_items_purchase; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_purchase_items_purchase ON public.purchase_items USING btree (purchase_id);


--
-- Name: idx_purchases_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_purchases_seller ON public.purchases USING btree (seller_id, id DESC);


--
-- Name: idx_reviews_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_reviews_seller ON public.reviews USING btree (seller_id);


--
-- Name: idx_sellers_location; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_sellers_location ON public.sellers USING gist (location);


--
-- Name: idx_shop_sale_items_sale; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_shop_sale_items_sale ON public.shop_sale_items USING btree (sale_id);


--
-- Name: idx_shop_sales_customer; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_shop_sales_customer ON public.shop_sales USING btree (customer_id) WHERE (customer_id IS NOT NULL);


--
-- Name: idx_shop_sales_seller; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_shop_sales_seller ON public.shop_sales USING btree (seller_id, id DESC);


--
-- Name: idx_stock_allocations_batch; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_stock_allocations_batch ON public.stock_allocations USING btree (batch_id);


--
-- Name: idx_stock_allocations_ref; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_stock_allocations_ref ON public.stock_allocations USING btree (ref_kind, ref_id);


--
-- Name: idx_stock_batches_expiry; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_stock_batches_expiry ON public.stock_batches USING btree (expires_on) WHERE ((remaining > (0)::numeric) AND (expires_on IS NOT NULL));


--
-- Name: idx_stock_batches_open; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_stock_batches_open ON public.stock_batches USING btree (listing_id, id) WHERE (remaining > (0)::numeric);


--
-- Name: idx_stock_movements_listing; Type: INDEX; Schema: public; Owner: veer
--

CREATE INDEX idx_stock_movements_listing ON public.stock_movements USING btree (listing_id);


--
-- Name: uq_customers_phone; Type: INDEX; Schema: public; Owner: veer
--

CREATE UNIQUE INDEX uq_customers_phone ON public.customers USING btree (seller_id, phone);


--
-- Name: uq_users_email; Type: INDEX; Schema: public; Owner: veer
--

CREATE UNIQUE INDEX uq_users_email ON public.users USING btree (lower((email)::text));


--
-- Name: addresses addresses_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: audit_log audit_log_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: cart_items cart_items_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: cart_items cart_items_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: categories categories_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.categories(id);


--
-- Name: claims claims_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: claims claims_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: claims claims_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: claims claims_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: expenses expenses_purchase_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES public.purchases(id) ON DELETE SET NULL;


--
-- Name: expenses expenses_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: listings listings_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.listings
    ADD CONSTRAINT listings_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: listings listings_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.listings
    ADD CONSTRAINT listings_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: order_events order_events_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: order_events order_events_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_events
    ADD CONSTRAINT order_events_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: order_items order_items_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: order_items order_items_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: orders orders_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: orders orders_payout_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_payout_id_fkey FOREIGN KEY (payout_id) REFERENCES public.payouts(id) ON DELETE SET NULL;


--
-- Name: orders orders_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: customers parties_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT parties_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: customer_payments party_payments_party_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customer_payments
    ADD CONSTRAINT party_payments_party_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;


--
-- Name: customer_payments party_payments_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.customer_payments
    ADD CONSTRAINT party_payments_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: payments payments_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: payouts payouts_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: payouts payouts_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: product_requests product_requests_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.product_requests
    ADD CONSTRAINT product_requests_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id);


--
-- Name: product_requests product_requests_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.product_requests
    ADD CONSTRAINT product_requests_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: product_requests product_requests_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.product_requests
    ADD CONSTRAINT product_requests_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: products products_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id);


--
-- Name: products products_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.products(id);


--
-- Name: purchase_items purchase_items_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchase_items
    ADD CONSTRAINT purchase_items_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.stock_batches(id) ON DELETE SET NULL;


--
-- Name: purchase_items purchase_items_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchase_items
    ADD CONSTRAINT purchase_items_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: purchase_items purchase_items_purchase_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchase_items
    ADD CONSTRAINT purchase_items_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES public.purchases(id) ON DELETE CASCADE;


--
-- Name: purchases purchases_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.purchases
    ADD CONSTRAINT purchases_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: reviews reviews_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT reviews_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: reviews reviews_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT reviews_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;


--
-- Name: reviews reviews_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.reviews
    ADD CONSTRAINT reviews_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: sellers sellers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.sellers
    ADD CONSTRAINT sellers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: shop_sale_items shop_sale_items_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sale_items
    ADD CONSTRAINT shop_sale_items_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: shop_sale_items shop_sale_items_sale_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sale_items
    ADD CONSTRAINT shop_sale_items_sale_id_fkey FOREIGN KEY (sale_id) REFERENCES public.shop_sales(id) ON DELETE CASCADE;


--
-- Name: shop_sales shop_sales_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sales
    ADD CONSTRAINT shop_sales_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE SET NULL;


--
-- Name: shop_sales shop_sales_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.shop_sales
    ADD CONSTRAINT shop_sales_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- Name: stock_allocations stock_allocations_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.stock_batches(id) ON DELETE CASCADE;


--
-- Name: stock_batches stock_batches_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_batches
    ADD CONSTRAINT stock_batches_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: stock_movements stock_movements_listing_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.stock_movements
    ADD CONSTRAINT stock_movements_listing_id_fkey FOREIGN KEY (listing_id) REFERENCES public.listings(id) ON DELETE CASCADE;


--
-- Name: verification_requests verification_requests_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.verification_requests
    ADD CONSTRAINT verification_requests_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: verification_requests verification_requests_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: veer
--

ALTER TABLE ONLY public.verification_requests
    ADD CONSTRAINT verification_requests_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.sellers(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

