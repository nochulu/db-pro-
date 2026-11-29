-- 1. Закупки
-- 1.1 какие типы операций используются
SELECT t.ID, t.Description, t.Factor,
       COUNT(o.ID) AS ops, COUNT(DISTINCT o.DocumentID) AS docs,
       MIN(o.DateAdd) AS first_dt, MAX(o.DateAdd) AS last_dt
FROM bm_StorageOperationsType t
LEFT JOIN bm_StorageOperations o ON o.OperationID = t.ID
GROUP BY t.ID, t.Description, t.Factor
ORDER BY t.ID;

-- 1.2 у скольких поступлений указан поставщик, есть ли несуществующие
SELECT COUNT(*) AS total_ops,
       SUM(CASE WHEN o.VendorID IS NULL OR o.VendorID = 0 THEN 1 ELSE 0 END) AS no_vendor,
       SUM(CASE WHEN o.VendorID > 0 AND v.id IS NULL THEN 1 ELSE 0 END) AS orphans,
       COUNT(DISTINCT CASE WHEN v.id IS NOT NULL THEN v.id END) AS vendors_used
FROM bm_StorageOperations o
LEFT JOIN vendors v ON v.id = o.VendorID
WHERE o.OperationID = 1;

-- 1.3 за какой период данные в разных таблицах закупок
SELECT 'receiving' AS src, COUNT(*) AS cnt, MIN(dater) AS first_dt, MAX(dater) AS last_dt FROM receiving
UNION ALL SELECT 'orders', COUNT(*), MIN(dater), MAX(dater) FROM orders
UNION ALL SELECT 'bm_StorageOperations (тип 1)', COUNT(*), MIN(DateAdd), MAX(DateAdd)
          FROM bm_StorageOperations WHERE OperationID = 1;

-- 1.4 поступления по типам документов (закупка у поставщика или нет)
SELECT d.DocumentTypeID, COUNT(DISTINCT d.ID) AS docs, COUNT(o.ID) AS ops,
       SUM(CASE WHEN o.VendorID > 0 THEN 1 ELSE 0 END) AS ops_with_vendor,
       SUM(o.Amount) AS amount_total
FROM bm_StorageOperations o
JOIN bm_JournalBarnetDocs d ON d.ID = o.DocumentID
WHERE o.OperationID = 1
GROUP BY d.DocumentTypeID
ORDER BY ops DESC;

-- 1.5 расшифровка типов документов
SELECT * FROM bm_JournalTypeDocuments;

-- 1.6 деньги по поступлениям без поставщика, по годам
SELECT YEAR(DateAdd) AS yr, COUNT(*) AS total,
       SUM(CASE WHEN VendorID IS NULL OR VendorID = 0 THEN 1 ELSE 0 END) AS no_vendor,
       SUM(CASE WHEN VendorID IS NULL OR VendorID = 0 THEN Amount ELSE 0 END) AS amount_no_vendor,
       SUM(Amount) AS amount_total
FROM bm_StorageOperations
WHERE OperationID = 1
GROUP BY YEAR(DateAdd)
ORDER BY yr;

-- 1.7 доля крупнейших поставщиков в закупках
SELECT TOP 5 o.VendorID, v.clientid, SUM(o.Amount) AS amt,
       CAST(100.0 * SUM(o.Amount) / SUM(SUM(o.Amount)) OVER () AS decimal(5,1)) AS pct
FROM bm_StorageOperations o
JOIN vendors v ON v.id = o.VendorID
WHERE o.OperationID = 1
GROUP BY o.VendorID, v.clientid
ORDER BY amt DESC;

-- 2. Продажи
-- 2.1 типы транзакций в журнале и сколько из них без детализации
SELECT j.transtype, tt.description, COUNT(*) AS total,
       SUM(CASE WHEN d.SourceID IS NULL THEN 1 ELSE 0 END) AS without_details
