do $$
begin
    create sequence if not exists olap.seq_fact_procurement;

    create table if not exists olap.fact_procurement (
        id              bigint          default nextval('olap.seq_fact_procurement'),
        product_id      bigint          not null,           -- код номенклатуры
        unit_id         bigint          not null,           -- код единицы измерения
        category_id     bigint          not null,           -- код группы номенклатуры
        vendor_id       bigint          not null,           -- код поставщика
        quantity        numeric(18,3),                      -- количество
        amount          numeric(18,2),                      -- сумма
        date_add        timestamp       default now(),      -- дата вставки
        time_id         bigint          not null            -- код временного отрезка
    );

    alter sequence olap.seq_fact_procurement owned by olap.fact_procurement.id;

    comment on table  olap.fact_procurement             is 'факты для учета закупки';
    comment on column olap.fact_procurement.id          is 'уникальный код факта закупки';
    comment on column olap.fact_procurement.product_id  is 'уникальный код номенклатуры';
    comment on column olap.fact_procurement.unit_id     is 'уникальный код единицы измерения';
    comment on column olap.fact_procurement.category_id is 'уникальный код категории';
    comment on column olap.fact_procurement.vendor_id   is 'уникальный код поставщика';
    comment on column olap.fact_procurement.quantity    is 'количество закупленного товара';
    comment on column olap.fact_procurement.amount      is 'сумма закупки';
    comment on column olap.fact_procurement.date_add    is 'дата вставки';
    comment on column olap.fact_procurement.time_id     is 'код временного отрезка';


    if not exists (
        select 1 from pg_constraint 
        where conname = 'pk_fact_procurement'
    ) then
        alter table olap.fact_procurement
            add constraint pk_fact_procurement primary key (id);
    end if;

    -- связь с номенклатурой (dim_ranges)
    if not exists (
        select 1 from pg_constraint 
        where conname = 'fk_fact_procurement_product'
    ) then
        alter table olap.fact_procurement
            add constraint fk_fact_procurement_product
            foreign key (product_id) references olap.dim_ranges(id);
    end if;

    -- связь с единицами измерения
    if not exists (
        select 1 from pg_constraint 
        where conname = 'fk_fact_procurement_unit'
    ) then
        alter table olap.fact_procurement
            add constraint fk_fact_procurement_unit
            foreign key (unit_id) references olap.dim_measurement_units(id);
    end if;

    -- сввязь с категориями
    if not exists (
        select 1 from pg_constraint 
        where conname = 'fk_fact_procurement_category'
    ) then
        alter table olap.fact_procurement
            add constraint fk_fact_procurement_category
            foreign key (category_id) references olap.dim_categories(id);
    end if;

    -- связь с поставщиками
    if not exists (
        select 1 from pg_constraint 
        where conname = 'fk_fact_procurement_vendor'
    ) then
        alter table olap.fact_procurement
            add constraint fk_fact_procurement_vendor
            foreign key (vendor_id) references olap.dim_vendors(id);
    end if;

    -- связь с временем
    if not exists (
        select 1 from pg_constraint 
        where conname = 'fk_fact_procurement_time'
    ) then
        alter table olap.fact_procurement
            add constraint fk_fact_procurement_time
            foreign key (time_id) references olap.dim_time(id);
    end if;
end;
$$;