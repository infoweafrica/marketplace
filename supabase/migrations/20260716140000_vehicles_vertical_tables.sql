-- Resurrects the vehicles vertical, which — despite being fully described in
-- supabase_schema_verticals.sql and having hardened RLS written for it in
-- 20260715000003_27table_rls_rewrite.sql (guarded by `IF to_regclass(...) IS
-- NOT NULL`, so it silently no-op'd) — was confirmed via direct psql
-- inspection to never actually exist on the live database. The admin
-- moderation screen (admin_vehicles_screen.dart) and the new Vehicle Dealer
-- role both depend on this table existing.

CREATE TABLE IF NOT EXISTS public.vehicles (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  seller_id       TEXT REFERENCES public.users(id),
  seller_name     TEXT DEFAULT '',
  seller_phone    TEXT DEFAULT '',
  title           TEXT NOT NULL,
  description     TEXT DEFAULT '',
  make            TEXT NOT NULL,
  model           TEXT NOT NULL,
  year            INTEGER NOT NULL,
  mileage_km      INTEGER DEFAULT 0,
  condition       TEXT DEFAULT 'used',
  transmission    TEXT DEFAULT 'manual',
  fuel_type       TEXT DEFAULT 'petrol',
  body_type       TEXT DEFAULT '',
  color           TEXT DEFAULT '',
  price           NUMERIC(12,2) DEFAULT 0,
  currency        TEXT DEFAULT 'KES',
  is_negotiable   BOOLEAN DEFAULT TRUE,
  has_warranty    BOOLEAN DEFAULT FALSE,
  warranty_details TEXT,
  registration_number TEXT,
  vin_number      TEXT,
  ownership_type  TEXT DEFAULT 'private',
  ownership_docs  JSONB DEFAULT '[]'::JSONB,
  image_urls      JSONB DEFAULT '[]'::JSONB,
  video_urls      JSONB DEFAULT '[]'::JSONB,
  vehicle_history TEXT,
  inspection_status TEXT DEFAULT 'none',
  inspection_date TIMESTAMPTZ,
  inspection_report_url TEXT,
  country_code    TEXT DEFAULT 'KE',
  location        TEXT DEFAULT '',
  area            TEXT DEFAULT '',
  latitude        NUMERIC(10,7),
  longitude       NUMERIC(10,7),
  is_sold         BOOLEAN DEFAULT FALSE,
  sold_at         TIMESTAMPTZ,
  sold_to         TEXT,
  moderation_status TEXT DEFAULT 'pending',
  rejection_reason TEXT,
  view_count      INTEGER DEFAULT 0,
  inquiry_count   INTEGER DEFAULT 0,
  share_count     INTEGER DEFAULT 0,
  is_featured     BOOLEAN DEFAULT FALSE,
  featured_until  TIMESTAMPTZ,
  is_urgent       BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  expires_at      TIMESTAMPTZ DEFAULT (NOW() + INTERVAL '30 days')
);

CREATE TABLE IF NOT EXISTS public.vehicle_images (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id) ON DELETE CASCADE,
  url             TEXT NOT NULL,
  caption         TEXT DEFAULT '',
  sort_order      INTEGER DEFAULT 0,
  is_primary      BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.vehicle_inspections (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id),
  inspector_id    TEXT REFERENCES public.users(id),
  inspector_name  TEXT DEFAULT '',
  overall_score   NUMERIC(3,1) DEFAULT 0,
  engine_score    NUMERIC(3,1) DEFAULT 0,
  body_score      NUMERIC(3,1) DEFAULT 0,
  interior_score  NUMERIC(3,1) DEFAULT 0,
  tires_score     NUMERIC(3,1) DEFAULT 0,
  electronics_score NUMERIC(3,1) DEFAULT 0,
  notes           TEXT DEFAULT '',
  photos          JSONB DEFAULT '[]'::JSONB,
  status          TEXT DEFAULT 'pending',
  passed_at       TIMESTAMPTZ,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.vehicle_inquiries (
  id              TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
  vehicle_id      TEXT REFERENCES public.vehicles(id),
  buyer_id        TEXT REFERENCES public.users(id),
  buyer_name      TEXT DEFAULT '',
  buyer_phone     TEXT DEFAULT '',
  message         TEXT DEFAULT '',
  offer_price     NUMERIC(12,2),
  is_read         BOOLEAN DEFAULT FALSE,
  status          TEXT DEFAULT 'pending',
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_vehicles_seller     ON public.vehicles(seller_id);
CREATE INDEX IF NOT EXISTS idx_vehicles_created    ON public.vehicles(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_vimages_vehicle      ON public.vehicle_images(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinspections_vehicle ON public.vehicle_inspections(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinquiries_vehicle    ON public.vehicle_inquiries(vehicle_id);
CREATE INDEX IF NOT EXISTS idx_vinquiries_buyer      ON public.vehicle_inquiries(buyer_id);

ALTER TABLE public.vehicles            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_images      ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inspections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vehicle_inquiries   ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "vehicles_public_read" ON public.vehicles;
CREATE POLICY "vehicles_public_read" ON public.vehicles FOR SELECT TO authenticated, anon USING (true);
DROP POLICY IF EXISTS "vehicles_owner_insert" ON public.vehicles;
CREATE POLICY "vehicles_owner_insert" ON public.vehicles FOR INSERT TO authenticated
  WITH CHECK (seller_id = public.current_uid());
DROP POLICY IF EXISTS "vehicles_owner_update" ON public.vehicles;
CREATE POLICY "vehicles_owner_update" ON public.vehicles FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());

DROP POLICY IF EXISTS "vehicle_images_public_read" ON public.vehicle_images;
CREATE POLICY "vehicle_images_public_read" ON public.vehicle_images FOR SELECT TO authenticated, anon USING (true);
DROP POLICY IF EXISTS "vehicle_images_owner_write" ON public.vehicle_images;
CREATE POLICY "vehicle_images_owner_write" ON public.vehicle_images FOR ALL TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_images.vehicle_id) = public.current_uid()
  )
  WITH CHECK (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_images.vehicle_id) = public.current_uid()
  );

DROP POLICY IF EXISTS "vehicle_inquiries_parties_read" ON public.vehicle_inquiries;
CREATE POLICY "vehicle_inquiries_parties_read" ON public.vehicle_inquiries FOR SELECT TO authenticated
  USING (
    buyer_id = public.current_uid()
    OR public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inquiries.vehicle_id) = public.current_uid()
  );
