-- Postgres has no ADD CONSTRAINT IF NOT EXISTS, so each FK is dropped (if present)
-- and added again. This keeps the file safe to run any number of times.

ALTER TABLE raw.transactions
    DROP CONSTRAINT IF EXISTS fk_raw_transactions_run;
ALTER TABLE raw.transactions
    ADD CONSTRAINT fk_raw_transactions_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE raw.snapshots
    DROP CONSTRAINT IF EXISTS fk_raw_snapshots_run;
ALTER TABLE raw.snapshots
    ADD CONSTRAINT fk_raw_snapshots_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE raw.fx_rates
    DROP CONSTRAINT IF EXISTS fk_raw_fx_rates_run;
ALTER TABLE raw.fx_rates
    ADD CONSTRAINT fk_raw_fx_rates_run
    FOREIGN KEY (api_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE stg.transactions
    DROP CONSTRAINT IF EXISTS fk_stg_transactions_run;
ALTER TABLE stg.transactions
    ADD CONSTRAINT fk_stg_transactions_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE stg.snapshots
    DROP CONSTRAINT IF EXISTS fk_stg_snapshots_run;
ALTER TABLE stg.snapshots
    ADD CONSTRAINT fk_stg_snapshots_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);
