CREATE TABLE stg.transactions (
    transaction_id     SERIAL PRIMARY KEY,
    raw_transaction_id INTEGER NOT NULL REFERENCES raw.transactions(transaction_id) ON DELETE CASCADE,
    transaction_date   DATE NOT NULL,
    amount             NUMERIC NOT NULL,
    raw_category       TEXT NOT NULL,
    clean_category     TEXT NOT NULL,
    flow_type          TEXT NOT NULL,
    source_file        TEXT NOT NULL,
    file_run_id         INTEGER NOT NULL,
    loaded_at          TIMESTAMP NOT NULL DEFAULT NOW()
);

ALTER TABLE stg.transactions
    DROP CONSTRAINT transactions_raw_transaction_id_fkey;

ALTER TABLE stg.transactions
    ADD CONSTRAINT transactions_raw_transaction_id_fkey
    FOREIGN KEY (raw_transaction_id)
    REFERENCES raw.transactions (transaction_id)
    ON DELETE CASCADE;


DROP TABLE stg.transactions 