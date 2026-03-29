-- ============================================================
-- Greedy Bites: Blog Posts & Media Enhancement Migration
-- Run this in Supabase Dashboard > SQL Editor
-- ============================================================

-- 1. Add restaurant association and media columns to blog_posts
ALTER TABLE blog_posts
  ADD COLUMN IF NOT EXISTS restaurant_id UUID REFERENCES restaurants(id),
  ADD COLUMN IF NOT EXISTS restaurant_name TEXT,
  ADD COLUMN IF NOT EXISTS media_urls TEXT,
  ADD COLUMN IF NOT EXISTS is_collaboration BOOLEAN DEFAULT FALSE;

-- 2. Add ambiance_photos to restaurants
ALTER TABLE restaurants
  ADD COLUMN IF NOT EXISTS ambiance_photos TEXT;

-- 3. Create blog_comments table for post feedback
CREATE TABLE IF NOT EXISTS blog_comments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  post_id UUID NOT NULL REFERENCES blog_posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 4. Create index for faster restaurant-based queries
CREATE INDEX IF NOT EXISTS idx_blog_posts_restaurant_id ON blog_posts(restaurant_id);
CREATE INDEX IF NOT EXISTS idx_blog_posts_status ON blog_posts(status);
CREATE INDEX IF NOT EXISTS idx_blog_comments_post_id ON blog_comments(post_id);

-- 5. Enable RLS on blog_comments
ALTER TABLE blog_comments ENABLE ROW LEVEL SECURITY;

-- Allow anyone to read comments
CREATE POLICY "Anyone can read comments"
  ON blog_comments FOR SELECT
  USING (true);

-- Allow authenticated users to insert comments
CREATE POLICY "Authenticated users can insert comments"
  ON blog_comments FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Allow users to delete their own comments
CREATE POLICY "Users can delete own comments"
  ON blog_comments FOR DELETE
  USING (auth.uid() = user_id);

-- 6. Storage Bucket for Media
-- Creates a public bucket named 'media' if it doesn't exist
INSERT INTO storage.buckets (id, name, public) 
VALUES ('media', 'media', true) 
ON CONFLICT (id) DO NOTHING;

-- Allow public access to read media
CREATE POLICY "Public media access"
  ON storage.objects FOR SELECT
  USING ( bucket_id = 'media' );

-- Allow authenticated users to upload media
CREATE POLICY "Authenticated users can upload media"
  ON storage.objects FOR INSERT
  WITH CHECK ( bucket_id = 'media' AND auth.role() = 'authenticated' );

-- Allow authenticated users to update/delete their own media
CREATE POLICY "Users can update/delete own media"
  ON storage.objects FOR UPDATE
  USING ( bucket_id = 'media' AND auth.role() = 'authenticated' );

CREATE POLICY "Users can delete own media"
  ON storage.objects FOR DELETE
  USING ( bucket_id = 'media' AND auth.role() = 'authenticated' );

-- Comments for documentation
COMMENT ON COLUMN blog_posts.restaurant_id IS 'Links the post/reel to a specific restaurant';
COMMENT ON COLUMN blog_posts.restaurant_name IS 'Denormalized restaurant name for faster queries';
COMMENT ON COLUMN blog_posts.media_urls IS 'Comma-separated list of media URLs (photos/videos)';
COMMENT ON COLUMN blog_posts.is_collaboration IS 'True if this is a promoted collaboration with the restaurant';
COMMENT ON COLUMN restaurants.ambiance_photos IS 'Comma-separated list of ambiance photos uploaded by restaurant owner';
