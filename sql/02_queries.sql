-- Q1: monthly sales
SELECT FORMAT(o.order_purchase_timestamp, 'yyyy-MM') AS month,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(i.price), 2) AS sales,
       ROUND(SUM(i.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM orders o JOIN items i ON i.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY FORMAT(o.order_purchase_timestamp, 'yyyy-MM')
ORDER BY month;

-- Q2: top 10 categories
SELECT TOP 10 p.category_english, ROUND(SUM(i.price), 2) AS sales
FROM items i
JOIN products p ON p.product_id = i.product_id
JOIN orders o ON o.order_id = i.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.category_english
ORDER BY sales DESC;