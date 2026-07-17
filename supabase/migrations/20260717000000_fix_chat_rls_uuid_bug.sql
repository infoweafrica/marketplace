-- chat_conversations/chat_messages RLS used raw auth.uid() (casts the JWT
-- `sub` claim to ::uuid) instead of public.current_uid() (reads it as text).
-- Since this app authenticates via Firebase (UIDs are alphanumeric strings,
-- not valid Postgres UUIDs), every single policy evaluation on these two
-- tables threw "invalid input syntax for type uuid" for every real user —
-- breaking the entire messaging feature (conversation list AND messages)
-- outright, not just an edge case. Same root cause already fixed elsewhere
-- in this app's history (user_roles, employer_profiles, products, vehicles,
-- etc.) — this pair of tables was simply never covered by that cleanup.

DROP POLICY IF EXISTS "Users can create conversations" ON public.chat_conversations;
CREATE POLICY "Users can create conversations" ON public.chat_conversations
  FOR INSERT WITH CHECK (public.current_uid() = ANY (participant_ids));

DROP POLICY IF EXISTS "Users can read their conversations" ON public.chat_conversations;
CREATE POLICY "Users can read their conversations" ON public.chat_conversations
  FOR SELECT USING (public.current_uid() = ANY (participant_ids));

DROP POLICY IF EXISTS "Users can update their conversations" ON public.chat_conversations;
CREATE POLICY "Users can update their conversations" ON public.chat_conversations
  FOR UPDATE USING (public.current_uid() = ANY (participant_ids));

DROP POLICY IF EXISTS "Users can read chat messages" ON public.chat_messages;
CREATE POLICY "Users can read chat messages" ON public.chat_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.chat_conversations c
      WHERE c.id = chat_messages.chat_id
        AND public.current_uid() = ANY (c.participant_ids)
    )
  );

DROP POLICY IF EXISTS "Users can send chat messages" ON public.chat_messages;
CREATE POLICY "Users can send chat messages" ON public.chat_messages
  FOR INSERT WITH CHECK (
    public.current_uid() = sender_id
    AND EXISTS (
      SELECT 1 FROM public.chat_conversations c
      WHERE c.id = chat_messages.chat_id
        AND public.current_uid() = ANY (c.participant_ids)
    )
  );

-- VERIFY:
-- SELECT tablename, policyname, cmd, qual, with_check FROM pg_policies
-- WHERE tablename IN ('chat_conversations','chat_messages') ORDER BY tablename, policyname;
