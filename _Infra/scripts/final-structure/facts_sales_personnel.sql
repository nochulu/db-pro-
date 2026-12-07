do $$
begin
	drop table if exists olap.fact_sales, olap.fact_personnel, olap.fact_personals,
                     olap.dim_companies, olap.dim_jobs cascade;
	drop sequence if exists olap.seq_fact_sales, olap.seq_fact_personnel,
                        olap.seq_dim_companies, olap.seq_dim_jobs cascade;
    -- недостающие справочники
    begin
        create sequence olap.seq_dim_companies;

        create table olap.dim_companies(
            id bigint primary key default nextval('olap.seq_dim_companies'),
            external_id bigint,
            company_name text,
            date_add timestamp default now()
        );
        -- привязали счетчик к колонке id
        alter sequence olap.seq_dim_companies owned by olap.dim_companies.id;

        comment on table olap.dim_companies is 'ресурс организации';
        comment on column olap.dim_companies.id is 'уникальный код организации';
        comment on column olap.dim_companies.external_id is 'внешний код организации';
        comment on column olap.dim_companies.company_name is 'название организации';
        comment on column olap.dim_companies.date_add is 'дата вставки';
    end;

    begin
        create sequence olap.seq_dim_jobs;

        create table olap.dim_jobs(
            id bigint primary key default nextval('olap.seq_dim_jobs'),
            external_id bigint,
            job_name text,
            date_add timestamp default now()
        );
        -- привязали счетчик к колонке id
        alter sequence olap.seq_dim_jobs owned by olap.dim_jobs.id;

        comment on table olap.dim_jobs is 'ресурс должности';
        comment on column olap.dim_jobs.id is 'уникальный код должности';
        comment on column olap.dim_jobs.external_id is 'внешний код должности';
        comment on column olap.dim_jobs.job_name is 'название должности';
        comment on column olap.dim_jobs.date_add is 'дата вставки';
    end;

    -- факты по продажам
    begin
        create sequence olap.seq_fact_sales;

        create table olap.fact_sales(
            id bigint default nextval('olap.seq_fact_sales'),
            time_id bigint not null,
            company_id bigint not null,
            storage_id bigint not null,
            cash_amount numeric(18,2) not null,
            noncash_amount numeric(18,2) not null,
            return_amount numeric(18,2) not null,
            bank_commission numeric(18,2) not null,
            revenue numeric(18,2) not null,
            date_add timestamp default now()
        );
        -- привязали счетчик к колонке id
        alter sequence olap.seq_fact_sales owned by olap.fact_sales.id;

        comment on table olap.fact_sales is 'факты по продажам';
        comment on column olap.fact_sales.id is 'уникальный код факта по продажам';
        comment on column olap.fact_sales.time_id is 'код временного отрезка';
        comment on column olap.fact_sales.company_id is 'код организации';
        comment on column olap.fact_sales.storage_id is 'код склада';
        comment on column olap.fact_sales.cash_amount is 'сумма наличными';
        comment on column olap.fact_sales.noncash_amount is 'сумма безналичными';
        comment on column olap.fact_sales.return_amount is 'сумма возвратов';
        comment on column olap.fact_sales.bank_commission is 'комиссия банка';
        comment on column olap.fact_sales.revenue is 'выручка (нал + безнал - возвраты - комиссия)';
        comment on column olap.fact_sales.date_add is 'дата вставки';
    end;

    -- связи для продаж
    begin
        alter table olap.fact_sales
            -- уникальный код факта первичным ключом
            add constraint pk_fact_sales primary key (id),
            -- связь с временем
            add constraint fk_fact_sales_time foreign key (time_id) references olap.dim_time(id),
            -- связь с организациями
            add constraint fk_fact_sales_company foreign key (company_id) references olap.dim_companies(id),
            -- связь со складами
            add constraint fk_fact_sales_storage foreign key (storage_id) references olap.dim_storages(id);
    end;

    -- факты по персоналу
    begin
        create sequence olap.seq_fact_personnel;

        create table olap.fact_personnel(
            id bigint default nextval('olap.seq_fact_personnel'),
            time_id bigint not null,
            personal_id bigint not null,
            job_id bigint not null,
            hours_worked numeric(18,2) not null,
            salary numeric(18,2) not null,
            date_add timestamp default now()
        );
        -- привязали счетчик к колонке id
        alter sequence olap.seq_fact_personnel owned by olap.fact_personnel.id;

        comment on table olap.fact_personnel is 'факты по персоналу';
        comment on column olap.fact_personnel.id is 'уникальный код факта по персоналу';
        comment on column olap.fact_personnel.time_id is 'код временного отрезка';
        comment on column olap.fact_personnel.personal_id is 'код сотрудника';
        comment on column olap.fact_personnel.job_id is 'код должности';
        comment on column olap.fact_personnel.hours_worked is 'отработано часов';
        comment on column olap.fact_personnel.salary is 'выплаченная зарплата';
        comment on column olap.fact_personnel.date_add is 'дата вставки';
    end;

    -- связи для персонала
    begin
        alter table olap.fact_personnel
            -- уникальный код факта первичным ключом
            add constraint pk_fact_personnel primary key (id),
            -- связь с временем
            add constraint fk_fact_personnel_time foreign key (time_id) references olap.dim_time(id),
            -- связь с сотрудниками
            add constraint fk_fact_personnel_personal foreign key (personal_id) references olap.dim_personals(id),
            -- связь с должностями
            add constraint fk_fact_personnel_job foreign key (job_id) references olap.dim_jobs(id);
    end;
end;
$$;