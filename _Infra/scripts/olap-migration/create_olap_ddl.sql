do $$
begin
    create schema if not exists olap;

    create table if not exists olap.dim_measurement_units (
        id serial primary key,
        external_id integer,
        group_id integer,
        short_name text,
        description text
    );

    create schema if not exists olap;

    create table if not exists olap.dim_ranges (
        id serial primary key,
        external_id integer,
        name text,
        factor numeric(12,3)
    );

    create table if not exists olap.dim_categories (
        id serial primary key,
        external_id integer,
        name text,
        parent_id integer
    );

    create table if not exists olap.dim_vendors (
        id serial primary key,
        external_id integer,
        name text,
        parent_id integer,
        parent_name text
    );

    create table if not exists olap.dim_transtypes (
        id serial primary key,
        external_id integer,
        name text,
        group_external_id integer
    );

    create table if not exists olap.dim_personals (
        id serial primary key,
        external_id integer,
        lastname text,
        firstname text
    );

    create table if not exists olap.dim_storages (
        id serial primary key,
        external_id integer,
        description text,
        resp_id integer
    );

    -- 1. Закупки
    create table if not exists olap.fact_purchases (
        id serial primary key,
        time_id integer,
        vendor_id integer,
        storage_id integer,
        range_id integer,
        qty numeric(12,3),
        amount numeric(12,2)
    );

    -- 2. Продажи
    create table if not exists olap.fact_sales (
        id serial primary key,
        time_id integer,
        transtype_id integer,
        personal_id integer,
        storage_id integer,
        qty numeric(12,3),
        amount numeric(12,2)
    );

    -- 3. Персонал
    create table if not exists olap.fact_personals (
        id serial primary key,
        time_id integer,
        personal_id integer,
        ops_count integer,
        sales_amount numeric(12,2)
    );

    -- 4. Остатки
    create table if not exists olap.fact_remains (
        id serial primary key,
        time_id integer,
        storage_id integer,
        range_id integer,
        qty numeric(12,3),
        amount numeric(12,2)
    );
end;
$$;