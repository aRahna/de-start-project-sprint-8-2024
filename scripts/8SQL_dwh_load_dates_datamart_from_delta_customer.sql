INSERT INTO dwh.load_dates_customer_report_datamart (load_dttm)
	SELECT
	GREATEST(
		COALESCE(MAX(customers_load_dttm), NOW()),
		COALESCE(MAX(products_load_dttm), NOW())
		)
		FROM dwh.dwh_delta_customer;
