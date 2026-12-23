-- RePlate 2.0 — Initial Schema
-- restaurant_id in listings/orders = profiles.id of the restaurant owner (no separate restaurants table)

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =====================================================================
-- PROFILES
-- =====================================================================
CREATE TABLE IF NOT EXISTS profiles (
    id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email text NOT NULL,
    name text NOT NULL,
    phone text,
    avatar_url text,
    account_type text NOT NULL DEFAULT 'customer'
        CHECK (account_type IN ('customer', 'restaurant')),
    meals_saved integer NOT NULL DEFAULT 0,
    co2_reduced numeric NOT NULL DEFAULT 0,
    is_verified boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "profiles_select" ON profiles FOR SELECT USING (true);
CREATE POLICY "profiles_insert" ON profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_update" ON profiles FOR UPDATE USING (auth.uid() = id);

-- Auto-create profile row when a new auth.users row is inserted
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
    INSERT INTO profiles (id, email, name, account_type)
    VALUES (
        NEW.id,
        COALESCE(NEW.email, ''),
        COALESCE(NEW.raw_user_meta_data->>'name', 'User'),
        COALESCE(NEW.raw_user_meta_data->>'account_type', 'customer')
    )
    ON CONFLICT (id) DO NOTHING;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- =====================================================================
-- LISTINGS
-- =====================================================================
CREATE TABLE IF NOT EXISTS listings (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    restaurant_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    restaurant_name text NOT NULL DEFAULT '',
    restaurant_logo_url text,
    title text NOT NULL,
    description text NOT NULL DEFAULT '',
    category text NOT NULL DEFAULT 'other',
    image_urls text[] NOT NULL DEFAULT '{}',
    original_price numeric NOT NULL DEFAULT 0,
    discounted_price numeric NOT NULL DEFAULT 0,
    is_free boolean NOT NULL DEFAULT false,
    quantity integer NOT NULL DEFAULT 1,
    quantity_claimed integer NOT NULL DEFAULT 0,
    pickup_start timestamptz NOT NULL,
    pickup_end timestamptz NOT NULL,
    status text NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'claimed', 'expired', 'draft')),
    latitude numeric NOT NULL DEFAULT 0,
    longitude numeric NOT NULL DEFAULT 0,
    address text NOT NULL DEFAULT '',
    created_at timestamptz NOT NULL DEFAULT now(),
    tags text[] NOT NULL DEFAULT '{}'
);

ALTER TABLE listings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "listings_select" ON listings FOR SELECT USING (
    status = 'active' OR restaurant_id = auth.uid()
);
CREATE POLICY "listings_insert" ON listings FOR INSERT WITH CHECK (
    restaurant_id = auth.uid()
);
CREATE POLICY "listings_update" ON listings FOR UPDATE USING (
    restaurant_id = auth.uid()
);
CREATE POLICY "listings_delete" ON listings FOR DELETE USING (
    restaurant_id = auth.uid()
);

-- =====================================================================
-- ORDERS
-- =====================================================================
CREATE TABLE IF NOT EXISTS orders (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id uuid REFERENCES listings(id) ON DELETE SET NULL,
    customer_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    customer_name text NOT NULL DEFAULT '',
    restaurant_id uuid NOT NULL,
    restaurant_name text NOT NULL DEFAULT '',
    listing_title text NOT NULL DEFAULT '',
    quantity integer NOT NULL DEFAULT 1,
    total_amount numeric NOT NULL DEFAULT 0,
    status text NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','confirmed','readyForPickup','completed','cancelled','noShow','expired')),
    pickup_deadline timestamptz,
    qr_code text NOT NULL DEFAULT gen_random_uuid()::text,
    created_at timestamptz NOT NULL DEFAULT now(),
    completed_at timestamptz,
    payment_intent_id text,
    special_instructions text
);

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "orders_select" ON orders FOR SELECT USING (
    customer_id = auth.uid() OR restaurant_id = auth.uid()
);
CREATE POLICY "orders_insert" ON orders FOR INSERT WITH CHECK (customer_id = auth.uid());
CREATE POLICY "orders_update" ON orders FOR UPDATE USING (
    customer_id = auth.uid() OR restaurant_id = auth.uid()
);

