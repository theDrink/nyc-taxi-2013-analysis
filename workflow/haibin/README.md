# NYC Taxi 2013 — Haibin's data processing workflow

Recovered from the actual Terminal A/B/C session transcripts, December 4–5, 2026. The formal HiveQL statements are taken from the recorded successful runs, with account names replaced by `YOUR_USER`. Earlier trial queries, raw logs, server addresses, and credentials are excluded. The shell commands are grouped into stages; this packaged workflow has not been rerun.

## Execution order

Use the course Linux/Hadoop environment and Beeline, not the local Mac shell for cluster commands. Replace `YOUR_USER` in scripts and HiveQL with your own course account/database. Use your own isolated HDFS paths and tables; the scripts contain DROP TABLE and INSERT OVERWRITE operations. Execute one stage at a time, and check outputs before continuing.

1. `01_download_extract.sh`: download the original archive and extract the 12 monthly archives using 7-Zip; includes the recorded September duplicate-entry repair. The source archive produced a header-overflow warning even when extraction succeeded. Check that all 12 archives exist before sampling.
2. `02_prepare_sample.sh`: deterministic accumulator-based sampling across all 12 months, targeting 1.8–2.0 billion bytes.
3. `03_hdfs_upload.sh`: verify the sample against its manifest and upload sample CSVs and calendar. Before this step, copy `data/calendar_2013.csv` to `$HOME/nyc2013_linux_hive/data/calendar_2013.csv`. This calendar was reconstructed from the observed schema and 365-day count; the original calendar file was not included in the transcripts.
4. In Beeline, run `04_create_tables.hql`, `05_clean.hql`, `06_temporal.hql`, `07_spatial.hql`, and `08_validate_export.hql` in order, using the course-provided connection. The spatial stage preserves the final corrected grid expressions and vectorization settings, not the superseded grid implementation.
5. `09_merge_exports.sh`: merge the nine HDFS exports into local CSVs under `$HOME/nyc2013_linux_hive/results_formal`. The original merge logged temporary-directory cleanup warnings; the CSV files were saved. The day-count export was completed later and is included in the final SQL stage here.

## Recorded results

- Source archive: 11,849,073,510 bytes.
- Formal sample: 11,405,267 trips, 1,899,983,674 bytes, 65,858 parts per million sampling rate.
- Retained after cleaning: 11,299,701 trips.
- Valid pickup coordinates: 11,100,757; valid dropoff coordinates: 11,098,224.
- Five validation checks passed in the recorded session.

`evidence/` contains complete CSV tables printed in the transcripts (manifest, monthly counts, day counts, and validation), not regenerated analysis. The full daily/hourly/grid/top-cell/quality/summary CSV files and charts are not included; the original exports should be supplied separately if needed. The raw data and test/debug workflow are intentionally excluded.

Source: https://chriswhong.com/open-data/foil_nyc_taxi/ ; archive used: https://archive.org/download/nycTaxiTripData2013/tripData2013.zip
