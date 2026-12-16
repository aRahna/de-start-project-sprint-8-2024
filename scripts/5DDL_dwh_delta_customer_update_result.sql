DROP TABLE IF EXISTS dwh.dwh_delta_customer_update_result;
CREATE TABLE IF NOT EXISTS dwh.dwh_delta_customer_update_result AS (
SELECT
    T4.customer_id AS customer_id,
    T4.customer_name AS customer_name,
    T4.customer_address AS customer_address,
    T4.customer_birthday AS customer_birthday,
    T4.customer_email AS customer_email,
    T4.customer_money AS customer_money,
    T4.platform_money AS platform_money,
    T4.count_order AS count_order,
    T4.avg_price_order AS avg_price_order,
    T4.product_type AS top_product_category,
    T5.craftsman_id AS top_craftsman_id,
    T4.median_time_order_completed AS median_time_order_completed,
    T4.count_order_created AS count_order_created,
    T4.count_order_in_progress AS count_order_in_progress,
    T4.count_order_delivery AS count_order_delivery,
    T4.count_order_done AS count_order_done,
    T4.count_order_not_done AS count_order_not_done,
    T4.report_period AS report_period
FROM (
    SELECT
        *,
        RANK() OVER(PARTITION BY T2.customer_id ORDER BY count_product DESC) AS rank_count_product
    FROM (
        SELECT
            T1.customer_id AS customer_id,
            T1.customer_name AS customer_name,
            T1.customer_address AS customer_address,
            T1.customer_birthday AS customer_birthday,
            T1.customer_email AS customer_email,
            (SUM(T1.product_price)*0.9) AS customer_money,
            (SUM(T1.product_price)*0.1) AS platform_money,
            COUNT(DISTINCT(order_id)) AS count_order,
            AVG(T1.product_price) AS avg_price_order,
            percentile_cont(0.5) WITHIN GROUP(ORDER BY diff_order_date) AS median_time_order_completed,
            SUM(CASE WHEN order_status = 'created' THEN 1 ELSE 0 END) AS count_order_created,
            SUM(CASE WHEN order_status = 'in_progress' THEN 1 ELSE 0 END) AS count_order_in_progress,
            SUM(CASE WHEN order_status = 'delivery' THEN 1 ELSE 0 END) AS count_order_delivery,
            SUM(CASE WHEN order_status = 'done' THEN 1 ELSE 0 END) AS count_order_done,
            SUM(CASE WHEN order_status != 'done' THEN 1 ELSE 0 END) AS count_order_not_done,
            T1.report_period AS report_period
        FROM (
        	SELECT
				dcs.customer_id AS customer_id,
				dcs.customer_name AS customer_name,
				dcs.customer_address AS customer_address,
				dcs.customer_birthday AS customer_birthday,
				dcs.customer_email AS customer_email,
				fo.order_id AS order_id,
				dp.product_id AS product_id,
				dp.product_price AS product_price,
				dp.product_type AS product_type,
				fo.order_completion_date - fo.order_created_date AS diff_order_date,
				fo.order_status AS order_status, 
				TO_CHAR(fo.order_created_date, 'yyyy-mm') AS report_period
				FROM dwh.f_order fo 
				INNER JOIN dwh.d_customer dcs ON fo.customer_id = dcs.customer_id 
				INNER JOIN dwh.d_product dp ON fo.product_id = dp.product_id
				INNER JOIN dwh.dwh_update_delta_customer ud ON fo.customer_id = ud.customer_id
        ) AS T1
        GROUP BY T1.customer_id, T1.customer_name, T1.customer_address, T1.customer_birthday, T1.customer_email, T1.report_period
    ) AS T2
    INNER JOIN (
        SELECT
            ddc.customer_id AS customer_id_for_product_type,
            ddc.product_type,
            COUNT(ddc.product_id) AS count_product
        FROM dwh.dwh_delta_customer AS ddc
        GROUP BY ddc.customer_id, ddc.product_type
    ) AS T3 ON T2.customer_id = T3.customer_id_for_product_type
) AS T4

-- Новый блок: находим самого популярного мастера у покупателя
LEFT JOIN (
    SELECT
        customer_id_for_craftsman,
        craftsman_id,
        count_orders_with_craftsman,
        RANK() OVER(PARTITION BY customer_id_for_craftsman ORDER BY count_orders_with_craftsman DESC) AS rank_craftsman
    FROM (
        SELECT
            fo.customer_id AS customer_id_for_craftsman,
            fo.craftsman_id AS craftsman_id,
            COUNT(fo.order_id) AS count_orders_with_craftsman
        FROM dwh.f_order AS fo
        GROUP BY fo.customer_id, fo.craftsman_id
    ) AS craftsman_counts
) AS T5 ON T4.customer_id = T5.customer_id_for_craftsman AND T5.rank_craftsman = 1

WHERE T4.rank_count_product = 1
ORDER BY report_period
);
	