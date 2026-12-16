DROP TABLE IF EXISTS dwh.dwh_delta_customer;
CREATE TABLE IF NOT EXISTS dwh.dwh_delta_customer AS (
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
				INNER JOIN dwh.d_customer dcs ON 
                dcs.customer_id = fo.customer_id
				INNER JOIN dwh.d_product dp ON 
                dp.product_id = fo.product_id
				LEFT JOIN dwh.customer_report_datamart crd ON 
                crd.customer_id = fo.customer_id
					WHERE
						dcs.load_dttm > '1900-01-01' OR
						dp.load_dttm > '1900-01-01' OR
						fo.load_dttm > '1900-01-01'
);

