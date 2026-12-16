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