FROM journal j
LEFT JOIN (SELECT DISTINCT SourceID FROM bm_Journal_Details) d ON d.SourceID = j.transnumber
LEFT JOIN transtype tt ON tt.transtypeid = j.transtype
GROUP BY j.transtype, tt.description
ORDER BY total DESC;

-- 2.2 продажи (тип 101) по годам
SELECT YEAR(dater) AS yr, COUNT(*) AS lines_cnt, SUM(amount) AS total_amount
FROM journal
WHERE transtype = 101
GROUP BY YEAR(dater)
ORDER BY yr;

-- 2.3 проверка связей детализации с журналом и товарами
SELECT SUM(CASE WHEN j.transnumber IS NULL THEN 1 ELSE 0 END) AS no_journal,
       SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)           AS no_product
FROM bm_Journal_Details d
LEFT JOIN journal j ON j.transnumber = d.SourceID
LEFT JOIN product p ON p.id = d.ProductID;

-- 2.4 продажи без детализации: нулевые суммы или нет
SELECT CASE WHEN j.amount = 0 THEN 'сумма = 0' ELSE 'сумма > 0' END AS kind,
       COUNT(*) AS lines_cnt, SUM(j.amount) AS total_amount
FROM journal j
LEFT JOIN (SELECT DISTINCT SourceID FROM bm_Journal_Details) d ON d.SourceID = j.transnumber
WHERE j.transtype = 101 AND d.SourceID IS NULL
GROUP BY CASE WHEN j.amount = 0 THEN 'сумма = 0' ELSE 'сумма > 0' END;

-- 2.5 какие записи чаще всего без детализации
SELECT TOP 10 j.description, COUNT(*) AS lines_cnt
FROM journal j
LEFT JOIN (SELECT DISTINCT SourceID FROM bm_Journal_Details) d ON d.SourceID = j.transnumber
WHERE j.transtype = 101 AND d.SourceID IS NULL
GROUP BY j.description
ORDER BY lines_cnt DESC;

-- 3. Поставщики
-- 3.1 поставщики по группам
SELECT g.vendorgroupid, g.description, COUNT(v.id) AS vendors_cnt
FROM vendorgroup g
LEFT JOIN vendors v ON v.clientgroup = g.vendorgroupid
GROUP BY g.vendorgroupid, g.description;

-- 3.2 где используются поставщики
SELECT (SELECT COUNT(*) FROM vendors) AS total_vendors,
       (SELECT COUNT(DISTINCT VendorID) FROM bm_StorageOperations WHERE OperationID = 1 AND VendorID > 0) AS in_purchases,
       (SELECT COUNT(DISTINCT vendorid) FROM product WHERE vendorid > 0)   AS in_product,
       (SELECT COUNT(DISTINCT vendorid) FROM pricelist WHERE vendorid > 0) AS in_pricelist;

-- 3.3 таблицы договоров и взаиморасчётов
SELECT 'bm_Contracts' AS tbl, COUNT(*) AS cnt FROM bm_Contracts
UNION ALL SELECT 'bankinfo', COUNT(*) FROM bankinfo
UNION ALL SELECT 'address', COUNT(*) FROM address
UNION ALL SELECT 'creditdebit', COUNT(*) FROM creditdebit
UNION ALL SELECT 'cashdue', COUNT(*) FROM cashdue
UNION ALL SELECT 'conversionvendors', COUNT(*) FROM conversionvendors;

-- 4. Персонал
-- 4.1 есть ли ссылки на несуществующих сотрудников
SELECT 'bm_JournalSessions' AS src, COUNT(*) AS total,
       SUM(CASE WHEN s.PersonID <> 0 AND p.personid IS NULL THEN 1 ELSE 0 END) AS orphans
FROM bm_JournalSessions s LEFT JOIN personnel p ON p.personid = s.PersonID
UNION ALL
SELECT 'bm_JournalBarnetDocs', COUNT(*),
       SUM(CASE WHEN d.PersonID <> 0 AND p.personid IS NULL THEN 1 ELSE 0 END)
