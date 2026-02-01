CREATE DATABASE project;
use project;
show tables;

#1. Find customers who have placed more than 3 orders.
SELECT customer_id,COUNT(*) AS total_orders
FROM orders
GROUP BY customer_id
HAVING COUNT(order_id) > 3;

#2. Display the top 5 customers based on total purchase value.
SELECT o.customer_id,
       SUM(p.price) AS total_purchase # 4*4693 1*763 1*2929 3*4613
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
GROUP BY o.customer_id
ORDER BY total_purchase DESC
LIMIT 5;

# 3. List products that have never been ordered.
SELECT product_id, product_name
FROM products
WHERE product_id NOT IN (
    SELECT product_id FROM order_items
);

# 4. Find the most sold product (by quantity).
SELECT product_id, SUM(quantity) AS total_quantity
FROM order_items
GROUP BY product_id
ORDER BY total_quantity DESC
LIMIT 1;

# 5.Show each customer’s latest order using a single query.
SELECT *
FROM Orders o1
WHERE order_date = (
    SELECT MAX(order_date)
    FROM Orders o2
    WHERE o1.customer_id = o2.customer_id);
    
# 6.Identify orders where payment failed but order status is marked as Delivered.
SELECT o.order_id,o.order_status,p.payment_status
FROM Orders o
JOIN Payments p
ON o.order_id = p.order_id
WHERE p.payment_status = 'Failed'
AND o.order_status = 'Delivered';

# 7. Calculate total revenue generated per product category.
SELECT p.category,
SUM(p.price*oi.quantity*(1-oi.discount/100)) AS total
FROM products p
INNER JOIN order_items oi
ON oi.product_id = p.product_id
GROUP BY p.category
ORDER BY total;

# 8. Find customers who placed orders but never made a successful payment.
SELECT DISTINCT o.customer_id,p.payment_status
FROM orders o
JOIN payments p
ON o.order_id = p.order_id
WHERE p.payment_status <> 'Success';

# 9. Display each order along with the total bill amount after discount.
SELECT oi.order_id,
       SUM(oi.quantity * p.price * (1 - oi.discount/100)) AS total_bill
FROM order_items oi
JOIN products p
ON oi.product_id = p.product_id
GROUP BY oi.order_id;

# 10.Rank customers within each city based on total spending.
SELECT c.city, c.customer_id,
SUM(oi.quantity * p.price) AS total_spent,
RANK() OVER (PARTITION BY c.city ORDER BY SUM(oi.quantity * p.price) DESC) AS city_rank # total_spent
FROM customers c
JOIN orders o
ON c.customer_id = o.customer_id
JOIN order_items oi
ON o.order_id = oi.order_id
JOIN products p
ON oi.product_id = p.product_id
GROUP BY c.city, c.customer_id;

# 11.Find the second highest priced product in each category.
WITH RankedProducts AS (
SELECT product_id, product_name, category, price,
ROW_NUMBER() OVER (PARTITION BY category ORDER BY price DESC) AS price_rank
FROM products)
SELECT product_id, product_name, category, price
FROM RankedProducts
WHERE price_rank = 2;

# 12.Show month-wise total number of orders and revenue.
SELECT 
YEAR(o.order_date) AS order_year,
MONTH(o.order_date) AS order_month,
COUNT(DISTINCT o.order_id) AS total_orders,
SUM(p.price * oi.quantity * (1 - oi.discount/100)) AS total_revenue
FROM orders o
INNER JOIN order_items oi 
ON o.order_id = oi.order_id
INNER JOIN products p 
ON oi.product_id = p.product_id
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY order_year, order_month;

# 13.Identify customers whose total spending is above the average customer spending.
WITH customer_spending AS (
SELECT c.customer_id,c.customer_name,
SUM(p.price * oi.quantity * (1 - oi.discount/100.0)) AS total_spending
FROM customers c
INNER JOIN orders o
ON o.customer_id = c.customer_id
INNER JOIN order_items oi
ON o.order_id = oi.order_id
INNER JOIN products p
ON p.product_id = oi.product_id
GROUP BY c.customer_id,c.customer_name)
SELECT customer_id,customer_name,total_spending
FROM customer_spending
WHERE total_spending > (SELECT AVG(total_spending) FROM customer_spending)
ORDER BY total_spending DESC;

# 14.Display orders where order total is greater than any order placed by customers from Delhi.
SELECT o.order_id, o.customer_id,
SUM(p.price * oi.quantity * (1 - oi.discount/100.0)) AS order_total
FROM orders o
INNER JOIN order_items oi 
ON o.order_id = oi.order_id
INNER JOIN products p 
ON oi.product_id = p.product_id
GROUP BY o.order_id, o.customer_id
HAVING SUM(p.price * oi.quantity * (1 - oi.discount/100.0)) > 
ALL 
(SELECT SUM(p2.price * oi2.quantity * (1 - oi2.discount/100.0))
FROM orders o2
INNER JOIN customers c 
ON o2.customer_id = c.customer_id
INNER JOIN order_items oi2 
ON o2.order_id = oi2.order_id
INNER JOIN products p2 
ON oi2.product_id = p2.product_id
WHERE c.city = 'Delhi'
GROUP BY o2.order_id);

# 15.Write a query to show cumulative revenue ordered by order date.
SELECT o.order_date,
SUM(p.price * oi.quantity * (1 - oi.discount/100.0)) AS daily_revenue,
SUM(SUM(p.price * oi.quantity * (1 - oi.discount/100.0))) 
OVER (ORDER BY o.order_date) AS cumulative_revenue
FROM orders o
INNER JOIN order_items oi 
ON o.order_id = oi.order_id
INNER JOIN products p 
ON oi.product_id = p.product_id
GROUP BY o.order_date
ORDER BY o.order_date;

# 16.Find products whose stock is less than the average stock of their category.
SELECT product_id, product_name, avg_cat_stock
FROM 
(SELECT p.product_id, p.product_name, p.category, p.stock_qty,
AVG(p.stock_qty) OVER (PARTITION BY p.category) AS avg_cat_stock
FROM products p
) avg_stock
WHERE stock_qty < avg_cat_stock
ORDER BY stock_qty;

# 17.Create a stored procedure to fetch all orders of a given customer.
DELIMITER //
CREATE PROCEDURE GetCustomers(IN cust_id INT)
BEGIN
SELECT o.order_id, o.order_date, o.order_status,
SUM(p.price * oi.quantity * (1 - oi.discount/100.0)) AS order_total
FROM orders o
INNER JOIN order_items oi 
ON o.order_id = oi.order_id
INNER JOIN products p 
ON oi.product_id = p.product_id
WHERE o.customer_id = cust_id
GROUP BY o.order_id, o.order_date, o.order_status
ORDER BY o.order_date DESC;
END //
DELIMITER ;
CALL GetCustomers(1);

# 18.Identify customers who placed an order on the same day they signed up.
SELECT c.customer_id, c.customer_name, c.signup_date, o.order_date
FROM customers c
INNER JOIN orders o 
ON c.customer_id = o.customer_id
WHERE c.signup_date = o.order_date;
