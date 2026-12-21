# Economy and Dupe Prevention — Proposed Architecture

**Not implemented.** Offline inventory, save files and rewards must NEVER be imported into a shared online economy.

Required before online launch:
- Server-authoritative combat rewards, unique item issuance, currency and balances.
- Integer asset amounts, authenticated requests, strict validation and rate limits.
- Atomic database transactions, unique constraints, row locking, persisted idempotency keys/results.
- Marketplace escrow, concurrent-purchase exclusion, safe cancellation and expiry.
- Two-player trade confirmation invalidation on every offer edit; atomic settlement and receipts.
- Append-only audit ledger, asset conservation, emergency trade/reward kill switches.
- Automated simultaneous transaction, replay, crash, timeout and fault-injection tests.
- Economy simulation and balancing before public release.

Never describe online trading as secure or dupe-proof before implementation and independent testing.
