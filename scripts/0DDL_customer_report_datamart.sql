drop table if exists dwh.customer_report_datamart;

create table if not exists dwh.customer_report_datamart (
	id BIGINT generated always as identity not null, -- идентификатор записи
	customer_id BIGINT not null, -- идентификатор заказчика
	customer_name VARCHAR not null, -- Ф. И. О. заказчика
	customer_address VARCHAR not null, -- адрес заказчика
	customer_birthday DATE not null, -- дата рождения заказчика
	customer_email VARCHAR not null, -- электронная почта заказчика
	customer_money NUMERIC(15,2) not null, -- сумма, которую потратил заказчик
	platform_money BIGINT not null, -- сумма, которую заработала платформа от покупок заказчика за месяц (10% от суммы, которую потратил заказчик)
	count_order BIGINT not null, -- количество заказов у заказчика за месяц
	avg_price_order NUMERIC(10,2) not null, -- средняя стоимость одного заказа у заказчика за месяц
	median_time_order_completed NUMERIC(10,2), -- медианное время в днях от момента создания заказа до его завершения за месяц
	top_product_category VARCHAR not null, -- самая популярная категория товаров у этого заказчика за месяц
	top_craftsman_id BIGINT not null, --идентификатор самого популярного мастера ручной работы у заказчика
	count_order_created BIGINT not null, -- количество созданных заказов за месяц
	count_order_in_progress BIGINT not null, -- количество заказов в процессе изготовки за месяц
	count_order_delivery BIGINT not null, -- количество заказов в доставке за месяц
	count_order_done BIGINT not null, -- количество завершённых заказов за месяц
	count_order_not_done BIGINT not null, -- количество незавершённых заказов за месяц
	report_period VARCHAR not null, -- отчётный период, год и месяц
	CONTRAINT customer_report_datamart_pk primary key (id)
)
