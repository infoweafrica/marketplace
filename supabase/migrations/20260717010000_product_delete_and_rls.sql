-- Two issues found together while fixing "seller deletes ad but it stays
-- visible":
--
-- 1) deleteProduct() only ever did is_available=false, stock_quantity=0 —
--    the exact same fields _toggleAvailability() uses for "mark as sold".
--    getSellerProducts() has no filter at all, so a "deleted" ad never left
--    the seller's own dashboard; it just silently relabeled itself "Sold".
--    A real hard DELETE isn't safe here either — chats.product_id,
--    community_flags.product_id (NO ACTION) and escrow_transactions.listing_id
--    (RESTRICT) all reference products.id, so hard-deleting any product a
--    buyer has ever messaged about, flagged, or transacted on would throw a
--    foreign key violation. A dedicated soft-delete flag is the only option
--    that (a) always succeeds and (b) doesn't collide with "sold".
--
-- 2) products RLS was still the original wide-open template ("Allow
--    delete"/"Allow update" USING(true), "Allow insert" with no ownership
--    check) — confirmed live, never hardened despite every other core table
--    (vehicles, employer_profiles, chat_conversations, etc.) already having
--    been fixed to the owner-or-admin pattern this session. Any authenticated
--    caller could edit or delete any seller's product. Hardening it here
--    since it's the exact table already being touched.

ALTER TABLE public.products ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN DEFAULT FALSE;
CREATE INDEX IF NOT EXISTS idx_products_is_deleted ON public.products(is_deleted);

DROP POLICY IF EXISTS "Allow public read" ON public.products;
DROP POLICY IF EXISTS "Allow insert" ON public.products;
DROP POLICY IF EXISTS "Allow update" ON public.products;
DROP POLICY IF EXISTS "Allow delete" ON public.products;
DROP POLICY IF EXISTS "products_insert_all" ON public.products;

CREATE POLICY "products_public_read" ON public.products FOR SELECT TO authenticated, anon USING (true);
CREATE POLICY "products_owner_insert" ON public.products FOR INSERT TO authenticated
  WITH CHECK (seller_id = public.current_uid());
CREATE POLICY "products_owner_update" ON public.products FOR UPDATE TO authenticated
  USING (seller_id = public.current_uid() OR public.is_admin());
CREATE POLICY "products_admin_delete" ON public.products FOR DELETE TO authenticated
  USING (public.is_admin());

-- VERIFY:
-- SELECT policyname, cmd, qual FROM pg_policies WHERE tablename = 'products' ORDER BY policyname;