FROM bm_JournalBarnetDocs d LEFT JOIN personnel p ON p.personid = d.PersonID;

-- 4.2 сколько документов оформил каждый сотрудник
SELECT TOP 10 d.PersonID, COUNT(*) AS docs
FROM bm_JournalBarnetDocs d
JOIN personnel p ON p.personid = d.PersonID
GROUP BY d.PersonID
ORDER BY docs DESC;

-- 4.3 сотрудники по уровням доступа
SELECT p.securityaccess, sa.description, COUNT(*) AS persons
FROM personnel p
LEFT JOIN securityaccess sa ON sa.securityaccessid = p.securityaccess
GROUP BY p.securityaccess, sa.description
ORDER BY persons DESC;

-- 4.4 сколько разных кодов сотрудников в продажах
SELECT COUNT(DISTINCT loginbar) AS cashiers_in_sales FROM journal WHERE transtype = 101;

-- 4.5 продажи по кодам сотрудников
SELECT TOP 10 loginbar, COUNT(*) AS lines_cnt, SUM(amount) AS total_amount
FROM journal
WHERE transtype = 101
GROUP BY loginbar
ORDER BY lines_cnt DESC;

-- 5. Остатки
-- 5.1 таблицы остатков пустые
SELECT 'stock' AS tbl, COUNT(*) AS cnt FROM stock
UNION ALL SELECT 'onhand', COUNT(*) FROM onhand
UNION ALL SELECT 'storagesonhand', COUNT(*) FROM storagesonhand
UNION ALL SELECT 'adjustment', COUNT(*) FROM adjustment
UNION ALL SELECT 'closingcount', COUNT(*) FROM closingcount
UNION ALL SELECT 'addclosingcount', COUNT(*) FROM addclosingcount
UNION ALL SELECT 'stockcounter', COUNT(*) FROM stockcounter
UNION ALL SELECT 'stores', COUNT(*) FROM stores
UNION ALL SELECT 'storeroom', COUNT(*) FROM storeroom
UNION ALL SELECT 'prodstores', COUNT(*) FROM prodstores;

-- 5.2 связана ли stockperiod с товарами
SELECT COUNT(*) AS total,
       SUM(CASE WHEN p1.id IS NOT NULL THEN 1 ELSE 0 END) AS match_by_id,
       SUM(CASE WHEN p2.id IS NOT NULL THEN 1 ELSE 0 END) AS match_by_productid
FROM stockperiod s
LEFT JOIN product p1 ON CAST(p1.id AS varchar(50)) = s.productid
LEFT JOIN product p2 ON p2.productid = s.productid;

-- 5.3 заполнено ли поле productid в stockperiod
SELECT COUNT(*) AS total,
       SUM(CASE WHEN productid IS NULL OR productid = '' THEN 1 ELSE 0 END) AS empty_productid
FROM stockperiod;

-- 5.4 в какой колонке хранится количество
SELECT OperationID, COUNT(*) AS ops,
       SUM(Quantity) AS sum_quantity, SUM([Count]) AS sum_count, SUM(Rest) AS sum_rest
FROM bm_StorageOperations
GROUP BY OperationID;

-- 5.5 знак и диапазон значений Count / Quantity / Rest
SELECT OperationID,
       SUM(CASE WHEN [Count] > 0 THEN 1 ELSE 0 END) AS count_pos,
       SUM(CASE WHEN [Count] < 0 THEN 1 ELSE 0 END) AS count_neg,
       MIN(Quantity) AS q_min, MAX(Quantity) AS q_max,
       MIN(Rest) AS rest_min, MAX(Rest) AS rest_max
FROM bm_StorageOperations
GROUP BY OperationID;

-- 5.6 товары: только списания / только приходы / и то и другое / отрицательный остаток
SELECT SUM(CASE WHEN rec = 0 AND wo <> 0 THEN 1 ELSE 0 END) AS only_writeoff,
       SUM(CASE WHEN rec <> 0 AND wo = 0 THEN 1 ELSE 0 END) AS only_receipt,
       SUM(CASE WHEN rec <> 0 AND wo <> 0 THEN 1 ELSE 0 END) AS both_types,
       SUM(CASE WHEN rec + wo < 0 THEN 1 ELSE 0 END) AS negative_balance,
       COUNT(*) AS products
