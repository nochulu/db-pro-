-- создание и заполнение ресурса время
do $$
declare
    y integer;
    m integer;
    d_start date;
    d_end date;
    q_num integer;
    m_name text;
begin
    create table if not exists olap.dim_time (
        id bigint primary key,
        date_start date,
        date_end date,
        month_name text,
        year integer,
        quarter_num integer,
        quarter_name text
    );

    for y in 2024..2026 loop
        for m in 1..12 loop
            d_start := make_date(y, m, 1);
            d_end := (d_start + interval '1 month - 1 day')::date;
            q_num := (m - 1) / 3 + 1;

            m_name := case m
                when 1 then 'Январь'
                when 2 then 'Февраль'
                when 3 then 'Март'
                when 4 then 'Апрель'
                when 5 then 'Май'
                when 6 then 'Июнь'
                when 7 then 'Июль'
                when 8 then 'Август'
                when 9 then 'Сентябрь'
                when 10 then 'Октябрь'
                when 11 then 'Ноябрь'
                when 12 then 'Декабрь'
            end;

            insert into olap.dim_time values (
                y * 100 + m,
                d_start,
                d_end,
                m_name,
                y,
                q_num,
                q_num::text || ' квартал'
            )
            on conflict (id) do nothing;
        end loop;
    end loop;
end;
$$;