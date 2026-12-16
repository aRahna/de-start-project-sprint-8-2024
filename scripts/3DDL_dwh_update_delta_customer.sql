DROP TABLE IF EXISTS dwh.dwh_update_delta_customer;
CREATE TABLE IF NOT EXISTS dwh.dwh_update_delta_customer AS (
	SELECT 	customer_id
			FROM dwh.dwh_delta_customer dd 
				WHERE exist_customer_id IS NOT NULL-- напишите код здесь	
);