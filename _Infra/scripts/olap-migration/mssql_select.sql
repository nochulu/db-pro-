-- 1. базовые единицы измерения 
SELECT TOP (1000)
    [ID],
    [GroupID],
    [ShortName],
    [Description]
FROM [Front].[dbo].[bm_classifierSizes];

SELECT
    'insert into olap.dim_measurement_units(external_id, group_id, short_name, description) values ('
    + CAST([ID] AS VARCHAR(MAX)) + ','
    + ISNULL(CAST([GroupID] AS VARCHAR(MAX)), 'null') + ','
    + ISNULL('''' + REPLACE(CAST([ShortName] AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL('''' + REPLACE(CAST([Description] AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ');' AS [sql]
FROM [Front].[dbo].[bm_classifierSizes];

-- 2. единицы измерения (ranges)
SELECT id, sizeid AS name, portionrate AS factor FROM [size];

SELECT
    'insert into olap.dim_ranges(external_id, name, factor) values ('
    + CAST(id AS VARCHAR(MAX)) + ','
    + ISNULL('''' + REPLACE(CAST(sizeid AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL(CAST(portionrate AS VARCHAR(MAX)), 'null') + ');' AS [sql]
FROM [size];

-- 3. категории
SELECT
    id,
    description AS name,
    CASE WHEN COALESCE(ParentID, 0) = 0 THEN NULL ELSE ParentID END AS parent_id
FROM [category];

SELECT
    'insert into olap.dim_categories(external_id, name, parent_id) values ('
    + CAST(id AS VARCHAR(MAX)) + ','
    + ISNULL('''' + REPLACE(CAST(description AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + CASE WHEN COALESCE(ParentID, 0) = 0 THEN 'null' ELSE CAST(ParentID AS VARCHAR(MAX)) END + ');' AS [sql]
FROM [category];

-- 4. поставщики
SELECT
    t1.id,
    t1.clientid AS name,
    t1.clientgroup AS parent_id,
    t2.[description] AS parent_name
FROM [vendors] t1
INNER JOIN [vendorgroup] t2 ON t1.clientgroup = t2.vendorgroupid;

SELECT
    'insert into olap.dim_vendors(external_id, name, parent_id, parent_name) values ('
    + CAST(t1.id AS VARCHAR(MAX)) + ','
    + ISNULL('''' + REPLACE(CAST(t1.clientid AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL(CAST(t1.clientgroup AS VARCHAR(MAX)), 'null') + ','
    + ISNULL('''' + REPLACE(CAST(t2.[description] AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ');' AS [sql]
FROM [vendors] t1
INNER JOIN [vendorgroup] t2 ON t1.clientgroup = t2.vendorgroupid;

-- 5. транзакции
SELECT transtypeid AS id, description AS name, transgroupid AS group_id
FROM [transtype];

SELECT
    'insert into olap.dim_transtypes(external_id, name, group_external_id) values ('
    + CAST(transtypeid AS VARCHAR(20)) + ','
    + ISNULL('''' + REPLACE(CAST(description AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL(CAST(transgroupid AS VARCHAR(20)), 'null') + ');' AS [sql]
FROM [transtype];

-- 6. Персонал
SELECT personid AS id, lastname, firstname
FROM [personnel];

SELECT
    'insert into olap.dim_personals(external_id, lastname, firstname) values ('
    + CAST(personid AS VARCHAR(MAX)) + ','
    + ISNULL('''' + REPLACE(CAST(lastname AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL('''' + REPLACE(CAST(firstname AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ');' AS [sql]
FROM [personnel];

-- 7. склады
SELECT id, description AS name, ResponsibleId AS resp_id
FROM [storages];

SELECT
    'insert into olap.dim_storages(external_id, description, resp_id) values ('
    + CAST(id AS VARCHAR(MAX)) + ','
    + ISNULL('''' + REPLACE(CAST(description AS NVARCHAR(MAX)), '''', '''''') + '''', 'null') + ','
    + ISNULL(CAST(ResponsibleId AS VARCHAR(MAX)), 'null') + ');' AS [sql]
FROM [storages];