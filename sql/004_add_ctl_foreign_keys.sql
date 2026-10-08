ALTER TABLE raw.transactions
    ADD CONSTRAINT fk_raw_transactions_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE raw.snapshots
    ADD CONSTRAINT fk_raw_snapshots_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE raw.fx_rates
    ADD CONSTRAINT fk_raw_fx_rates_run
    FOREIGN KEY (api_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE stg.transactions
    ADD CONSTRAINT fk_stg_transactions_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);

ALTER TABLE stg.snapshots
    ADD CONSTRAINT fk_stg_snapshots_run
    FOREIGN KEY (file_run_id) REFERENCES ctl.pipeline_runs (run_id);