-- Assumptions and processing notes:
-- - This file was generated deterministically by processing files in the following order:
--   1.md, 2.md, 3.md, 4.md
-- - All original non-SQL markdown lines were converted to SQL comments by prefixing each line with "-- ".
-- - SQL code blocks that contain queries (SELECT, INSERT, CREATE, WITH, UPDATE, DELETE, etc.) were inserted as-is (without comment prefix).
-- - Image association for SELECT queries:
--   * For each file X.md, images in ./work/ whose filename begins with "X." were listed and sorted in natural order by the numeric part after "X." (e.g., 3.1, 3.2.A, 3.2.B, ...).
--   * The nth SELECT occurrence in X.md is associated with the nth image in that sorted list.
--   * If an image is available it is noted immediately above the corresponding SELECT as:
--       -- Image: ./work/<full filename>
--     where <full filename> is the exact filename as found on disk.
--   * If a SELECT did not have a corresponding image, a comment was inserted:
--       -- Image: (missing for this SELECT)
-- - Only SELECT occurrences that are standalone query blocks (the typical COUNT(*) queries in the markdown) were considered for image mapping. SELECTs that appear inside schema creation blocks (e.g., "CREATE TABLE ... AS SELECT ...") were not treated as primary SELECT queries for image mapping unless they appear as their own query block.
-- - No files in ./work/ were modified. The only output is this file.
-- - If something was referenced but not found, it is noted explicitly near the expected location.
-- - Ordering and original line breaks are preserved as much as possible.

-- ==== File: 1.md ====
-- ### 1. Opérations de sélection : Sélectivité petite
--
-- **Objective:** `SELECT COUNT(*) FROM T1 WHERE T1.col2=1`
--
-- #### Config 1: Sans optimisation (FULL)
--
-- * **Schema:** No changes.
-- * **Query:**
-- Image: ./work/1.1 full.png
SELECT /*+ FULL(T1) */ COUNT(*) FROM T1 WHERE T1.col2=1;
--
--
--
-- #### Config 2: Index Secondaire
--
-- * **Schema (Create Index):**
CREATE INDEX idx_t1_col2 ON T1(col2);
--
--
-- * **Query:**
-- Image: ./work/1.2 secondaire.png
SELECT /*+ INDEX(T1 idx_t1_col2) */ COUNT(*) FROM T1 WHERE T1.col2=1;
--
--
--
-- #### Config 3: Hash Cluster
--
-- * **Schema (Create Cluster & Table):**
-- *Note: `HASHKEYS` is set to 100 based on the script's random generation `value(1,100)` for `col2`.*
CREATE CLUSTER cluster_t1_col2 (col2 INTEGER) HASHKEYS 100;

CREATE TABLE T1_Cluster_Hash
CLUSTER cluster_t1_col2 (col2)
AS SELECT * FROM T1;
--
--
-- * **Query:**
-- Image: ./work/1.3 hash cluster.png
SELECT /*+ HASH(T1_Cluster_Hash) */ COUNT(*) FROM T1_Cluster_Hash WHERE col2=1;

-- ==== File: 2.md ====
-- ### 2. Opérations de sélection : Sélectivité grande
--
-- **Objective:** `SELECT COUNT(*) FROM T1 WHERE T1.col3=1`
--
-- #### Config 1: Sans optimisation (FULL)
--
-- * **Schema:** No changes.
-- * **Query:**
-- Image: ./work/2.1 full.png
SELECT /*+ FULL(T1) */ COUNT(*) FROM T1 WHERE T1.col3=1;
--
--
--
-- #### Config 2: Index Secondaire
--
-- * **Schema (Create Index):**
CREATE INDEX idx_t1_col3 ON T1(col3);
--
--
-- * **Query:**
-- Image: ./work/2.2 secondaire.png
SELECT /*+ INDEX(T1 idx_t1_col3) */ COUNT(*) FROM T1 WHERE T1.col3=1;
--
--
--
-- #### Config 3: Hash Cluster
--
-- * **Schema (Create Cluster & Table):**
-- *Note: `HASHKEYS` is set to 2 because `col3` values are `1` or `2`.*
CREATE CLUSTER cluster_t1_col3 (col3 INTEGER) HASHKEYS 2;

CREATE TABLE T1_Cluster_Hash_Large
CLUSTER cluster_t1_col3 (col3)
AS SELECT * FROM T1;
--
--
-- * **Query:**
-- Image: ./work/2.3 hash cluster.png
SELECT /*+ HASH(T1_Cluster_Hash_Large) */ COUNT(*) FROM T1_Cluster_Hash_Large WHERE col3=1;
--
--
--
-- #### Config 4: Bitmap Index
--
-- * **Schema:**
-- *Note: la création d'index bitmap n'est supportée que par les versions récentes d'oracle XE 18c et 21c.*
DROP INDEX IDX_T1_COL3;
CREATE BITMAP INDEX idx_t1_col3_bmp ON T1(col3);
--
--
-- * **Query:**
-- Image: ./work/2.4 bitmap.png
SELECT /*+ INDEX(T1 idx_t1_col3_bmp) */ COUNT(*) FROM T1 WHERE T1.col3=1;

