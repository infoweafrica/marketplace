-- Property Agent role + the properties vertical. Unlike vehicles, nothing
-- for property exists yet — property listings today are just generic
-- `products` rows with category_id='property'. This adds a dedicated
-- properties table (mirrors the vehicles table's level of detail) plus an
-- inquiries table (mirrors vehicle_inquiries), and a lightweight identity
-- profile for the role (mirrors employer_profiles/vehicle_dealer_profiles).

CREATE TABLE IF NOT EXISTS public.property_agent_profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
    agency_name VARCHAR(255),
    license_number VARCHAR(100),
    years_experience INTEGER,
    service_areas TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE public.property_agent_profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own property agent profile" ON public.property_agent_profiles;
CREATE POLICY "Users manage own property agent profile" ON public.property_agent_profiles
    FOR ALL USING (user_id = public.current_uid()) WITH CHECK (user_id = public.current_uid());

CREATE TABLE IF NOT EXISTS public.properties (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    agent_id TEXT REFERENCES public.users(id),
    agent_name TEXT DEFAULT '',
    agent_phone TEXT DEFAULT '',
    title TEXT NOT NULL,
    description TEXT DEFAULT '',
    property_type TEXT DEFAULT 'house',
    listing_type TEXT DEFAULT 'sale',
    price NUMERIC(14,2) DEFAULT 0,
    currency TEXT DEFAULT 'MWK',
    is_negotiable BOOLEAN DEFAULT TRUE,
    bedrooms INTEGER,
    bathrooms INTEGER,
    size_sqm NUMERIC(10,2),
    furnished BOOLEAN DEFAULT FALSE,
    amenities JSONB DEFAULT '[]'::JSONB,
    image_urls JSONB DEFAULT '[]'::JSONB,
    video_urls JSONB DEFAULT '[]'::JSONB,
    country_code TEXT DEFAULT 'MW',
    location TEXT DEFAULT '',
    area TEXT DEFAULT '',
    latitude NUMERIC(10,7),
    longitude NUMERIC(10,7),
    is_sold_or_rented BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    moderation_status TEXT DEFAULT 'pending',
    rejection_reason TEXT,
    view_count INTEGER DEFAULT 0,
    inquiry_count INTEGER DEFAULT 0,
    is_featured BOOLEAN DEFAULT FALSE,
    featured_until TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '30 days')
);

CREATE INDEX IF NOT EXISTS idx_properties_agent ON public.properties(agent_id);
CREATE INDEX IF NOT EXISTS idx_properties_type ON public.properties(property_type);
CREATE INDEX IF NOT EXISTS idx_properties_listing_type ON public.properties(listing_type);
CREATE INDEX IF NOT EXISTS idx_properties_created ON public.properties(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_properties_featured ON public.properties(is_featured);

CREATE TABLE IF NOT EXISTS public.property_inquiries (
    id TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    property_id TEXT REFERENCES public.properties(id),
    buyer_id TEXT REFERENCES public.users(id),
    buyer_name TEXT DEFAULT '',
    buyer_phone TEXT DEFAULT '',
    message TEXT DEFAULT '',
    offer_price NUMERIC(14,2),
    is_read BOOLEAN DEFAULT FALSE,
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pinquiries_property ON public.property_inquiries(property_id);
CREATE INDEX IF NOT EXISTS idx_pinquiries_buyer ON public.property_inquiries(buyer_id);

ALTER TABLE public.properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.property_inquiries ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF to_regclass('public.properties') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "properties_public_read" ON public.properties$sql$;
    EXECUTE $sql$CREATE POLICY "properties_public_read" ON public.properties FOR SELECT TO authenticated, anon USING (true)$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "properties_owner_insert" ON public.properties$sql$;
    EXECUTE $sql$CREATE POLICY "properties_owner_insert" ON public.properties FOR INSERT TO authenticated
  WITH CHECK (agent_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "properties_owner_update" ON public.properties$sql$;
    EXECUTE $sql$CREATE POLICY "properties_owner_update" ON public.properties FOR UPDATE TO authenticated
  USING (agent_id = public.current_uid() OR public.is_admin())$sql$;
  END IF;
END $$;

DO $$
BEGIN
  IF to_regclass('public.property_inquiries') IS NOT NULL THEN
    EXECUTE $sql$DROP POLICY IF EXISTS "property_inquiries_parties_read" ON public.property_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "property_inquiries_parties_read" ON public.property_inquiries FOR SELECT TO authenticated
  USING (
    buyer_id = public.current_uid()
    OR public.is_admin()
    OR (SELECT agent_id FROM public.properties WHERE id = property_inquiries.property_id) = public.current_uid()
  )$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "property_inquiries_buyer_insert" ON public.property_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "property_inquiries_buyer_insert" ON public.property_inquiries FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid())$sql$;
    EXECUTE $sql$DROP POLICY IF EXISTS "property_inquiries_agent_update" ON public.property_inquiries$sql$;
    EXECUTE $sql$CREATE POLICY "property_inquiries_agent_update" ON public.property_inquiries FOR UPDATE TO authenticated
  USING (
    public.is_admin()
    OR (SELECT agent_id FROM public.properties WHERE id = property_inquiries.property_id) = public.current_uid()
  )$sql$;
  END IF;
END $$;

-- VERIFY — run after applying:
-- SELECT tablename, policyname, cmd, qual, with_check FROM pg_policies
-- WHERE tablename IN ('property_agent_profiles','properties','property_inquiries')
-- ORDER BY tablename, policyname;
-- Expect: property_agent_profiles has 1 policy; properties has 3
-- (public_read/owner_insert/owner_update); property_inquiries has 3
-- (parties_read/buyer_insert/agent_update).
