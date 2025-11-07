-- Tạo bảng products
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50)
);

-- Tạo bảng sales
CREATE TABLE sales (
    sale_id SERIAL PRIMARY KEY,
    product_id INT REFERENCES products(product_id),
    sale_date DATE,
    quantity INT,
    total_price DECIMAL(10,2)
);

-- Insert dữ liệu vào bảng products
INSERT INTO products (product_id, product_name, category) VALUES
(1, 'Laptop Dell', 'Electronics'),
(2, 'IPhone 15', 'Electronics'),
(3, 'Bàn học gỗ', 'Furniture'),
(4, 'Ghế xoay', 'Furniture');

-- Insert dữ liệu vào bảng sales
INSERT INTO sales (sale_id, product_id, sale_date, quantity, total_price) VALUES
(1, 1, '2025-01-10', 2, 2200),
(2, 2, '2025-01-15', 3, 3300),
(3, 3, '2025-02-10', 5, 2500),
(4, 4, '2025-02-18', 4, 1600),
(5, 1, '2025-03-01', 1, 1100),
(6, 2, '2025-04-05', 2, 2200);
-- YÊU CẦU 1: Viết truy vấn thống kê doanh thu theo từng danh mục sản phẩm (category) 
--            trong tháng 1 và tháng 2/2025, hiển thị:
--            a. category, total_revenue, month
--            b. Dùng GROUP BY + ALIAS cho cột tháng và doanh thu
-- ================================================================

SELECT 
    products.category,
    SUM(sales.total_price) AS total_revenue,
    EXTRACT(MONTH FROM sales.sale_date) AS month
FROM products
INNER JOIN sales ON products.product_id = sales.product_id
WHERE sales.sale_date >= '2025-01-01' 
  AND sales.sale_date < '2025-03-01'
GROUP BY products.category, EXTRACT(MONTH FROM sales.sale_date)
ORDER BY month, total_revenue DESC;


-- ================================================================
-- YÊU CẦU 2: Dùng UNION để gộp kết quả doanh thu tháng 1 và tháng 2 thành một bảng duy nhất
-- ================================================================

-- Doanh thu tháng 1
SELECT 
    products.category,
    SUM(sales.total_price) AS total_revenue,
    1 AS month
FROM products
INNER JOIN sales ON products.product_id = sales.product_id
WHERE EXTRACT(MONTH FROM sales.sale_date) = 1
  AND EXTRACT(YEAR FROM sales.sale_date) = 2025
GROUP BY products.category

UNION

-- Doanh thu tháng 2
SELECT 
    products.category,
    SUM(sales.total_price) AS total_revenue,
    2 AS month
FROM products
INNER JOIN sales ON products.product_id = sales.product_id
WHERE EXTRACT(MONTH FROM sales.sale_date) = 2
  AND EXTRACT(YEAR FROM sales.sale_date) = 2025
GROUP BY products.category

ORDER BY month, total_revenue DESC;


-- ================================================================
-- YÊU CẦU 3: Dùng INTERSECT để tìm ra danh mục sản phẩm có mặt ở cả hai tháng
-- ================================================================

-- Danh mục có bán trong tháng 1
(
    SELECT DISTINCT products.category
    FROM products
    INNER JOIN sales ON products.product_id = sales.product_id
    WHERE EXTRACT(MONTH FROM sales.sale_date) = 1
      AND EXTRACT(YEAR FROM sales.sale_date) = 2025
)

INTERSECT

-- Danh mục có bán trong tháng 2
(
    SELECT DISTINCT products.category
    FROM products
    INNER JOIN sales ON products.product_id = sales.product_id
    WHERE EXTRACT(MONTH FROM sales.sale_date) = 2
      AND EXTRACT(YEAR FROM sales.sale_date) = 2025
);


-- ================================================================
-- YÊU CẦU 4: Dùng Subquery để tìm danh mục có doanh thu cao nhất trong tháng 2
-- ================================================================

SELECT 
    products.category,
    SUM(sales.total_price) AS total_revenue,
    2 AS month
FROM products
INNER JOIN sales ON products.product_id = sales.product_id
WHERE EXTRACT(MONTH FROM sales.sale_date) = 2
  AND EXTRACT(YEAR FROM sales.sale_date) = 2025
GROUP BY products.category
HAVING SUM(sales.total_price) = (
    -- Subquery: Tìm doanh thu cao nhất trong tháng 2
    SELECT MAX(revenue)
    FROM (
        SELECT SUM(sales.total_price) AS revenue
        FROM products
        INNER JOIN sales ON products.product_id = sales.product_id
        WHERE EXTRACT(MONTH FROM sales.sale_date) = 2
          AND EXTRACT(YEAR FROM sales.sale_date) = 2025
        GROUP BY products.category
    ) AS max_revenue
);


-- ================================================================
-- YÊU CẦU 5: (Mở rộng) Viết truy vấn so sánh tăng trưởng doanh thu giữa hai tháng cho từng danh mục
--            a. Gợi ý: dùng self-join hoặc CTE (WITH) để lấy dữ liệu hai tháng rồi trừ nhau
-- ================================================================

WITH thang1 AS (
    SELECT 
        products.category,
        SUM(sales.total_price) AS revenue_month1
    FROM products
    INNER JOIN sales ON products.product_id = sales.product_id
    WHERE EXTRACT(MONTH FROM sales.sale_date) = 1
      AND EXTRACT(YEAR FROM sales.sale_date) = 2025
    GROUP BY products.category
),
thang2 AS (
    SELECT 
        products.category,
        SUM(sales.total_price) AS revenue_month2
    FROM products
    INNER JOIN sales ON products.product_id = sales.product_id
    WHERE EXTRACT(MONTH FROM sales.sale_date) = 2
      AND EXTRACT(YEAR FROM sales.sale_date) = 2025
    GROUP BY products.category
)
SELECT 
    COALESCE(thang1.category, thang2.category) AS category,
    COALESCE(thang1.revenue_month1, 0) AS doanh_thu_thang1,
    COALESCE(thang2.revenue_month2, 0) AS doanh_thu_thang2,
    COALESCE(thang2.revenue_month2, 0) - COALESCE(thang1.revenue_month1, 0) AS tang_truong,
    CASE 
        WHEN thang1.revenue_month1 IS NULL OR thang1.revenue_month1 = 0 THEN NULL
        ELSE ROUND(((thang2.revenue_month2 - thang1.revenue_month1) / thang1.revenue_month1 * 100), 2)
    END AS phan_tram_tang_truong
FROM thang1
FULL OUTER JOIN thang2 ON thang1.category = thang2.category
ORDER BY tang_truong DESC;