-- ==== File: 3.md ====
-- ### 3. Opérations de jointure : Jointure simple
--
-- **Objective:** `SELECT COUNT(*) FROM T1, T2 WHERE T1.col1 = T2.col1`
--
-- #### Config 1: Sans optimisation (FULL)
--
-- * **Query:**
-- Image: ./work/3.1 full.png
SELECT /*+ FULL(T1) FULL(T2) */ COUNT(*) FROM T1, T2 WHERE T1.col1 = T2.col1;
--
--
--
-- #### Config 2: Index Secondaires + Join Hints
--
-- * **Schema (Create Indexes):**
CREATE INDEX idx_t1_col1_join ON T1(col1);
CREATE INDEX idx_t2_col1_join ON T2(col1);
--
--
-- * **Query (Choose one hint as per instructions):**
-- *Option A: Nested Loop with Index*
-- Image: ./work/3.2.A secondaire nested loop.png
SELECT /*+ USE_NL_WITH_INDEX(T1 idx_t1_col1_join) */ COUNT(*) FROM T1, T2 WHERE T1.col1 = T2.col1;
--
--
-- *Option B: Hash Join*
-- Image: ./work/3.2.B hash join.png
SELECT /*+ USE_HASH(T1 T2) */ COUNT(*) FROM T1, T2 WHERE T1.col1 = T2.col1;
--
--
-- *Option C: Merge Join*
-- Image: ./work/3.2.C merge join.png
SELECT /*+ USE_MERGE(T1 T2) */ COUNT(*) FROM T1, T2 WHERE T1.col1 = T2.col1;
--
--
--
-- #### Config 3: Hash Cluster Hétérogène
--
-- * **Schema:**
-- *Stores T1 and T2 data physically together based on `col1`.*
CREATE CLUSTER cluster_join_hetero (col1 INTEGER) HASHKEYS 10000;

CREATE TABLE T1_Join_Clust CLUSTER cluster_join_hetero (col1) AS SELECT * FROM T1;
CREATE TABLE T2_Join_Clust CLUSTER cluster_join_hetero (col1) AS SELECT * FROM T2;
--
--
-- * **Query:**
-- Image: ./work/3.3 hash cluster.png
SELECT COUNT(*) FROM T1_Join_Clust t1, T2_Join_Clust t2 WHERE t1.col1 = t2.col1;

-- ==== File: 4.md ====
-- #### Config 4: Index Cluster Homogènes
--
-- * **Schema:**
-- *Two separate clusters, indexed.*
-- Cluster for T1
CREATE CLUSTER cluster_t1_idx (col1 INTEGER);
CREATE INDEX idx_cluster_t1 ON CLUSTER cluster_t1_idx;
CREATE TABLE T1_Idx_Clust CLUSTER cluster_t1_idx (col1) AS SELECT * FROM T1;
--
-- -- Cluster for T2
CREATE CLUSTER cluster_t2_idx (col1 INTEGER);
CREATE INDEX idx_cluster_t2 ON CLUSTER cluster_t2_idx;
CREATE TABLE T2_Idx_Clust CLUSTER cluster_t2_idx (col1) AS SELECT * FROM T2;
--
--
-- * **Query:**
-- Image: ./work/4.1 proposition cluster.png
SELECT COUNT(*) FROM T1_Idx_Clust t1, T2_Idx_Clust t2 WHERE t1.col1 = t2.col1;
--
--
--
-- ---
--
-- ### 4. Jointure double avec sélection
--
-- **Objective:** `SELECT COUNT(*) FROM T1, T2, T3 WHERE T1.col1=T3.col11 AND T2.col1=T3.col12 AND T1.col2=1`
--
-- #### Config 1: Proposed Optimization (Best Performance)
--
-- * **Strategy:** Create indexes on the join columns (`col1`, `col11`, `col12`) and the selection column (`col2`). The selection on `T1.col2=1` is highly selective (1%), so an index there is critical.
-- * **Schema:**
-- Drop all indexes on table T1, T2, T3
BEGIN
  FOR r IN (SELECT index_name FROM user_indexes WHERE table_name IN ('T1', 'T2', 'T3')) LOOP
    EXECUTE IMMEDIATE 'DROP INDEX ' || r.index_name;
  END LOOP;
END;
/
CREATE INDEX idx_t1_col2_opt ON T1(col2);
CREATE INDEX idx_t1_col1_opt ON T1(col1);
CREATE INDEX idx_t2_col1_opt ON T2(col1);
CREATE INDEX idx_t3_col11_opt ON T3(col11);
CREATE INDEX idx_t3_col12_opt ON T3(col12);
--
--
-- * **Query:**
-- Image: ./work/4.2 jointure double.png
SELECT /*+ INDEX(T1 idx_t1_col2_opt) */ COUNT(*)
FROM T1, T2, T3
WHERE T1.col1 = T3.col11
  AND T2.col1 = T3.col12
  AND T1.col2 = 1;
--
--
--
-- #### Config 2: Modify Join Order (ORDERED hint)
--
-- * **Objective:** Force a specific join order. For example, force T1 to join T3 first, then T2.
-- * **Query:**
-- Image: ./work/4.3 jointure double ordered.png
SELECT /*+ ORDERED */ COUNT(*)
FROM T1, T3, T2
WHERE T1.col1 = T3.col11
  AND T2.col1 = T3.col12
  AND T1.col2 = 1;
--
--
-- *(Note: Ensure the tables in the `FROM` clause are ordered exactly as you want them joined when using `ORDERED`).*
