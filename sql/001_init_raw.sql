CREATE TABLE IF NOT EXISTS raw.transactions (
	transaction_id SERIAL PRIMARY KEY,
	day SMALLINT NOT NULL,
	amount NUMERIC NOT NULL,
	category TEXT NOT NULL,
	source_file TEXT NOT NULL,
	loaded_at TIMESTAMP NOT NULL,
	file_run_id INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS raw.snapshots (
	snapshot_id SERIAL PRIMARY KEY,
	day SMALLINT NOT NULL,
	amount NUMERIC NOT NULL,
	category TEXT NOT NULL,
	source_file TEXT NOT NULL,
	loaded_at TIMESTAMP NOT NULL,
	file_run_id INTEGER NOT NULL,
	currency TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS raw.fx_rates (
	fx_rate_id SERIAL PRIMARY KEY,
	date DATE NOT NULL,
	currency_pair TEXT NOT NULL,
	rate NUMERIC NOT NULL,
	rate_timestamp BIGINT NOT NULL,
	loaded_at TIMESTAMP NOT NULL,
	api_run_id INTEGER NOT NULL
);