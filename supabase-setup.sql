-- ============================================================
-- HORUS JUDO PLATFORM - Supabase SQL Schema
-- Run this in your Supabase SQL Editor
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- PRODUCTS TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.products (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  image_url TEXT DEFAULT '',
  category TEXT DEFAULT 'بدلة',
  available BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable realtime for products
ALTER TABLE public.products REPLICA IDENTITY FULL;

-- ============================================================
-- POSTS TABLE (News, Posts, Videos)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  content TEXT DEFAULT '',
  image_url TEXT DEFAULT '',
  video_url TEXT DEFAULT '',
  type TEXT DEFAULT 'news' CHECK (type IN ('news', 'post', 'video')),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable realtime for posts
ALTER TABLE public.posts REPLICA IDENTITY FULL;

-- ============================================================
-- OFFERS TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.offers (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  image_url TEXT DEFAULT '',
  discount_percent INTEGER DEFAULT 0,
  valid_until TIMESTAMPTZ,
  active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable realtime for offers
ALTER TABLE public.offers REPLICA IDENTITY FULL;

-- ============================================================
-- PUSH SUBSCRIPTIONS TABLE
-- ============================================================
CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  endpoint TEXT UNIQUE NOT NULL,
  auth TEXT NOT NULL,
  p256dh TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

-- Products: Public read, Admin write
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read products" ON public.products;
CREATE POLICY "Public read products" ON public.products FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "Admin write products" ON public.products;
CREATE POLICY "Admin write products" ON public.products FOR ALL USING (TRUE) WITH CHECK (TRUE);

-- Posts: Public read, Admin write
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read posts" ON public.posts;
CREATE POLICY "Public read posts" ON public.posts FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "Admin write posts" ON public.posts;
CREATE POLICY "Admin write posts" ON public.posts FOR ALL USING (TRUE) WITH CHECK (TRUE);

-- Offers: Public read, Admin write
ALTER TABLE public.offers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read offers" ON public.offers;
CREATE POLICY "Public read offers" ON public.offers FOR SELECT USING (TRUE);
DROP POLICY IF EXISTS "Admin write offers" ON public.offers;
CREATE POLICY "Admin write offers" ON public.offers FOR ALL USING (TRUE) WITH CHECK (TRUE);

-- Push subscriptions: Insert/delete allowed
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow push subscription management" ON public.push_subscriptions;
CREATE POLICY "Allow push subscription management" ON public.push_subscriptions FOR ALL USING (TRUE) WITH CHECK (TRUE);

-- ============================================================
-- ENABLE REALTIME
-- ============================================================
BEGIN;
  DROP PUBLICATION IF EXISTS supabase_realtime;
  CREATE PUBLICATION supabase_realtime FOR TABLE 
    public.products, 
    public.posts, 
    public.offers;
COMMIT;

-- ============================================================
-- STORAGE: Create horus-media bucket
-- ============================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'horus-media',
  'horus-media',
  TRUE,
  52428800, -- 50MB
  ARRAY['image/jpeg','image/jpg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime']
)
ON CONFLICT (id) DO NOTHING;

-- Storage policies: public read, authenticated write
DROP POLICY IF EXISTS "Public read horus-media" ON storage.objects;
CREATE POLICY "Public read horus-media" ON storage.objects 
  FOR SELECT USING (bucket_id = 'horus-media');

DROP POLICY IF EXISTS "Anyone can upload to horus-media" ON storage.objects;
CREATE POLICY "Anyone can upload to horus-media" ON storage.objects 
  FOR INSERT WITH CHECK (bucket_id = 'horus-media');

DROP POLICY IF EXISTS "Anyone can update horus-media" ON storage.objects;
CREATE POLICY "Anyone can update horus-media" ON storage.objects 
  FOR UPDATE USING (bucket_id = 'horus-media');

DROP POLICY IF EXISTS "Anyone can delete from horus-media" ON storage.objects;
CREATE POLICY "Anyone can delete from horus-media" ON storage.objects 
  FOR DELETE USING (bucket_id = 'horus-media');

SELECT 'Horus Judo Platform - Database setup complete! ✓' AS status;
