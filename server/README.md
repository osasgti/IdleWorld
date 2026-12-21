# Economy foundation — experimental
PostgreSQL + Python/psycopg transaction layer. Market disabled by default.
Implemented source: escrow listing, purchase, cancellation, persistent successful request replay, row locking, 3% rounded-down fee, balance constraints and sale ledger.
Not implemented: authentication/API, reward issuance, direct trade, expiry, complete ledger, retry handling, production roles, migrations and integration/concurrency tests. Do not expose this module to players. Run each operation on a dedicated connection with no outer transaction. Deadlocks may require retrying the entire transaction with the same request ID. No client/offline balances are trusted.