DROP POLICY IF EXISTS "vehicle_inquiries_buyer_insert" ON public.vehicle_inquiries;
CREATE POLICY "vehicle_inquiries_buyer_insert" ON public.vehicle_inquiries FOR INSERT TO authenticated
  WITH CHECK (buyer_id = public.current_uid());
DROP POLICY IF EXISTS "vehicle_inquiries_seller_update" ON public.vehicle_inquiries;
CREATE POLICY "vehicle_inquiries_seller_update" ON public.vehicle_inquiries FOR UPDATE TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inquiries.vehicle_id) = public.current_uid()
  );

DROP POLICY IF EXISTS "vehicle_inspections_read" ON public.vehicle_inspections;
CREATE POLICY "vehicle_inspections_read" ON public.vehicle_inspections FOR SELECT TO authenticated
  USING (
    public.is_admin()
    OR (SELECT seller_id FROM public.vehicles WHERE id = vehicle_inspections.vehicle_id) = public.current_uid()
  );
DROP POLICY IF EXISTS "vehicle_inspections_admin_write" ON public.vehicle_inspections;
CREATE POLICY "vehicle_inspections_admin_write" ON public.vehicle_inspections FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());

ALTER TABLE public.vehicles ADD COLUMN IF NOT EXISTS is_active BOOLEAN DEFAULT TRUE;

-- VERIFY:
-- SELECT tablename, policyname, cmd FROM pg_policies
-- WHERE tablename IN ('vehicles','vehicle_images','vehicle_inspections','vehicle_inquiries')
-- ORDER BY tablename, policyname;
