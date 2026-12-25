--------------------------------
---crm_cust_info
--------------------------------

---- Check for nulls or Duplicates in PK
SELECT 
cst_id,
COUNT(*)
FROM bronze.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) >1 OR cst_id IS NULL

----- cst_firstname, cst_lastname, cst_gndr
SELECT cst_lastname
FROM bronze.crm_cust_info
WHERE cst_lastname != TRIM(cst_lastname)

---- Data Standardization & Consistency (cst_gndr, cst_material_status

SELECT DISTINCT(cst_marital_status)
FROM bronze.crm_cust_info

--------------------------------
---crm_prd_info
--------------------------------

--- >>> bronze 

---- Check for nulls or Duplicates in PK
SELECT 
prd_id,
COUNT(*)
FROM bronze.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) >1 OR prd_id IS NULL

--- check for unwanted spaces

SELECT prd_nm
FROM bronze.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)

--- check for nulls or negative number

SELECT prd_cost
FROM bronze.crm_prd_info
where prd_cost<0 OR prd_cost IS NULL

--- check data standardization & consistency 

SELECT DISTINCT prd_line
FROM bronze.crm_prd_info

--- check for invalid date orders

SELECT * 
FROM bronze.crm_prd_info
WHERE prd_end_dt < prd_start_dt

/*
LEAD(), SQL'de kendi kendine birleştirme (SELF JOIN) yapmaya gerek kalmadan, 
mevcut satırdan bir sonraki (veya belirtilen sayıdaki sonraki) satırın değerine erişmeni sağlayan bir Window Function (Pencere Fonksiyonu)'dur.
*/

SELECT 
	prd_id,
	prd_key,
	prd_nm,
	prd_start_dt,
	prd_end_dt,
	LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)-1 AS prd_end_dt_test
	FROM bronze.crm_prd_info
WHERE prd_key IN ('AC-HE-HL-U509-R', 'AC-HE-HL-U509')

-- >>>>>>>>>>>>>>> Silver

---- Check for nulls or Duplicates in PK
SELECT 
prd_id,
COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) >1 OR prd_id IS NULL

--- check for unwanted spaces

SELECT prd_nm
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)

--- check for nulls or negative number

SELECT prd_cost
FROM silver.crm_prd_info
where prd_cost<0 OR prd_cost IS NULL

--- check data standardization & consistency 

SELECT DISTINCT prd_line
FROM silver.crm_prd_info

--- check for invalid date orders

SELECT * 
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt

SELECT * 
FROM silver.crm_prd_info

--------------------------------
--- crm_sales_details
--------------------------------

--- >>>bronze

--- check for unwanted spaces
SELECT * 
FROM bronze.crm_sales_details
WHERE sls_ord_num != TRIM(sls_ord_num)

SELECT * 
FROM bronze.crm_sales_details
WHERE sls_prd_key NOT IN (SELECT prd_key FROM silver.crm_prd_info)

SELECT * 
FROM bronze.crm_sales_details
WHERE sls_cust_id NOT IN (SELECT cst_id FROM silver.crm_cust_info)

-- check invalid dates (sls_order_dt, sls_ship_dt, sls_due_dt)

SELECT 
NULLIF(sls_order_dt, 0) AS sls_order_dt
FROM bronze.crm_sales_details
WHERE sls_order_dt <=0
OR LEN(sls_order_dt) !=8
OR sls_order_dt > 20500101
OR sls_order_dt < 19000101

-- check for invalid date orders

SELECT 
* 
FROM bronze.crm_sales_details
WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt

--- check data consistency:  between sales, quanitty, price
--- Sales = Quantity * Price
--- Value must not be null, zero or negative

SELECT DISTINCT
sls_sales,
sls_quantity,
sls_price
FROM bronze.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <=0 OR sls_quantity <=0 OR sls_price <=0
ORDER BY sls_sales, sls_quantity, sls_price

SELECT DISTINCT 
	sls_sales AS old_sls_sales,
	sls_quantity,
	sls_price as old_sls_price,
CASE WHEN sls_sales IS NULL OR sls_sales <=0 OR sls_sales != sls_quantity * ABS(sls_price)
	 THEN sls_quantity * ABS(sls_price)
	 ELSE sls_sales
END AS sls_sales,
CASE WHEN sls_price IS NULL OR sls_price <=0
	 THEN sls_sales / NULLIF(sls_quantity,0)
	 ELSE sls_price
END AS sls_price
FROM bronze.crm_sales_details

--- >>> silver

SELECT 
* 
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt

SELECT DISTINCT
sls_sales,
sls_quantity,
sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
OR sls_sales <=0 OR sls_quantity <=0 OR sls_price <=0
ORDER BY sls_sales, sls_quantity, sls_price

SELECT * FROM silver.crm_sales_details

--------------------------------
--- erp_cust_az12
--------------------------------

--- >>>> bronze

--- identify Out of Range Dates

SELECT DISTINCT
	bdate
FROM bronze.erp_cust_az12
WHERE bdate < '1924-01-01' or bdate > GETDATE()

-- data standardization & consistency

SELECT DISTINCT gen,
	CASE WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
		 WHEN UPPER(TRIM(gen)) IN ('M', 'MALE') THEN 'Male'
		 ELSE 'n/a'
	END gen
FROM bronze.erp_cust_az12


--- silver 

SELECT DISTINCT
	bdate
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01' or bdate > GETDATE()

-- data standardization & consistency

SELECT DISTINCT gen
FROM silver.erp_cust_az12

SELECT * FROM silver.erp_cust_az12

--------------------------------
--- erp_loc_a101
--------------------------------

--- >>> bronze

SELECT 
	REPLACE(cid, '-', '') cid,
	cntry
FROM bronze.erp_loc_a101

-- Data standardization & consistency 

SELECT DISTINCT cntry 
FROM  bronze.erp_loc_a101
ORDER BY cntry

SELECT DISTINCT
cntry AS old_cntry,
	CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
		 WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
		 WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
		 ELSE TRIM(cntry)
	END AS cntry
FROM bronze.erp_loc_a101

-- >>> silver

SELECT 
	REPLACE(cid, '-', '') cid,
	cntry
FROM silver.erp_loc_a101

-- Data standardization & consistency 

SELECT DISTINCT cntry 
FROM  silver.erp_loc_a101
ORDER BY cntry

SELECT DISTINCT
cntry AS old_cntry,
	CASE WHEN TRIM(cntry) = 'DE' THEN 'Germany'
		 WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
		 WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
		 ELSE TRIM(cntry)
	END AS cntry
FROM silver.erp_loc_a101

--------------------------------
--- erp_px_cat_g1v2
--------------------------------

--- >> bronze

-- check for unwanted spaces 
SELECT * FROM bronze.erp_px_cat_g1v2
WHERE cat != TRIM(cat) OR subcat != TRIM(subcat) OR maintenance != TRIM(maintenance)

-- data standardization & consistency (cat, subcat, maintenance)

SELECT DISTINCT
	subcat
FROM bronze.erp_px_cat_g1v2

--- >>> silver

SELECT * FROM silver.erp_px_cat_g1v2
