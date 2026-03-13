-- ============================================================
-- 05_content.sql - Content & Social Module (~15 tables)
-- ============================================================

-- -----------------------------------------------------------
-- 1. post_categories
-- -----------------------------------------------------------
CREATE TABLE post_categories (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR(120) NOT NULL UNIQUE,
    slug        VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    parent_id   UUID REFERENCES post_categories(id) ON DELETE SET NULL,
    sort_order  INT NOT NULL DEFAULT 0,
    is_active   BOOLEAN NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE post_categories IS 'Categories for blog / content posts';

-- -----------------------------------------------------------
-- 2. posts
-- -----------------------------------------------------------
CREATE TABLE posts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    author_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    category_id     UUID REFERENCES post_categories(id) ON DELETE SET NULL,
    title           VARCHAR(500) NOT NULL,
    slug            VARCHAR(500) NOT NULL UNIQUE,
    excerpt         TEXT,
    body            TEXT NOT NULL,
    cover_image_url TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','archived','scheduled')),
    is_featured     BOOLEAN NOT NULL DEFAULT FALSE,
    allow_comments  BOOLEAN NOT NULL DEFAULT TRUE,
    view_count      INT NOT NULL DEFAULT 0 CHECK (view_count >= 0),
    like_count      INT NOT NULL DEFAULT 0 CHECK (like_count >= 0),
    metadata        JSONB DEFAULT '{}',
    published_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE posts IS 'Blog / content articles';
CREATE INDEX idx_posts_author   ON posts(author_id);
CREATE INDEX idx_posts_category ON posts(category_id);
CREATE INDEX idx_posts_status   ON posts(status);
CREATE INDEX idx_posts_published ON posts(published_at);

-- -----------------------------------------------------------
-- 3. tags (content tags)
-- -----------------------------------------------------------
CREATE TABLE tags (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name       VARCHAR(80) NOT NULL UNIQUE,
    slug       VARCHAR(80) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE tags IS 'Free-form content tags';

-- -----------------------------------------------------------
-- 4. post_tags
-- -----------------------------------------------------------
CREATE TABLE post_tags (
    post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    tag_id  UUID NOT NULL REFERENCES tags(id)  ON DELETE CASCADE,
    PRIMARY KEY (post_id, tag_id)
);
COMMENT ON TABLE post_tags IS 'Many-to-many: posts ↔ tags';

-- -----------------------------------------------------------
-- 5. comments
-- -----------------------------------------------------------
CREATE TABLE comments (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id     UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    author_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    parent_id   UUID REFERENCES comments(id) ON DELETE CASCADE,
    body        TEXT NOT NULL,
    is_approved BOOLEAN NOT NULL DEFAULT FALSE,
    is_pinned   BOOLEAN NOT NULL DEFAULT FALSE,
    like_count  INT NOT NULL DEFAULT 0 CHECK (like_count >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE comments IS 'User comments on posts (supports threading via parent_id)';
CREATE INDEX idx_comments_post   ON comments(post_id);
CREATE INDEX idx_comments_author ON comments(author_id);
CREATE INDEX idx_comments_parent ON comments(parent_id);

-- -----------------------------------------------------------
-- 6. comment_likes
-- -----------------------------------------------------------
CREATE TABLE comment_likes (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    comment_id UUID NOT NULL REFERENCES comments(id) ON DELETE CASCADE,
    user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(comment_id, user_id)
);
COMMENT ON TABLE comment_likes IS 'Users who liked a comment';
CREATE INDEX idx_comment_likes_comment ON comment_likes(comment_id);

-- -----------------------------------------------------------
-- 7. reviews
-- -----------------------------------------------------------
CREATE TABLE reviews (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id      UUID NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    order_item_id   UUID REFERENCES order_items(id),
    rating          SMALLINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    title           VARCHAR(255),
    body            TEXT,
    is_verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,
    is_approved     BOOLEAN NOT NULL DEFAULT FALSE,
    is_featured     BOOLEAN NOT NULL DEFAULT FALSE,
    helpful_count   INT NOT NULL DEFAULT 0 CHECK (helpful_count >= 0),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(product_id, user_id)
);
COMMENT ON TABLE reviews IS 'Product reviews and ratings';
CREATE INDEX idx_reviews_product ON reviews(product_id);
CREATE INDEX idx_reviews_user    ON reviews(user_id);
CREATE INDEX idx_reviews_rating  ON reviews(rating);

-- -----------------------------------------------------------
-- 8. review_images
-- -----------------------------------------------------------
CREATE TABLE review_images (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    review_id   UUID NOT NULL REFERENCES reviews(id) ON DELETE CASCADE,
    url         TEXT NOT NULL,
    alt_text    VARCHAR(255),
    sort_order  INT NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE review_images IS 'User-uploaded images attached to reviews';
CREATE INDEX idx_review_images_review ON review_images(review_id);

-- -----------------------------------------------------------
-- 9. review_helpfulness
-- -----------------------------------------------------------
CREATE TABLE review_helpfulness (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    review_id   UUID NOT NULL REFERENCES reviews(id) ON DELETE CASCADE,
    user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    is_helpful  BOOLEAN NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(review_id, user_id)
);
COMMENT ON TABLE review_helpfulness IS 'Was this review helpful? votes';
CREATE INDEX idx_review_helpful_review ON review_helpfulness(review_id);

-- -----------------------------------------------------------
-- 10. message_threads
-- -----------------------------------------------------------
CREATE TABLE message_threads (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject     VARCHAR(255),
    is_group    BOOLEAN NOT NULL DEFAULT FALSE,
    created_by  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE message_threads IS 'Conversation threads (DM or group)';

-- -----------------------------------------------------------
-- 11. messages
-- -----------------------------------------------------------
CREATE TABLE messages (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    thread_id   UUID NOT NULL REFERENCES message_threads(id) ON DELETE CASCADE,
    sender_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    body        TEXT NOT NULL,
    is_read     BOOLEAN NOT NULL DEFAULT FALSE,
    read_at     TIMESTAMPTZ,
    metadata    JSONB DEFAULT '{}',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE messages IS 'Messages within a conversation thread';
CREATE INDEX idx_messages_thread ON messages(thread_id);
CREATE INDEX idx_messages_sender ON messages(sender_id);

-- -----------------------------------------------------------
-- 12. notifications
-- -----------------------------------------------------------
CREATE TABLE notifications (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    notification_type VARCHAR(40) NOT NULL CHECK (notification_type IN ('order_update','promotion','comment','review','message','system','security','points')),
    title           VARCHAR(255) NOT NULL,
    body            TEXT,
    url             TEXT,
    is_read         BOOLEAN NOT NULL DEFAULT FALSE,
    read_at         TIMESTAMPTZ,
    channel         VARCHAR(20) DEFAULT 'in_app' CHECK (channel IN ('in_app','email','push','sms')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE notifications IS 'User notifications across all channels';
CREATE INDEX idx_notifications_user   ON notifications(user_id);
CREATE INDEX idx_notifications_unread ON notifications(user_id, is_read) WHERE is_read = FALSE;

-- -----------------------------------------------------------
-- 13. user_followers
-- -----------------------------------------------------------
CREATE TABLE user_followers (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    follower_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    followed_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(follower_id, followed_id),
    CHECK (follower_id <> followed_id)
);
COMMENT ON TABLE user_followers IS 'Social follow relationships between users';
CREATE INDEX idx_followers_follower ON user_followers(follower_id);
CREATE INDEX idx_followers_followed ON user_followers(followed_id);

-- -----------------------------------------------------------
-- 14. user_blocks
-- -----------------------------------------------------------
CREATE TABLE user_blocks (
    id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blocker_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    blocked_id  UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    reason      VARCHAR(255),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(blocker_id, blocked_id),
    CHECK (blocker_id <> blocked_id)
);
COMMENT ON TABLE user_blocks IS 'Users blocking other users';
CREATE INDEX idx_blocks_blocker ON user_blocks(blocker_id);

-- -----------------------------------------------------------
-- 15. content_reports
-- -----------------------------------------------------------
CREATE TABLE content_reports (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    reporter_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    content_type    VARCHAR(30) NOT NULL CHECK (content_type IN ('post','comment','review','message','user')),
    content_id      UUID NOT NULL,
    reason          VARCHAR(40) NOT NULL CHECK (reason IN ('spam','harassment','hate_speech','misinformation','nudity','violence','copyright','other')),
    description     TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','reviewing','resolved','dismissed')),
    reviewed_by     UUID REFERENCES users(id),
    reviewed_at     TIMESTAMPTZ,
    resolution_note TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
COMMENT ON TABLE content_reports IS 'User-submitted content moderation reports';
CREATE INDEX idx_content_reports_status ON content_reports(status);
CREATE INDEX idx_content_reports_type   ON content_reports(content_type, content_id);

-- -----------------------------------------------------------
-- VIEW: v_post_engagement
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_post_engagement AS
SELECT
    p.id,
    p.title,
    p.slug,
    p.status,
    p.published_at,
    u.username      AS author,
    pc.name         AS category,
    p.view_count,
    p.like_count,
    COUNT(DISTINCT c.id)  AS comment_count,
    ARRAY_AGG(DISTINCT t.name) FILTER (WHERE t.name IS NOT NULL) AS tag_names
FROM posts p
JOIN users u               ON u.id = p.author_id
LEFT JOIN post_categories pc ON pc.id = p.category_id
LEFT JOIN comments c        ON c.post_id = p.id AND c.is_approved = TRUE
LEFT JOIN post_tags pt      ON pt.post_id = p.id
LEFT JOIN tags t            ON t.id = pt.tag_id
GROUP BY p.id, p.title, p.slug, p.status, p.published_at, u.username, pc.name, p.view_count, p.like_count;

COMMENT ON VIEW v_post_engagement IS 'Post engagement metrics with author, category, tags';

-- -----------------------------------------------------------
-- VIEW: v_product_rating_summary
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW v_product_rating_summary AS
SELECT
    p.id           AS product_id,
    p.name         AS product_name,
    COUNT(r.id)    AS review_count,
    ROUND(AVG(r.rating), 2) AS avg_rating,
    COUNT(*) FILTER (WHERE r.rating = 5) AS five_star,
    COUNT(*) FILTER (WHERE r.rating = 4) AS four_star,
    COUNT(*) FILTER (WHERE r.rating = 3) AS three_star,
    COUNT(*) FILTER (WHERE r.rating = 2) AS two_star,
    COUNT(*) FILTER (WHERE r.rating = 1) AS one_star
FROM products p
LEFT JOIN reviews r ON r.product_id = p.id AND r.is_approved = TRUE
GROUP BY p.id, p.name;

COMMENT ON VIEW v_product_rating_summary IS 'Product rating distribution and averages';
