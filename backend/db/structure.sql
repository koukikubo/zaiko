SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: forbid_audit_change(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forbid_audit_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'audit_events is append-only';
END
$$;


--
-- Name: forbid_ledger_change(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.forbid_ledger_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'inventory_ledger_entries is append-only';
END
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    event character varying(50) NOT NULL,
    subject_type character varying(50),
    subject_id bigint,
    business_date date,
    staff_id bigint,
    login_staff_id bigint,
    device_id bigint,
    changed_values jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT audit_events_subject_complete CHECK (((subject_type IS NULL) = (subject_id IS NULL)))
);


--
-- Name: audit_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_events_id_seq OWNED BY public.audit_events.id;


--
-- Name: code_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.code_types (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    code character varying(30) NOT NULL,
    name character varying(50) NOT NULL,
    description character varying(200),
    system_reserved boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT code_types_code_format CHECK (((code)::text ~ '^[A-Z][A-Z0-9_]*$'::text))
);


--
-- Name: code_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.code_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: code_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.code_types_id_seq OWNED BY public.code_types.id;


--
-- Name: code_values; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.code_values (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    code_type_id bigint NOT NULL,
    parent_id bigint,
    code character varying(5) NOT NULL,
    name character varying(50) NOT NULL,
    note character varying(100),
    decimal_places smallint,
    sort_order integer DEFAULT 0 NOT NULL,
    system_key character varying(30),
    system_reserved boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT code_values_code_format CHECK ((((code)::text ~ '^[0-9]{5}$'::text) AND ((code)::text <> '00000'::text))),
    CONSTRAINT code_values_decimal_places_range CHECK (((decimal_places >= 0) AND (decimal_places <= 3)))
);


--
-- Name: code_values_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.code_values_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: code_values_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.code_values_id_seq OWNED BY public.code_values.id;


--
-- Name: devices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.devices (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    name character varying(50) NOT NULL,
    token_digest character varying(64) NOT NULL,
    registered_by_staff_id bigint NOT NULL,
    revoked_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: devices_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.devices_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: devices_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.devices_id_seq OWNED BY public.devices.id;


--
-- Name: inventory_count_lines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventory_count_lines (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    inventory_count_id bigint NOT NULL,
    stock_location_item_id bigint NOT NULL,
    book_quantity numeric(12,3) NOT NULL,
    counted_quantity numeric(12,3),
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT inventory_count_lines_counted_quantity_non_negative CHECK ((counted_quantity >= (0)::numeric))
);


--
-- Name: inventory_count_lines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.inventory_count_lines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: inventory_count_lines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.inventory_count_lines_id_seq OWNED BY public.inventory_count_lines.id;


--
-- Name: inventory_counts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventory_counts (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    stock_location_id bigint NOT NULL,
    business_date date NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying NOT NULL,
    recorded_by_staff_id bigint NOT NULL,
    confirmed_at timestamp(6) without time zone,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT inventory_counts_confirmed_at_pair CHECK ((((status)::text = 'confirmed'::text) = (confirmed_at IS NOT NULL))),
    CONSTRAINT inventory_counts_status_values CHECK (((status)::text = ANY (ARRAY[('draft'::character varying)::text, ('confirmed'::character varying)::text])))
);


--
-- Name: inventory_counts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.inventory_counts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: inventory_counts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.inventory_counts_id_seq OWNED BY public.inventory_counts.id;


--
-- Name: inventory_ledger_entries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventory_ledger_entries (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    business_date date NOT NULL,
    item_id bigint NOT NULL,
    stock_location_id bigint NOT NULL,
    entry_type character varying(20) NOT NULL,
    quantity numeric(12,3) NOT NULL,
    unit_cost numeric(14,4) NOT NULL,
    estimated boolean DEFAULT false NOT NULL,
    operation_id uuid NOT NULL,
    receipt_line_id bigint,
    inventory_count_line_id bigint,
    reason_code_id bigint,
    reverses_entry_id bigint,
    recorded_by_staff_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT ledger_count_needs_count_line CHECK ((((entry_type)::text <> 'nightly_count'::text) OR (inventory_count_line_id IS NOT NULL))),
    CONSTRAINT ledger_in_is_positive CHECK ((((entry_type)::text <> ALL (ARRAY[('receive'::character varying)::text, ('transfer_in'::character varying)::text])) OR (quantity > (0)::numeric))),
    CONSTRAINT ledger_needs_reason CHECK ((((entry_type)::text <> ALL (ARRAY[('loss'::character varying)::text, ('return'::character varying)::text, ('adjust'::character varying)::text, ('reversal'::character varying)::text])) OR (reason_code_id IS NOT NULL))),
    CONSTRAINT ledger_out_is_negative CHECK ((((entry_type)::text <> ALL (ARRAY[('loss'::character varying)::text, ('return'::character varying)::text, ('transfer_out'::character varying)::text])) OR (quantity < (0)::numeric))),
    CONSTRAINT ledger_quantity_not_zero CHECK ((quantity <> (0)::numeric)),
    CONSTRAINT ledger_receive_needs_receipt_line CHECK ((((entry_type)::text <> 'receive'::text) OR (receipt_line_id IS NOT NULL))),
    CONSTRAINT ledger_reversal_pair CHECK ((((entry_type)::text = 'reversal'::text) = (reverses_entry_id IS NOT NULL))),
    CONSTRAINT ledger_type_values CHECK (((entry_type)::text = ANY (ARRAY[('receive'::character varying)::text, ('return'::character varying)::text, ('nightly_count'::character varying)::text, ('loss'::character varying)::text, ('transfer_out'::character varying)::text, ('transfer_in'::character varying)::text, ('adjust'::character varying)::text, ('reversal'::character varying)::text])))
);


--
-- Name: inventory_ledger_entries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.inventory_ledger_entries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: inventory_ledger_entries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.inventory_ledger_entries_id_seq OWNED BY public.inventory_ledger_entries.id;


--
-- Name: item_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.item_categories (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    parent_id bigint,
    depth smallint NOT NULL,
    name character varying(50) NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT item_categories_depth_range CHECK (((depth >= 1) AND (depth <= 3))),
    CONSTRAINT item_categories_root_has_no_parent CHECK (((depth = 1) = (parent_id IS NULL)))
);


--
-- Name: item_categories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.item_categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: item_categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.item_categories_id_seq OWNED BY public.item_categories.id;


--
-- Name: items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.items (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    item_category_id bigint NOT NULL,
    base_unit_code_id bigint NOT NULL,
    code character varying(10) NOT NULL,
    name character varying(100) NOT NULL,
    name_kana character varying(200) NOT NULL,
    key_item boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT items_code_format CHECK ((((code)::text ~ '^[0-9]{5}$'::text) AND ((code)::text <> '00000'::text)))
);


--
-- Name: items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.items_id_seq OWNED BY public.items.id;


--
-- Name: purchase_order_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_order_allocations (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    purchase_order_line_id bigint NOT NULL,
    stock_location_item_id bigint NOT NULL,
    planned_quantity numeric(12,3) NOT NULL,
    from_unchecked boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT purchase_order_allocations_planned_quantity_positive CHECK ((planned_quantity > (0)::numeric))
);


--
-- Name: purchase_order_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.purchase_order_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: purchase_order_allocations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.purchase_order_allocations_id_seq OWNED BY public.purchase_order_allocations.id;


--
-- Name: purchase_order_lines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_order_lines (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    purchase_order_id bigint NOT NULL,
    supplier_item_id bigint NOT NULL,
    quantity numeric(12,3) NOT NULL,
    item_name_snapshot character varying(100) NOT NULL,
    purchase_unit_name_snapshot character varying(50) NOT NULL,
    units_per_purchase_snapshot numeric(12,3) NOT NULL,
    unit_price_snapshot numeric(12,2) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT purchase_order_lines_quantity_positive CHECK ((quantity > (0)::numeric))
);


--
-- Name: purchase_order_lines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.purchase_order_lines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: purchase_order_lines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.purchase_order_lines_id_seq OWNED BY public.purchase_order_lines.id;


--
-- Name: purchase_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_orders (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    supplier_id bigint NOT NULL,
    business_date date NOT NULL,
    delivery_date date NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying NOT NULL,
    issued_by_staff_id bigint,
    issued_at timestamp(6) without time zone,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    sequence integer DEFAULT 1 NOT NULL,
    cancelled_by_staff_id bigint,
    cancelled_at timestamp(6) without time zone,
    CONSTRAINT purchase_orders_cancelled_by_and_at_together CHECK (((cancelled_by_staff_id IS NULL) = (cancelled_at IS NULL))),
    CONSTRAINT purchase_orders_delivery_after_business_date CHECK ((delivery_date > business_date)),
    CONSTRAINT purchase_orders_sequence_positive CHECK ((sequence > 0)),
    CONSTRAINT purchase_orders_status_values CHECK (((status)::text = ANY (ARRAY[('draft'::character varying)::text, ('issued'::character varying)::text, ('received'::character varying)::text, ('cancelled'::character varying)::text])))
);


--
-- Name: purchase_orders_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.purchase_orders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: purchase_orders_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.purchase_orders_id_seq OWNED BY public.purchase_orders.id;


--
-- Name: receipt_lines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipt_lines (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    receipt_id bigint NOT NULL,
    purchase_order_allocation_id bigint,
    stock_location_id bigint NOT NULL,
    supplier_item_id bigint NOT NULL,
    planned_quantity numeric(12,3) DEFAULT 0.0 NOT NULL,
    received_quantity numeric(12,3) NOT NULL,
    diff_code_id bigint,
    unit_price numeric(12,2) NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT receipt_lines_diff_needs_reason CHECK (((purchase_order_allocation_id IS NULL) OR (received_quantity = planned_quantity) OR (diff_code_id IS NOT NULL))),
    CONSTRAINT receipt_lines_no_plan_without_order CHECK (((purchase_order_allocation_id IS NOT NULL) OR (planned_quantity = (0)::numeric))),
    CONSTRAINT receipt_lines_received_quantity_non_negative CHECK ((received_quantity >= (0)::numeric))
);


--
-- Name: receipt_lines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.receipt_lines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: receipt_lines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.receipt_lines_id_seq OWNED BY public.receipt_lines.id;


--
-- Name: receipts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.receipts (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    purchase_order_id bigint,
    supplier_id bigint NOT NULL,
    business_date date NOT NULL,
    status character varying(20) DEFAULT 'sorting'::character varying NOT NULL,
    idempotency_key uuid NOT NULL,
    completed_by_staff_id bigint,
    completed_at timestamp(6) without time zone,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT receipts_completed_at_pair CHECK ((((status)::text = 'completed'::text) = (completed_at IS NOT NULL))),
    CONSTRAINT receipts_status_values CHECK (((status)::text = ANY (ARRAY[('sorting'::character varying)::text, ('completed'::character varying)::text])))
);


--
-- Name: receipts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.receipts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: receipts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.receipts_id_seq OWNED BY public.receipts.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    device_id bigint NOT NULL,
    staff_id bigint NOT NULL,
    operator_staff_id bigint,
    operator_active_at timestamp(6) without time zone,
    token_digest character varying(64) NOT NULL,
    last_used_at timestamp(6) without time zone NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT sessions_operator_complete CHECK (((operator_staff_id IS NULL) = (operator_active_at IS NULL)))
);


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: staffs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.staffs (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    name character varying(50) NOT NULL,
    name_kana character varying(100) NOT NULL,
    role character varying(20) DEFAULT 'staff'::character varying NOT NULL,
    password_digest character varying NOT NULL,
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    pin_digest character varying,
    failed_attempts integer DEFAULT 0 NOT NULL,
    locked_until timestamp(6) without time zone,
    CONSTRAINT staffs_failed_attempts_non_negative CHECK ((failed_attempts >= 0)),
    CONSTRAINT staffs_role_values CHECK (((role)::text = ANY (ARRAY[('manager'::character varying)::text, ('staff'::character varying)::text])))
);


--
-- Name: staffs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.staffs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: staffs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.staffs_id_seq OWNED BY public.staffs.id;


--
-- Name: stock_location_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_location_items (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    item_id bigint NOT NULL,
    stock_location_id bigint NOT NULL,
    par_quantity numeric(12,3) DEFAULT 0.0 NOT NULL,
    allocation_order integer DEFAULT 0 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT stock_location_items_par_quantity_non_negative CHECK ((par_quantity >= (0)::numeric))
);


--
-- Name: stock_location_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stock_location_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stock_location_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stock_location_items_id_seq OWNED BY public.stock_location_items.id;


--
-- Name: stock_locations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_locations (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    location_type_code_id bigint NOT NULL,
    name character varying(50) NOT NULL,
    is_main_stock boolean DEFAULT false NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: stock_locations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stock_locations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stock_locations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stock_locations_id_seq OWNED BY public.stock_locations.id;


--
-- Name: stores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stores (
    id bigint NOT NULL,
    code character varying(30) NOT NULL,
    name character varying(150) NOT NULL,
    time_zone character varying(50) DEFAULT 'Asia/Tokyo'::character varying NOT NULL,
    business_day_start time without time zone DEFAULT '04:00:00'::time without time zone NOT NULL,
    closed_wdays integer[] DEFAULT '{0}'::integer[] NOT NULL,
    decimal_enabled boolean DEFAULT true NOT NULL,
    decimal_places smallint DEFAULT 2 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT stores_closed_wdays_not_all CHECK ((NOT (closed_wdays @> ARRAY[0, 1, 2, 3, 4, 5, 6]))),
    CONSTRAINT stores_closed_wdays_range CHECK ((closed_wdays <@ ARRAY[0, 1, 2, 3, 4, 5, 6])),
    CONSTRAINT stores_decimal_places_range CHECK (((decimal_places >= 0) AND (decimal_places <= 3)))
);


--
-- Name: stores_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.stores_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: stores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.stores_id_seq OWNED BY public.stores.id;


--
-- Name: supplier_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.supplier_items (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    supplier_id bigint NOT NULL,
    item_id bigint NOT NULL,
    purchase_unit_code_id bigint NOT NULL,
    units_per_purchase numeric(12,3) DEFAULT 1.0 NOT NULL,
    unit_price numeric(12,2) DEFAULT 0.0 NOT NULL,
    is_primary boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    price_updated_by_staff_id bigint,
    price_updated_at timestamp(6) without time zone,
    CONSTRAINT supplier_items_price_recorder_pair CHECK (((price_updated_by_staff_id IS NULL) = (price_updated_at IS NULL))),
    CONSTRAINT supplier_items_unit_price_non_negative CHECK ((unit_price >= (0)::numeric)),
    CONSTRAINT supplier_items_units_per_purchase_positive CHECK ((units_per_purchase > (0)::numeric))
);


--
-- Name: supplier_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.supplier_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: supplier_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.supplier_items_id_seq OWNED BY public.supplier_items.id;


--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suppliers (
    id bigint NOT NULL,
    store_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    name_kana character varying(200) NOT NULL,
    addressee character varying(100) NOT NULL,
    order_method_code_id bigint,
    fax_number character varying(20),
    phone_number character varying(20),
    active boolean DEFAULT true NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: suppliers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.suppliers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: suppliers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.suppliers_id_seq OWNED BY public.suppliers.id;


--
-- Name: audit_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events ALTER COLUMN id SET DEFAULT nextval('public.audit_events_id_seq'::regclass);


--
-- Name: code_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_types ALTER COLUMN id SET DEFAULT nextval('public.code_types_id_seq'::regclass);


--
-- Name: code_values id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_values ALTER COLUMN id SET DEFAULT nextval('public.code_values_id_seq'::regclass);


--
-- Name: devices id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices ALTER COLUMN id SET DEFAULT nextval('public.devices_id_seq'::regclass);


--
-- Name: inventory_count_lines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_count_lines ALTER COLUMN id SET DEFAULT nextval('public.inventory_count_lines_id_seq'::regclass);


--
-- Name: inventory_counts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_counts ALTER COLUMN id SET DEFAULT nextval('public.inventory_counts_id_seq'::regclass);


--
-- Name: inventory_ledger_entries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries ALTER COLUMN id SET DEFAULT nextval('public.inventory_ledger_entries_id_seq'::regclass);


--
-- Name: item_categories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_categories ALTER COLUMN id SET DEFAULT nextval('public.item_categories_id_seq'::regclass);


--
-- Name: items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.items ALTER COLUMN id SET DEFAULT nextval('public.items_id_seq'::regclass);


--
-- Name: purchase_order_allocations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_allocations ALTER COLUMN id SET DEFAULT nextval('public.purchase_order_allocations_id_seq'::regclass);


--
-- Name: purchase_order_lines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_lines ALTER COLUMN id SET DEFAULT nextval('public.purchase_order_lines_id_seq'::regclass);


--
-- Name: purchase_orders id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders ALTER COLUMN id SET DEFAULT nextval('public.purchase_orders_id_seq'::regclass);


--
-- Name: receipt_lines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines ALTER COLUMN id SET DEFAULT nextval('public.receipt_lines_id_seq'::regclass);


--
-- Name: receipts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts ALTER COLUMN id SET DEFAULT nextval('public.receipts_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: staffs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staffs ALTER COLUMN id SET DEFAULT nextval('public.staffs_id_seq'::regclass);


--
-- Name: stock_location_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_location_items ALTER COLUMN id SET DEFAULT nextval('public.stock_location_items_id_seq'::regclass);


--
-- Name: stock_locations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_locations ALTER COLUMN id SET DEFAULT nextval('public.stock_locations_id_seq'::regclass);


--
-- Name: stores id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stores ALTER COLUMN id SET DEFAULT nextval('public.stores_id_seq'::regclass);


--
-- Name: supplier_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items ALTER COLUMN id SET DEFAULT nextval('public.supplier_items_id_seq'::regclass);


--
-- Name: suppliers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers ALTER COLUMN id SET DEFAULT nextval('public.suppliers_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (id);


--
-- Name: code_types code_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_types
    ADD CONSTRAINT code_types_pkey PRIMARY KEY (id);


--
-- Name: code_values code_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_values
    ADD CONSTRAINT code_values_pkey PRIMARY KEY (id);


--
-- Name: devices devices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_pkey PRIMARY KEY (id);


--
-- Name: inventory_count_lines inventory_count_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_count_lines
    ADD CONSTRAINT inventory_count_lines_pkey PRIMARY KEY (id);


--
-- Name: inventory_counts inventory_counts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_counts
    ADD CONSTRAINT inventory_counts_pkey PRIMARY KEY (id);


--
-- Name: inventory_ledger_entries inventory_ledger_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT inventory_ledger_entries_pkey PRIMARY KEY (id);


--
-- Name: item_categories item_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_categories
    ADD CONSTRAINT item_categories_pkey PRIMARY KEY (id);


--
-- Name: items items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT items_pkey PRIMARY KEY (id);


--
-- Name: purchase_order_allocations purchase_order_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_allocations
    ADD CONSTRAINT purchase_order_allocations_pkey PRIMARY KEY (id);


--
-- Name: purchase_order_lines purchase_order_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT purchase_order_lines_pkey PRIMARY KEY (id);


--
-- Name: purchase_orders purchase_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (id);


--
-- Name: receipt_lines receipt_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT receipt_lines_pkey PRIMARY KEY (id);


--
-- Name: receipts receipts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT receipts_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: staffs staffs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staffs
    ADD CONSTRAINT staffs_pkey PRIMARY KEY (id);


--
-- Name: stock_location_items stock_location_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_location_items
    ADD CONSTRAINT stock_location_items_pkey PRIMARY KEY (id);


--
-- Name: stock_locations stock_locations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_locations
    ADD CONSTRAINT stock_locations_pkey PRIMARY KEY (id);


--
-- Name: stores stores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stores
    ADD CONSTRAINT stores_pkey PRIMARY KEY (id);


--
-- Name: supplier_items supplier_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT supplier_items_pkey PRIMARY KEY (id);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);


--
-- Name: idx_on_inventory_count_id_stock_location_item_id_4b0cd05d74; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_inventory_count_id_stock_location_item_id_4b0cd05d74 ON public.inventory_count_lines USING btree (inventory_count_id, stock_location_item_id);


--
-- Name: idx_on_purchase_order_id_supplier_item_id_4946fd8125; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_purchase_order_id_supplier_item_id_4946fd8125 ON public.purchase_order_lines USING btree (purchase_order_id, supplier_item_id);


--
-- Name: idx_on_purchase_order_line_id_stock_location_item_i_8900e6e35a; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_purchase_order_line_id_stock_location_item_i_8900e6e35a ON public.purchase_order_allocations USING btree (purchase_order_line_id, stock_location_item_id);


--
-- Name: idx_on_supplier_id_business_date_sequence_207396f3cb; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_supplier_id_business_date_sequence_207396f3cb ON public.purchase_orders USING btree (supplier_id, business_date, sequence);


--
-- Name: index_audit_events_on_store_id_and_business_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_store_id_and_business_date ON public.audit_events USING btree (store_id, business_date) WHERE (business_date IS NOT NULL);


--
-- Name: index_audit_events_on_store_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_store_id_and_created_at ON public.audit_events USING btree (store_id, created_at);


--
-- Name: index_audit_events_on_subject_type_and_subject_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_subject_type_and_subject_id ON public.audit_events USING btree (subject_type, subject_id);


--
-- Name: index_code_types_on_store_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_code_types_on_store_id_and_code ON public.code_types USING btree (store_id, code);


--
-- Name: index_code_types_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_code_types_on_store_id_and_id ON public.code_types USING btree (store_id, id);


--
-- Name: index_code_values_on_code_type_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_code_values_on_code_type_id_and_code ON public.code_values USING btree (code_type_id, code);


--
-- Name: index_code_values_on_code_type_id_and_system_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_code_values_on_code_type_id_and_system_key ON public.code_values USING btree (code_type_id, system_key) WHERE (system_key IS NOT NULL);


--
-- Name: index_code_values_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_code_values_on_store_id_and_id ON public.code_values USING btree (store_id, id);


--
-- Name: index_code_values_on_store_id_and_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_code_values_on_store_id_and_parent_id ON public.code_values USING btree (store_id, parent_id);


--
-- Name: index_devices_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_devices_on_store_id_and_id ON public.devices USING btree (store_id, id);


--
-- Name: index_devices_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_devices_on_token_digest ON public.devices USING btree (token_digest);


--
-- Name: index_inventory_count_lines_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_inventory_count_lines_on_store_id_and_id ON public.inventory_count_lines USING btree (store_id, id);


--
-- Name: index_inventory_counts_on_stock_location_id_and_business_date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_inventory_counts_on_stock_location_id_and_business_date ON public.inventory_counts USING btree (stock_location_id, business_date);


--
-- Name: index_inventory_counts_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_inventory_counts_on_store_id_and_id ON public.inventory_counts USING btree (store_id, id);


--
-- Name: index_inventory_ledger_entries_on_operation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_inventory_ledger_entries_on_operation_id ON public.inventory_ledger_entries USING btree (operation_id);


--
-- Name: index_inventory_ledger_entries_on_reverses_entry_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_inventory_ledger_entries_on_reverses_entry_id ON public.inventory_ledger_entries USING btree (reverses_entry_id) WHERE (reverses_entry_id IS NOT NULL);


--
-- Name: index_inventory_ledger_entries_on_store_id_and_business_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_inventory_ledger_entries_on_store_id_and_business_date ON public.inventory_ledger_entries USING btree (store_id, business_date);


--
-- Name: index_inventory_ledger_entries_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_inventory_ledger_entries_on_store_id_and_id ON public.inventory_ledger_entries USING btree (store_id, id);


--
-- Name: index_item_categories_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_item_categories_on_store_id_and_id ON public.item_categories USING btree (store_id, id);


--
-- Name: index_item_categories_on_store_id_and_parent_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_item_categories_on_store_id_and_parent_id_and_name ON public.item_categories USING btree (store_id, parent_id, name) NULLS NOT DISTINCT;


--
-- Name: index_items_on_store_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_items_on_store_id_and_code ON public.items USING btree (store_id, code);


--
-- Name: index_items_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_items_on_store_id_and_id ON public.items USING btree (store_id, id);


--
-- Name: index_items_on_store_id_and_name_kana; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_items_on_store_id_and_name_kana ON public.items USING btree (store_id, name_kana);


--
-- Name: index_ledger_on_nightly_count_once; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_ledger_on_nightly_count_once ON public.inventory_ledger_entries USING btree (inventory_count_line_id) WHERE ((inventory_count_line_id IS NOT NULL) AND ((entry_type)::text = 'nightly_count'::text));


--
-- Name: index_ledger_on_receive_once; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_ledger_on_receive_once ON public.inventory_ledger_entries USING btree (receipt_line_id, entry_type) WHERE ((receipt_line_id IS NOT NULL) AND ((entry_type)::text = 'receive'::text));


--
-- Name: index_ledger_on_stock_and_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ledger_on_stock_and_date ON public.inventory_ledger_entries USING btree (store_id, item_id, stock_location_id, business_date);


--
-- Name: index_purchase_order_allocations_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_purchase_order_allocations_on_store_id_and_id ON public.purchase_order_allocations USING btree (store_id, id);


--
-- Name: index_purchase_order_lines_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_purchase_order_lines_on_store_id_and_id ON public.purchase_order_lines USING btree (store_id, id);


--
-- Name: index_purchase_orders_on_store_id_and_delivery_date_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_purchase_orders_on_store_id_and_delivery_date_and_status ON public.purchase_orders USING btree (store_id, delivery_date, status);


--
-- Name: index_purchase_orders_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_purchase_orders_on_store_id_and_id ON public.purchase_orders USING btree (store_id, id);


--
-- Name: index_receipt_lines_on_purchase_order_allocation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_receipt_lines_on_purchase_order_allocation_id ON public.receipt_lines USING btree (purchase_order_allocation_id) WHERE (purchase_order_allocation_id IS NOT NULL);


--
-- Name: index_receipt_lines_on_receipt_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_receipt_lines_on_receipt_id ON public.receipt_lines USING btree (receipt_id);


--
-- Name: index_receipt_lines_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_receipt_lines_on_store_id_and_id ON public.receipt_lines USING btree (store_id, id);


--
-- Name: index_receipts_on_idempotency_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_receipts_on_idempotency_key ON public.receipts USING btree (idempotency_key);


--
-- Name: index_receipts_on_purchase_order_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_receipts_on_purchase_order_id ON public.receipts USING btree (purchase_order_id) WHERE (purchase_order_id IS NOT NULL);


--
-- Name: index_receipts_on_store_id_and_business_date_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_receipts_on_store_id_and_business_date_and_status ON public.receipts USING btree (store_id, business_date, status);


--
-- Name: index_receipts_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_receipts_on_store_id_and_id ON public.receipts USING btree (store_id, id);


--
-- Name: index_sessions_on_store_id_and_device_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_store_id_and_device_id ON public.sessions USING btree (store_id, device_id);


--
-- Name: index_sessions_on_store_id_and_operator_staff_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_store_id_and_operator_staff_id ON public.sessions USING btree (store_id, operator_staff_id);


--
-- Name: index_sessions_on_store_id_and_staff_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_store_id_and_staff_id ON public.sessions USING btree (store_id, staff_id);


--
-- Name: index_sessions_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_sessions_on_token_digest ON public.sessions USING btree (token_digest);


--
-- Name: index_staffs_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_staffs_on_store_id_and_id ON public.staffs USING btree (store_id, id);


--
-- Name: index_staffs_on_store_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_staffs_on_store_id_and_name ON public.staffs USING btree (store_id, name);


--
-- Name: index_stock_location_items_on_item_id_and_stock_location_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stock_location_items_on_item_id_and_stock_location_id ON public.stock_location_items USING btree (item_id, stock_location_id);


--
-- Name: index_stock_location_items_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stock_location_items_on_store_id_and_id ON public.stock_location_items USING btree (store_id, id);


--
-- Name: index_stock_location_items_on_store_id_and_stock_location_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_stock_location_items_on_store_id_and_stock_location_id ON public.stock_location_items USING btree (store_id, stock_location_id);


--
-- Name: index_stock_locations_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stock_locations_on_store_id_and_id ON public.stock_locations USING btree (store_id, id);


--
-- Name: index_stock_locations_on_store_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stock_locations_on_store_id_and_name ON public.stock_locations USING btree (store_id, name);


--
-- Name: index_stores_on_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_stores_on_code ON public.stores USING btree (code);


--
-- Name: index_supplier_items_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_supplier_items_on_store_id_and_id ON public.supplier_items USING btree (store_id, id);


--
-- Name: index_supplier_items_on_supplier_id_and_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_supplier_items_on_supplier_id_and_item_id ON public.supplier_items USING btree (supplier_id, item_id);


--
-- Name: index_supplier_items_one_primary_per_item; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_supplier_items_one_primary_per_item ON public.supplier_items USING btree (item_id) WHERE is_primary;


--
-- Name: index_suppliers_on_store_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_suppliers_on_store_id_and_id ON public.suppliers USING btree (store_id, id);


--
-- Name: index_suppliers_on_store_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_suppliers_on_store_id_and_name ON public.suppliers USING btree (store_id, name);


--
-- Name: audit_events audit_events_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER audit_events_append_only BEFORE DELETE OR UPDATE ON public.audit_events FOR EACH ROW EXECUTE FUNCTION public.forbid_audit_change();


--
-- Name: inventory_ledger_entries inventory_ledger_entries_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER inventory_ledger_entries_append_only BEFORE DELETE OR UPDATE ON public.inventory_ledger_entries FOR EACH ROW EXECUTE FUNCTION public.forbid_ledger_change();


--
-- Name: audit_events fk_audit_events_login_staff; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_audit_events_login_staff FOREIGN KEY (store_id, login_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: code_values fk_rails_01682041cf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_values
    ADD CONSTRAINT fk_rails_01682041cf FOREIGN KEY (store_id, parent_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: audit_events fk_rails_03d92c2cc0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_03d92c2cc0 FOREIGN KEY (store_id, staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_043aed0fe9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_043aed0fe9 FOREIGN KEY (store_id, receipt_id) REFERENCES public.receipts(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_order_allocations fk_rails_08d4d98643; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_allocations
    ADD CONSTRAINT fk_rails_08d4d98643 FOREIGN KEY (store_id, stock_location_item_id) REFERENCES public.stock_location_items(store_id, id) ON DELETE RESTRICT;


--
-- Name: item_categories fk_rails_0b53e635de; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_categories
    ADD CONSTRAINT fk_rails_0b53e635de FOREIGN KEY (store_id, parent_id) REFERENCES public.item_categories(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_counts fk_rails_0e3589948e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_counts
    ADD CONSTRAINT fk_rails_0e3589948e FOREIGN KEY (store_id, stock_location_id) REFERENCES public.stock_locations(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_0fcee43975; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_0fcee43975 FOREIGN KEY (store_id, reason_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: supplier_items fk_rails_124830f13c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT fk_rails_124830f13c FOREIGN KEY (store_id, price_updated_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: audit_events fk_rails_2a9960843a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_2a9960843a FOREIGN KEY (store_id, device_id) REFERENCES public.devices(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_counts fk_rails_2abe9f2603; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_counts
    ADD CONSTRAINT fk_rails_2abe9f2603 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_2b5a737b2f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_2b5a737b2f FOREIGN KEY (store_id, stock_location_id) REFERENCES public.stock_locations(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_order_lines fk_rails_2b9e1a891c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT fk_rails_2b9e1a891c FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: item_categories fk_rails_329be1a3b0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_categories
    ADD CONSTRAINT fk_rails_329be1a3b0 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: suppliers fk_rails_3442a4f2fe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT fk_rails_3442a4f2fe FOREIGN KEY (store_id, order_method_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: code_values fk_rails_38d0cc233a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_values
    ADD CONSTRAINT fk_rails_38d0cc233a FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: purchase_orders fk_rails_394386efd8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT fk_rails_394386efd8 FOREIGN KEY (store_id, supplier_id) REFERENCES public.suppliers(store_id, id) ON DELETE RESTRICT;


--
-- Name: code_types fk_rails_395c9a7d01; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_types
    ADD CONSTRAINT fk_rails_395c9a7d01 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: receipts fk_rails_3a4989adc4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT fk_rails_3a4989adc4 FOREIGN KEY (store_id, completed_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_3a577043d8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_3a577043d8 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: inventory_count_lines fk_rails_3b5528ecc9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_count_lines
    ADD CONSTRAINT fk_rails_3b5528ecc9 FOREIGN KEY (store_id, inventory_count_id) REFERENCES public.inventory_counts(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_3bebe87b52; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_3bebe87b52 FOREIGN KEY (store_id, receipt_line_id) REFERENCES public.receipt_lines(store_id, id) ON DELETE RESTRICT;


--
-- Name: sessions fk_rails_3c97245f71; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_3c97245f71 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: inventory_count_lines fk_rails_3d86f2122d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_count_lines
    ADD CONSTRAINT fk_rails_3d86f2122d FOREIGN KEY (store_id, stock_location_item_id) REFERENCES public.stock_location_items(store_id, id) ON DELETE RESTRICT;


--
-- Name: supplier_items fk_rails_3fabde0b6e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT fk_rails_3fabde0b6e FOREIGN KEY (store_id, supplier_id) REFERENCES public.suppliers(store_id, id) ON DELETE RESTRICT;


--
-- Name: items fk_rails_4913652980; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT fk_rails_4913652980 FOREIGN KEY (store_id, item_category_id) REFERENCES public.item_categories(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipts fk_rails_49e9dc7448; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT fk_rails_49e9dc7448 FOREIGN KEY (store_id, supplier_id) REFERENCES public.suppliers(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_52e774e2c5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_52e774e2c5 FOREIGN KEY (store_id, recorded_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipts fk_rails_550c459587; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT fk_rails_550c459587 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: inventory_count_lines fk_rails_572de73f15; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_count_lines
    ADD CONSTRAINT fk_rails_572de73f15 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: supplier_items fk_rails_5caab05005; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT fk_rails_5caab05005 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: purchase_order_allocations fk_rails_672477f2e1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_allocations
    ADD CONSTRAINT fk_rails_672477f2e1 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: purchase_orders fk_rails_67845163ba; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT fk_rails_67845163ba FOREIGN KEY (store_id, cancelled_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_orders fk_rails_67d8c2a401; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT fk_rails_67d8c2a401 FOREIGN KEY (store_id, issued_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: sessions fk_rails_709fb1cb38; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_709fb1cb38 FOREIGN KEY (store_id, device_id) REFERENCES public.devices(store_id, id) ON DELETE RESTRICT;


--
-- Name: stock_location_items fk_rails_7921c5660a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_location_items
    ADD CONSTRAINT fk_rails_7921c5660a FOREIGN KEY (store_id, stock_location_id) REFERENCES public.stock_locations(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_8a3824476c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_8a3824476c FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: suppliers fk_rails_8c4145bce6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT fk_rails_8c4145bce6 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: purchase_order_allocations fk_rails_945e18b992; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_allocations
    ADD CONSTRAINT fk_rails_945e18b992 FOREIGN KEY (store_id, purchase_order_line_id) REFERENCES public.purchase_order_lines(store_id, id) ON DELETE RESTRICT;


--
-- Name: stock_location_items fk_rails_9a946c6fbc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_location_items
    ADD CONSTRAINT fk_rails_9a946c6fbc FOREIGN KEY (store_id, item_id) REFERENCES public.items(store_id, id) ON DELETE RESTRICT;


--
-- Name: stock_locations fk_rails_a1d804e277; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_locations
    ADD CONSTRAINT fk_rails_a1d804e277 FOREIGN KEY (store_id, location_type_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_a2d6f2dbee; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_a2d6f2dbee FOREIGN KEY (store_id, supplier_item_id) REFERENCES public.supplier_items(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_aa7836a62d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_aa7836a62d FOREIGN KEY (store_id, stock_location_id) REFERENCES public.stock_locations(store_id, id) ON DELETE RESTRICT;


--
-- Name: audit_events fk_rails_aae9922049; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_aae9922049 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: code_values fk_rails_b2fb88fc11; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.code_values
    ADD CONSTRAINT fk_rails_b2fb88fc11 FOREIGN KEY (store_id, code_type_id) REFERENCES public.code_types(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_orders fk_rails_b409551355; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT fk_rails_b409551355 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_b4a3efa7bb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_b4a3efa7bb FOREIGN KEY (store_id, inventory_count_line_id) REFERENCES public.inventory_count_lines(store_id, id) ON DELETE RESTRICT;


--
-- Name: stock_location_items fk_rails_be531eae53; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_location_items
    ADD CONSTRAINT fk_rails_be531eae53 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: items fk_rails_c87b4c39bc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT fk_rails_c87b4c39bc FOREIGN KEY (store_id, base_unit_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_order_lines fk_rails_c8fac75752; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT fk_rails_c8fac75752 FOREIGN KEY (store_id, supplier_item_id) REFERENCES public.supplier_items(store_id, id) ON DELETE RESTRICT;


--
-- Name: devices fk_rails_ca0e9a01b2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT fk_rails_ca0e9a01b2 FOREIGN KEY (store_id, registered_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: supplier_items fk_rails_ce5db305a8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT fk_rails_ce5db305a8 FOREIGN KEY (store_id, purchase_unit_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_d07f81bc07; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_d07f81bc07 FOREIGN KEY (store_id, item_id) REFERENCES public.items(store_id, id) ON DELETE RESTRICT;


--
-- Name: purchase_order_lines fk_rails_d360dc3684; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_order_lines
    ADD CONSTRAINT fk_rails_d360dc3684 FOREIGN KEY (store_id, purchase_order_id) REFERENCES public.purchase_orders(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipts fk_rails_d916f14fe9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipts
    ADD CONSTRAINT fk_rails_d916f14fe9 FOREIGN KEY (store_id, purchase_order_id) REFERENCES public.purchase_orders(store_id, id) ON DELETE RESTRICT;


--
-- Name: devices fk_rails_daed173d0c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT fk_rails_daed173d0c FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: items fk_rails_e1affc3556; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.items
    ADD CONSTRAINT fk_rails_e1affc3556 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_e2d3374aee; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_e2d3374aee FOREIGN KEY (store_id, diff_code_id) REFERENCES public.code_values(store_id, id) ON DELETE RESTRICT;


--
-- Name: staffs fk_rails_e54d5e1108; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.staffs
    ADD CONSTRAINT fk_rails_e54d5e1108 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: inventory_counts fk_rails_eb06c8834f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_counts
    ADD CONSTRAINT fk_rails_eb06c8834f FOREIGN KEY (store_id, recorded_by_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: sessions fk_rails_f7e8086157; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_f7e8086157 FOREIGN KEY (store_id, staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- Name: inventory_ledger_entries fk_rails_f819d61aa3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_ledger_entries
    ADD CONSTRAINT fk_rails_f819d61aa3 FOREIGN KEY (store_id, reverses_entry_id) REFERENCES public.inventory_ledger_entries(store_id, id) ON DELETE RESTRICT;


--
-- Name: stock_locations fk_rails_f95016f314; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_locations
    ADD CONSTRAINT fk_rails_f95016f314 FOREIGN KEY (store_id) REFERENCES public.stores(id) ON DELETE RESTRICT;


--
-- Name: supplier_items fk_rails_fcad7330b3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_items
    ADD CONSTRAINT fk_rails_fcad7330b3 FOREIGN KEY (store_id, item_id) REFERENCES public.items(store_id, id) ON DELETE RESTRICT;


--
-- Name: receipt_lines fk_rails_fe32bd0446; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.receipt_lines
    ADD CONSTRAINT fk_rails_fe32bd0446 FOREIGN KEY (store_id, purchase_order_allocation_id) REFERENCES public.purchase_order_allocations(store_id, id) ON DELETE RESTRICT;


--
-- Name: sessions fk_sessions_operator; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_sessions_operator FOREIGN KEY (store_id, operator_staff_id) REFERENCES public.staffs(store_id, id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261225000030'),
('20261225000029'),
('20261225000028'),
('20261225000027'),
('20261225000026'),
('20261225000025'),
('20261225000024'),
('20261225000023'),
('20261225000022'),
('20261225000021'),
('20261225000020'),
('20261225000019'),
('20261225000018'),
('20261225000017'),
('20261225000016'),
('20261225000015'),
('20261225000014'),
('20261225000013'),
('20261225000012'),
('20261225000011'),
('20261225000010'),
('20261225000009'),
('20261225000008'),
('20261225000007'),
('20261225000006'),
('20261225000005'),
('20261225000004'),
('20261225000003'),
('20261225000002'),
('20261225000001');