-- =====================================================================
-- NOTIFICATIONS
-- =====================================================================
CREATE TABLE IF NOT EXISTS notifications (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    type text NOT NULL,
    title text NOT NULL,
    body text NOT NULL DEFAULT '',
    is_read boolean NOT NULL DEFAULT false,
    reference_id text,
    created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
CREATE POLICY "notifications_select" ON notifications FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "notifications_insert" ON notifications FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "notifications_update" ON notifications FOR UPDATE USING (user_id = auth.uid());

-- =====================================================================
-- CONVERSATIONS
-- =====================================================================
CREATE TABLE IF NOT EXISTS conversations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
    restaurant_id uuid REFERENCES profiles(id) ON DELETE CASCADE,
    order_id uuid REFERENCES orders(id) ON DELETE SET NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "conversations_select" ON conversations FOR SELECT USING (
    customer_id = auth.uid() OR restaurant_id = auth.uid()
);
CREATE POLICY "conversations_insert" ON conversations FOR INSERT WITH CHECK (
    customer_id = auth.uid() OR restaurant_id = auth.uid()
);
CREATE POLICY "conversations_update" ON conversations FOR UPDATE USING (
    customer_id = auth.uid() OR restaurant_id = auth.uid()
);

-- =====================================================================
-- MESSAGES
-- =====================================================================
CREATE TABLE IF NOT EXISTS messages (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    sender_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    content text NOT NULL,
    message_type text NOT NULL DEFAULT 'text',
    read boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY "messages_select" ON messages FOR SELECT USING (
    conversation_id IN (
        SELECT id FROM conversations
        WHERE customer_id = auth.uid() OR restaurant_id = auth.uid()
    )
);
CREATE POLICY "messages_insert" ON messages FOR INSERT WITH CHECK (
    sender_id = auth.uid() AND
    conversation_id IN (
        SELECT id FROM conversations
        WHERE customer_id = auth.uid() OR restaurant_id = auth.uid()
    )
);
CREATE POLICY "messages_update" ON messages FOR UPDATE USING (
    conversation_id IN (
        SELECT id FROM conversations
        WHERE customer_id = auth.uid() OR restaurant_id = auth.uid()
    )
);

-- =====================================================================
-- place_order RPC
-- Atomically: validates availability, inserts order, increments
-- quantity_claimed, notifies both restaurant and customer.
-- SECURITY DEFINER so it can write notifications for other users.
-- =====================================================================
CREATE OR REPLACE FUNCTION place_order(
    p_listing_id uuid,
    p_customer_id uuid,
    p_customer_name text,
    p_quantity integer,
    p_payment_intent_id text DEFAULT NULL,
    p_special_instructions text DEFAULT NULL
)
RETURNS TABLE(
    id uuid,
    listing_id uuid,
    customer_id uuid,
    customer_name text,
    restaurant_id uuid,
    restaurant_name text,
    listing_title text,
    quantity integer,
    total_amount numeric,
    status text,
    pickup_deadline timestamptz,
    qr_code text,
    created_at timestamptz,
    completed_at timestamptz,
    payment_intent_id text,
    special_instructions text
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
    v_listing listings;
    v_order   orders;
BEGIN
    -- Lock listing row to prevent concurrent over-claims
    SELECT * INTO v_listing
    FROM listings
    WHERE listings.id = p_listing_id AND listings.status = 'active'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Listing not found or not active';
    END IF;

    IF v_listing.quantity - v_listing.quantity_claimed < p_quantity THEN
        RAISE EXCEPTION 'Not enough quantity available';
    END IF;

    -- Insert the order
    INSERT INTO orders (
        listing_id, customer_id, customer_name,
        restaurant_id, restaurant_name, listing_title,
        quantity, total_amount, status,
        pickup_deadline, payment_intent_id, special_instructions
    ) VALUES (
        p_listing_id, p_customer_id, p_customer_name,
        v_listing.restaurant_id, v_listing.restaurant_name, v_listing.title,
        p_quantity,
        CASE WHEN v_listing.is_free THEN 0
             ELSE v_listing.discounted_price * p_quantity END,
        'confirmed',
        v_listing.pickup_end,
        p_payment_intent_id,
        p_special_instructions
    )
    RETURNING * INTO v_order;

    -- Atomically increment claimed count; mark fully-claimed if at capacity
    UPDATE listings
    SET
        quantity_claimed = quantity_claimed + p_quantity,
        status = CASE
            WHEN quantity_claimed + p_quantity >= quantity THEN 'claimed'
            ELSE status
        END
    WHERE listings.id = p_listing_id;

    -- Notify restaurant owner
    INSERT INTO notifications (user_id, type, title, body, reference_id)
    VALUES (
        v_listing.restaurant_id,
        'orderConfirmed',
        'New Order! 🎉',
        p_customer_name || ' ordered ' || v_listing.title,
        v_order.id::text
    );

    -- Notify customer
    INSERT INTO notifications (user_id, type, title, body, reference_id)
    VALUES (
        p_customer_id,
        'orderConfirmed',
        'Order Confirmed!',
        'Your order for ' || v_listing.title || ' is confirmed. Pickup by '
            || to_char(v_listing.pickup_end AT TIME ZONE 'UTC', 'HH12:MI AM') || ' UTC.',
        v_order.id::text
    );

    RETURN QUERY SELECT
        v_order.id, v_order.listing_id, v_order.customer_id, v_order.customer_name,
        v_order.restaurant_id, v_order.restaurant_name, v_order.listing_title,
        v_order.quantity, v_order.total_amount, v_order.status,
        v_order.pickup_deadline, v_order.qr_code, v_order.created_at,
        v_order.completed_at, v_order.payment_intent_id, v_order.special_instructions;
END;
$$;