FROM (SELECT ProductID,
             SUM(CASE WHEN OperationID = 1 THEN [Count] ELSE 0 END) AS rec,
             SUM(CASE WHEN OperationID = 2 THEN [Count] ELSE 0 END) AS wo
      FROM bm_StorageOperations GROUP BY ProductID) x;

-- 5.7 совпадает ли bm_StorageOperations_Table с bm_StorageOperations
SELECT COUNT(*) AS in_table,
       SUM(CASE WHEN o.ID IS NOT NULL THEN 1 ELSE 0 END) AS same_id_in_ops,
       SUM(CASE WHEN o.ID IS NOT NULL AND o.DocumentID = t.DocumentID AND o.ProductID = t.ProductID THEN 1 ELSE 0 END) AS same_row
FROM bm_StorageOperations_Table t
LEFT JOIN bm_StorageOperations o ON o.ID = t.ID;

-- 5.8 типы операций и период в bm_StorageOperations_Table
SELECT OperationID, COUNT(*) AS cnt, MIN(DateAdd) AS first_dt, MAX(DateAdd) AS last_dt
FROM bm_StorageOperations_Table
GROUP BY OperationID;

-- 6. Количество строк в таблицах анализа
SELECT t.name AS table_name, SUM(p.rows) AS row_count
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
WHERE t.name IN ('bm_StorageOperations','bm_StorageOperations_Table','bm_StorageOperationsType','vendors','product','storages','bm_JournalBarnetDocs',
 'receiving','orders','journal','bm_Journal_Details','transtype','pricelist','PreReceipt','paymenttype','vendorgroup','bm_Companies','bm_Contracts',
 'personnel','bm_JournalSessions','bm_PersonnelSecurity','bm_SecurityObjects','securityaccess','bm_BonusHistory','bm_ShiftsOperations','bm_WorkHours',
 'stockperiod','beginperiod','wastemessages','bm_ReasonDebit')
GROUP BY t.name
ORDER BY row_count DESC;

-- 7. Проверка всех связей из ER-диаграмм (orphans - ссылки на несуществующие записи)
SELECT 'StorageOps.OperationID -> StorageOperationsType' AS relation, COUNT(*) AS child_rows,
       SUM(CASE WHEN p.ID IS NULL THEN 1 ELSE 0 END) AS orphans
