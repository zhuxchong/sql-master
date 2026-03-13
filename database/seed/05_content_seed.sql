-- ============================================================
-- 05_content_seed.sql - Content & Social seed data
-- ============================================================

-- -----------------------------------------------------------
-- Post categories (15)
-- -----------------------------------------------------------
INSERT INTO post_categories (name, slug, description, sort_order, is_active) VALUES
('Technology',       'technology',       'Tech news and updates',           1, TRUE),
('Product Reviews',  'product-reviews',  'In-depth product reviews',        2, TRUE),
('How-To Guides',    'how-to-guides',    'Step-by-step tutorials',          3, TRUE),
('Industry News',    'industry-news',    'Latest industry developments',    4, TRUE),
('Company Updates',  'company-updates',  'News from our company',           5, TRUE),
('Tips & Tricks',    'tips-tricks',      'Useful tips and tricks',          6, TRUE),
('Best Of',          'best-of',          'Best product compilations',       7, TRUE),
('Deals & Offers',   'deals-offers',     'Latest deals and promotions',     8, TRUE),
('Lifestyle',        'lifestyle',        'Lifestyle and wellness',          9, TRUE),
('Sustainability',   'sustainability',   'Green and eco-friendly topics',  10, TRUE),
('Behind the Scenes','behind-the-scenes','Inside look at our operations', 11, TRUE),
('Customer Stories', 'customer-stories', 'Success stories from customers', 12, TRUE),
('Events',          'events',            'Upcoming and past events',       13, TRUE),
('Comparisons',     'comparisons',       'Product comparison articles',    14, TRUE),
('FAQ',             'faq',               'Frequently asked questions',     15, TRUE);

