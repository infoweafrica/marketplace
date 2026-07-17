-- user_activities had no RLS at all since it was created — fine while nothing
-- wrote to it, but RecommendationDatasource.logActivity now inserts real rows
-- here on every product view, so it needs to be locked down before that ships:
-- without this, any authenticated (or anon, depending on key) caller could
-- read or write any other user's behavioral activity log via the REST API.

ALTER TABLE public.user_activities ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can insert their own activity"
ON public.user_activities FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can view their own activity"
ON public.user_activities FOR SELECT
USING (auth.uid() = user_id);

-- Precomputed profiles/cache aren't populated by any job yet, but lock them
-- down too now rather than leaving them open until that's built.
ALTER TABLE public.user_interest_profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own interest profile"
ON public.user_interest_profiles FOR SELECT
USING (auth.uid() = user_id);

ALTER TABLE public.recommendation_cache ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own recommendation cache"
ON public.recommendation_cache FOR SELECT
USING (auth.uid() = user_id);