FROM bm_StorageOperations c LEFT JOIN bm_StorageOperationsType p ON p.ID = c.OperationID
UNION ALL
SELECT 'StorageOps.ProductID -> product', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM bm_StorageOperations c LEFT JOIN product p ON p.id = c.ProductID
UNION ALL
SELECT 'StorageOps.StorageID -> storages', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM bm_StorageOperations c LEFT JOIN storages p ON p.id = c.StorageID
UNION ALL
SELECT 'StorageOps.DocumentID -> JournalBarnetDocs', COUNT(*), SUM(CASE WHEN p.ID IS NULL THEN 1 ELSE 0 END)
FROM bm_StorageOperations c LEFT JOIN bm_JournalBarnetDocs p ON p.ID = c.DocumentID
UNION ALL
SELECT 'StorageOps.VendorID -> vendors (без FK)', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM bm_StorageOperations c LEFT JOIN vendors p ON p.id = c.VendorID WHERE c.VendorID > 0
UNION ALL
SELECT 'StorageOps.ReasonID -> bm_ReasonDebit (без FK)', COUNT(*), SUM(CASE WHEN p.ID IS NULL THEN 1 ELSE 0 END)
FROM bm_StorageOperations c LEFT JOIN bm_ReasonDebit p ON p.ID = c.ReasonID WHERE c.ReasonID > 0
UNION ALL
SELECT 'journal.transtype -> transtype', COUNT(*), SUM(CASE WHEN p.transtypeid IS NULL THEN 1 ELSE 0 END)
FROM journal c LEFT JOIN transtype p ON p.transtypeid = c.transtype
UNION ALL
SELECT 'Journal_Details.SourceID -> journal', COUNT(*), SUM(CASE WHEN p.transnumber IS NULL THEN 1 ELSE 0 END)
FROM bm_Journal_Details c LEFT JOIN journal p ON p.transnumber = c.SourceID
UNION ALL
SELECT 'Journal_Details.ProductID -> product', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM bm_Journal_Details c LEFT JOIN product p ON p.id = c.ProductID
UNION ALL
SELECT 'pricelist.productid -> product', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM pricelist c LEFT JOIN product p ON p.id = c.productid
UNION ALL
SELECT 'vendors.clientgroup -> vendorgroup', COUNT(*), SUM(CASE WHEN p.vendorgroupid IS NULL THEN 1 ELSE 0 END)
FROM vendors c LEFT JOIN vendorgroup p ON p.vendorgroupid = c.clientgroup
UNION ALL
SELECT 'product.vendorid -> vendors (без FK)', COUNT(*), SUM(CASE WHEN p.id IS NULL THEN 1 ELSE 0 END)
FROM product c LEFT JOIN vendors p ON p.id = c.vendorid WHERE c.vendorid > 0
UNION ALL
SELECT 'JournalSessions.PersonID -> personnel (без FK)', COUNT(*), SUM(CASE WHEN p.personid IS NULL THEN 1 ELSE 0 END)
FROM bm_JournalSessions c LEFT JOIN personnel p ON p.personid = c.PersonID WHERE c.PersonID <> 0
UNION ALL
SELECT 'JournalBarnetDocs.PersonID -> personnel (без FK)', COUNT(*), SUM(CASE WHEN p.personid IS NULL THEN 1 ELSE 0 END)
FROM bm_JournalBarnetDocs c LEFT JOIN personnel p ON p.personid = c.PersonID WHERE c.PersonID <> 0
UNION ALL
SELECT 'PersonnelSecurity.PersonID -> personnel (без FK)', COUNT(*), SUM(CASE WHEN p.personid IS NULL THEN 1 ELSE 0 END)
FROM bm_PersonnelSecurity c LEFT JOIN personnel p ON p.personid = c.PersonID WHERE c.PersonID <> 0
UNION ALL
SELECT 'PersonnelSecurity.ObjectID -> SecurityObjects', COUNT(*), SUM(CASE WHEN p.ID IS NULL THEN 1 ELSE 0 END)
FROM bm_PersonnelSecurity c LEFT JOIN bm_SecurityObjects p ON p.ID = c.ObjectID
UNION ALL
SELECT 'BonusHistory.personid -> personnel', COUNT(*), SUM(CASE WHEN p.personid IS NULL THEN 1 ELSE 0 END)
FROM bm_BonusHistory c LEFT JOIN personnel p ON p.personid = c.personid
UNION ALL
SELECT 'personnel.securityaccess -> securityaccess (без FK)', COUNT(*), SUM(CASE WHEN p.securityaccessid IS NULL THEN 1 ELSE 0 END)
FROM personnel c LEFT JOIN securityaccess p ON p.securityaccessid = c.securityaccess
UNION ALL
SELECT 'JournalBarnetDocs.ShiftID -> ShiftsOperations', COUNT(*), SUM(CASE WHEN p.ID IS NULL THEN 1 ELSE 0 END)
FROM bm_JournalBarnetDocs c LEFT JOIN bm_ShiftsOperations p ON p.ID = c.ShiftID
UNION ALL
SELECT 'storages.ResponsibleID -> personnel (без FK)', COUNT(*), SUM(CASE WHEN p.personid IS NULL THEN 1 ELSE 0 END)
FROM storages c LEFT JOIN personnel p ON p.personid = c.ResponsibleID;