-- -----------------------------------------------------------
-- Posts (3,000)
-- -----------------------------------------------------------
INSERT INTO posts (author_id, category_id, title, slug, excerpt, body, status, is_featured, allow_comments, view_count, like_count, published_at, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (SELECT id FROM post_categories ORDER BY random() LIMIT 1),
    title_prefix || ' ' || title_topic || ' in ' || (2024 + floor(random() * 3)::int),
    LOWER(REPLACE(REPLACE(title_prefix || '-' || title_topic || '-' || n, ' ', '-'), '''', '')) ,
    'A comprehensive look at ' || title_topic || '.',
    'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris. ' ||
    'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. ' ||
    'Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum. ' ||
    'This article covers everything you need to know about ' || title_topic || '. ' ||
    'We explore the key features, benefits, and practical applications that make this topic relevant for modern consumers.',
    (ARRAY['published','published','published','published','draft','archived','scheduled'])[1 + floor(random() * 7)::int],
    random() < 0.05,
    random() < 0.9,
    floor(random() * 50000)::int,
    floor(random() * 5000)::int,
    CASE WHEN random() < 0.8 THEN NOW() - (random() * INTERVAL '730 days') ELSE NULL END,
    NOW() - (random() * INTERVAL '730 days')
FROM (
    SELECT
        n,
        (ARRAY['The Ultimate Guide to','Top 10','How to Choose','Understanding','Review:',
               'Best Practices for','Why You Need','Complete Guide to','Introduction to','Deep Dive into'])[1 + floor(random() * 10)::int] AS title_prefix,
        (ARRAY['Wireless Headphones','Smart Home Devices','Laptops','Fitness Trackers','Kitchen Gadgets',
               'Gaming Accessories','Photography Equipment','Sustainable Products','Home Office Setup','Outdoor Gear',
               'Budget Electronics','Premium Audio','Smart Watches','Ergonomic Furniture','Productivity Tools',
               'Travel Accessories','Health Monitors','Electric Vehicles','Streaming Devices','Home Security'])[1 + floor(random() * 20)::int] AS title_topic
    FROM generate_series(1, 3000) n
) sub;

-- -----------------------------------------------------------
-- Tags (50)
-- -----------------------------------------------------------
INSERT INTO tags (name, slug)
SELECT tag, LOWER(REPLACE(tag, ' ', '-'))
FROM (VALUES
    ('technology'),('gadgets'),('reviews'),('how-to'),('deals'),
    ('smart-home'),('wearables'),('gaming'),('photography'),('audio'),
    ('fitness'),('outdoor'),('sustainability'),('diy'),('budget'),
    ('premium'),('wireless'),('portable'),('ergonomic'),('productivity'),
    ('travel'),('home-office'),('kitchen'),('fashion-tech'),('security'),
    ('ai'),('iot'),('5g'),('usb-c'),('bluetooth'),
    ('noise-cancelling'),('waterproof'),('solar'),('recycled'),('minimalist'),
    ('vintage'),('retro'),('futuristic'),('compact'),('professional'),
    ('beginner'),('advanced'),('comparison'),('unboxing'),('first-look'),
    ('long-term'),('update'),('seasonal'),('gift-guide'),('essential')
) AS t(tag);

-- -----------------------------------------------------------
-- Post tags (~9,000)
-- -----------------------------------------------------------
INSERT INTO post_tags (post_id, tag_id)
SELECT p.id, t.id
FROM (SELECT id FROM posts ORDER BY random() LIMIT 2500) p
CROSS JOIN LATERAL (SELECT id FROM tags ORDER BY random() LIMIT 3) t
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- Comments (20,000)
-- -----------------------------------------------------------
INSERT INTO comments (post_id, author_id, body, is_approved, is_pinned, like_count, created_at)
SELECT
    (SELECT id FROM posts WHERE status = 'published' ORDER BY random() LIMIT 1),
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY[
        'Great article! Very informative.',
        'Thanks for sharing this. Really helpful.',
        'I disagree with some points but overall good read.',
        'Can you elaborate more on this topic?',
        'This helped me make my purchase decision.',
        'Bookmarking this for later reference.',
        'I have been looking for this information. Thanks!',
        'Well written and comprehensive.',
        'Could you do a follow-up article?',
        'Interesting perspective on this subject.',
        'I had a different experience with this product.',
        'Would love to see more comparisons like this.',
        'This confirmed what I was already thinking.',
        'Excellent breakdown of the features!',
        'Sharing this with friends who are interested.'
    ])[1 + floor(random() * 15)::int],
    random() < 0.85,
    random() < 0.02,
    floor(random() * 100)::int,
    NOW() - (random() * INTERVAL '365 days')
FROM generate_series(1, 20000);

-- Add some threaded replies (~3,000)
INSERT INTO comments (post_id, author_id, parent_id, body, is_approved, like_count, created_at)
SELECT
    c.post_id,
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    c.id,
    (ARRAY[
        'Thanks for your comment! I agree.',
        'Good point, I had not considered that.',
        'I had the same experience.',
        'Can you share more details?',
        'That is a valid perspective.'
    ])[1 + floor(random() * 5)::int],
    TRUE,
    floor(random() * 20)::int,
    c.created_at + (random() * INTERVAL '7 days')
FROM (SELECT id, post_id, created_at FROM comments WHERE parent_id IS NULL ORDER BY random() LIMIT 3000) c;

-- -----------------------------------------------------------
-- Comment likes (~10,000)
-- -----------------------------------------------------------
INSERT INTO comment_likes (comment_id, user_id)
SELECT c.id, u.id
FROM (SELECT id FROM comments ORDER BY random() LIMIT 5000) c
CROSS JOIN LATERAL (SELECT id FROM users ORDER BY random() LIMIT 2) u
ON CONFLICT (comment_id, user_id) DO NOTHING;

-- -----------------------------------------------------------
-- Reviews (20,000)
-- -----------------------------------------------------------
INSERT INTO reviews (product_id, user_id, rating, title, body, is_verified_purchase, is_approved, is_featured, helpful_count, created_at)
SELECT
    sub.product_id,
    sub.user_id,
    (ARRAY[1,2,3,3,4,4,4,5,5,5])[1 + floor(random() * 10)::int],
    (ARRAY['Great product!','Decent quality','Not what I expected','Highly recommended','Good value for money',
           'Exceeded expectations','Average product','Best purchase ever','Works as described','Disappointing quality'])[1 + floor(random() * 10)::int],
    (ARRAY[
        'I have been using this for a few weeks now and I am very satisfied with the quality.',
        'The product works as advertised. Build quality is solid.',
        'Good value for the price. Would recommend to others.',
        'Not the best I have used but it gets the job done.',
        'Absolutely love this product! Will definitely buy again.',
        'Product arrived on time and was well packaged.',
        'Quality could be better for the price point.',
        'This is exactly what I was looking for. Great purchase!',
        'It is okay, nothing special but does what it needs to do.',
        'Fantastic product! The features are amazing and it is easy to use.'
    ])[1 + floor(random() * 10)::int],
    random() < 0.7,
    random() < 0.9,
    random() < 0.03,
    floor(random() * 200)::int,
    NOW() - (random() * INTERVAL '365 days')
FROM (
    SELECT p.id AS product_id, u.id AS user_id
    FROM (SELECT id FROM products ORDER BY random() LIMIT 4000) p
    CROSS JOIN LATERAL (SELECT id FROM users ORDER BY random() LIMIT 5) u
    LIMIT 20000
) sub
ON CONFLICT (product_id, user_id) DO NOTHING;

-- -----------------------------------------------------------
-- Review images (~5,000)
-- -----------------------------------------------------------
INSERT INTO review_images (review_id, url, alt_text, sort_order)
SELECT
    r.id,
    'https://cdn.example.com/reviews/' || r.id || '/img' || img_n || '.jpg',
    'Review image ' || img_n,
    img_n
FROM (SELECT id FROM reviews ORDER BY random() LIMIT 2500) r
CROSS JOIN generate_series(1, 2) img_n;

-- -----------------------------------------------------------
-- Review helpfulness (~15,000)
-- -----------------------------------------------------------
INSERT INTO review_helpfulness (review_id, user_id, is_helpful)
SELECT
    r.id,
    u.id,
    random() < 0.75
FROM (SELECT id FROM reviews ORDER BY random() LIMIT 5000) r
CROSS JOIN LATERAL (SELECT id FROM users ORDER BY random() LIMIT 3) u
ON CONFLICT (review_id, user_id) DO NOTHING;

-- -----------------------------------------------------------
-- Message threads (2,000)
-- -----------------------------------------------------------
INSERT INTO message_threads (subject, is_group, created_by, created_at)
SELECT
    CASE WHEN random() < 0.7
        THEN (ARRAY['Question about order','Product inquiry','Support request','General feedback','Return request',
                     'Shipping inquiry','Account issue','Payment question'])[1 + floor(random() * 8)::int]
        ELSE NULL END,
    random() < 0.1,
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    NOW() - (random() * INTERVAL '365 days')
FROM generate_series(1, 2000);

-- -----------------------------------------------------------
-- Messages (10,000)
-- -----------------------------------------------------------
INSERT INTO messages (thread_id, sender_id, body, is_read, read_at, created_at)
SELECT
    mt.id,
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY[
        'Hi, I have a question about my recent order.',
        'Thank you for reaching out. How can I help?',
        'Can you check the status of my shipment?',
        'Your order is currently being processed.',
        'When can I expect delivery?',
        'The estimated delivery date is within 3-5 business days.',
        'Thank you for the quick response!',
        'You are welcome! Is there anything else I can help with?',
        'No, that is all. Thanks!',
        'Great, have a wonderful day!'
    ])[1 + floor(random() * 10)::int],
    random() < 0.7,
    CASE WHEN random() < 0.7 THEN mt.created_at + (random() * INTERVAL '2 hours') ELSE NULL END,
    mt.created_at + (msg_n * INTERVAL '5 minutes')
FROM message_threads mt
CROSS JOIN generate_series(1, 5) msg_n
LIMIT 10000;

-- -----------------------------------------------------------
-- Notifications (50,000)
-- -----------------------------------------------------------
INSERT INTO notifications (user_id, notification_type, title, body, url, is_read, read_at, channel, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    (ARRAY['order_update','promotion','comment','review','message','system','security','points'])[1 + floor(random() * 8)::int],
    (ARRAY['Your order has shipped','New promotion available','Someone commented on your post',
           'New review on your product','You have a new message','System maintenance scheduled',
           'New login from unknown device','You earned bonus points'])[1 + floor(random() * 8)::int],
    'Click to view details.',
    '/notifications/' || n,
    random() < 0.6,
    CASE WHEN random() < 0.6 THEN NOW() - (random() * INTERVAL '30 days') ELSE NULL END,
    (ARRAY['in_app','email','push','sms'])[1 + floor(random() * 4)::int],
    NOW() - (random() * INTERVAL '365 days')
FROM generate_series(1, 50000) n;

-- -----------------------------------------------------------
-- User followers (~10,000)
-- -----------------------------------------------------------
INSERT INTO user_followers (follower_id, followed_id)
SELECT u1.id, u2.id
FROM (SELECT id FROM users ORDER BY random() LIMIT 2000) u1
CROSS JOIN LATERAL (SELECT id FROM users WHERE id <> u1.id ORDER BY random() LIMIT 5) u2
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- User blocks (~500)
-- -----------------------------------------------------------
INSERT INTO user_blocks (blocker_id, blocked_id, reason)
SELECT u1.id, u2.id, (ARRAY['Spam','Harassment','Unwanted messages',NULL])[1 + floor(random() * 4)::int]
FROM (SELECT id FROM users ORDER BY random() LIMIT 250) u1
CROSS JOIN LATERAL (SELECT id FROM users WHERE id <> u1.id ORDER BY random() LIMIT 2) u2
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------
-- Content reports (1,000)
-- -----------------------------------------------------------
INSERT INTO content_reports (reporter_id, content_type, content_id, reason, description, status, created_at)
SELECT
    (SELECT id FROM users ORDER BY random() LIMIT 1),
    content_type,
    content_id,
    (ARRAY['spam','harassment','hate_speech','misinformation','copyright','other'])[1 + floor(random() * 6)::int],
    CASE WHEN random() < 0.5 THEN 'Reported for violating community guidelines' ELSE NULL END,
    (ARRAY['pending','pending','reviewing','resolved','dismissed'])[1 + floor(random() * 5)::int],
    NOW() - (random() * INTERVAL '180 days')
FROM (
    (SELECT 'comment'::varchar(30) AS content_type, id AS content_id FROM comments ORDER BY random() LIMIT 500)
    UNION ALL
    (SELECT 'review'::varchar(30), id FROM reviews ORDER BY random() LIMIT 300)
    UNION ALL
    (SELECT 'post'::varchar(30), id FROM posts ORDER BY random() LIMIT 200)
) reports;
