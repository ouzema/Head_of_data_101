-- ================================================================
-- FIX: Add Missing Product Categories
-- ================================================================
-- Run this AFTER importing product_category_translation
-- and BEFORE importing products
--
-- Issue: The products CSV has 3 categories that are missing from
-- the translation table, causing foreign key constraint errors
-- ================================================================

-- Check current count
SELECT 'BEFORE' as status, COUNT(*) as category_count
FROM product_category_translation;

-- Add the 3 missing categories
INSERT INTO product_category_translation (product_category_name, product_category_name_english) VALUES
('pc_gamer', 'pc_gamer'),
('agro_industria_e_comercio', 'agro_industry_and_commerce'),
('portateis_cozinha_e_preparadores_de_alimentos', 'kitchen_portables_and_food_preparers');

-- Check updated count
SELECT 'AFTER' as status, COUNT(*) as category_count
FROM product_category_translation;

-- Verify the new categories were added
SELECT * FROM product_category_translation
WHERE product_category_name IN (
    'pc_gamer',
    'agro_industria_e_comercio',
    'portateis_cozinha_e_preparadores_de_alimentos'
);

-- ================================================================
-- Now you can safely import the products CSV!
-- ================================================================
