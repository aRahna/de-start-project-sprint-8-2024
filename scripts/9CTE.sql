WITH
dwh_delta_customer AS (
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
		date_part('year', age(dcs.customer_birthday)) AS customer_age,
		fo.order_completion_date - fo.order_created_date AS diff_order_date,
		fo.order_status AS order_status, 
		to_char(fo.order_created_date, 'yyyy-mm') AS report_period,
		crd.customer_id AS exist_customer_id,
		dcs.load_dttm AS customers_load_dttm,
		dp.load_dttm AS products_load_dttm 
			FROM dwh.f_order fo 
				INNER JOIN dwh.d_customer dcs ON dcs.customer_id = fo.customer_id
				INNER JOIN dwh.d_product dp ON dp.product_id = fo.product_id
				LEFT JOIN dwh.customer_report_datamart crd ON crd.customer_id = fo.customer_id
					WHERE
						(fo.load_dttm > (SELECT COALESCE(MAX(load_dttm),'1900-01-01') FROM dwh.load_dates_craftsman_report_datamart)) OR
						(dcs.load_dttm > (SELECT COALESCE(MAX(load_dttm),'1900-01-01') FROM dwh.load_dates_craftsman_report_datamart)) OR
						(dp.load_dttm > (SELECT COALESCE(MAX(load_dttm),'1900-01-01') FROM dwh.load_dates_craftsman_report_datamart))
),


dwh_update_delta_customer AS (
	SELECT -- Шаг 3
	dd.exist_customer_id AS customer_id
			FROM dwh_delta_customer dd 
				WHERE dd.exist_customer_id IS NOT NULL	
),
dwh_delta_customer_insert_result AS (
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
		T5.craftsman_id AS top_craftsman_id,  -- добавили самого популярного мастера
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
				
			FROM dwh.dwh_delta_customer AS T1
			WHERE T1.exist_customer_id IS NULL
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
),
dwh_delta_customer_update_result AS (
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
),
insert_delta_customer AS(
	INSERT INTO dwh.customer_report_datamart (
		customer_id,
		customer_name,
		customer_address,
		customer_birthday,
		customer_email,
		customer_money,
		platform_money,
		count_order,
		avg_price_order,
		top_product_category,
		top_craftsman_id,
		median_time_order_completed,
		count_order_created,
		count_order_in_progress,
		count_order_delivery,
		count_order_done,
		count_order_not_done,
		report_period 
	)
	SELECT
		customer_id,
		customer_name,
		customer_address,
		customer_birthday,
		customer_email,
		customer_money,
		platform_money,
		count_order,
		avg_price_order,
		top_product_category,
		top_craftsman_id,
		median_time_order_completed,
		count_order_created,
		count_order_in_progress,
		count_order_delivery,
		count_order_done,
		count_order_not_done,
		report_period 
	FROM dwh.dwh_delta_customer_insert_result
),
update_delta_customer AS (
	UPDATE dwh.customer_report_datamart SET
			customer_id = update_result.customer_id,
			customer_name = update_result.customer_name,
			customer_address = update_result.customer_address,
			customer_birthday = update_result.customer_birthday,
			customer_email = update_result.customer_email,
			customer_money = update_result.customer_money,
			platform_money = update_result.platform_money,
			count_order = update_result.count_order,
			avg_price_order = update_result.avg_price_order,
			top_product_category = update_result.top_product_category,
			top_craftsman_id = update_result.top_craftsman_id,		
			median_time_order_completed = update_result.median_time_order_completed,
			count_order_created = update_result.count_order_created,
			count_order_in_progress = update_result.count_order_in_progress,
			count_order_delivery = update_result.count_order_delivery,
			count_order_done = update_result.count_order_done,
			count_order_not_done = update_result.count_order_not_done,
			report_period = update_result.report_period
		FROM (
			SELECT 
				customer_id,
				customer_name,
				customer_address,
				customer_birthday,
				customer_email,
				customer_money,
				platform_money,
				count_order,
				avg_price_order,
				top_product_category,
				top_craftsman_id,
				median_time_order_completed,
				count_order_created,
				count_order_in_progress,
				count_order_delivery,
				count_order_done,
				count_order_not_done,
				report_period 
				FROM dwh.dwh_delta_customer_update_result
				) AS update_result
		WHERE dwh.customer_report_datamart.customer_id = update_result.customer_id
),
insert_load_date_customer AS (
INSERT INTO dwh.load_dates_customer_report_datamart (load_dttm)
	SELECT
	GREATEST(
		COALESCE(MAX(customers_load_dttm), NOW()),
		COALESCE(MAX(products_load_dttm), NOW())
		)
		FROM dwh.dwh_delta_customer
		)
SELECT 'incremental datamart'
	
