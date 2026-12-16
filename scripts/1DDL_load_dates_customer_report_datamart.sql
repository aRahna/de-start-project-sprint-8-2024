drop table if exists dwh.load_dates_customer_report_datamart;

create table if not exists dwh.load_dates_customer_report_datamart(
	id BIGINT generated always as identity not null,
	load_ddtm DATE not null,
	constraint load_dates_customer_report_datamart_pk primary key (id)
);
