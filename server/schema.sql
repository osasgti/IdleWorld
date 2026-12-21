-- Development schema. Apply to a fresh PostgreSQL database.
BEGIN;
CREATE TABLE accounts (
 id uuid PRIMARY KEY,
 gold bigint NOT NULL DEFAULT 0 CHECK (gold BETWEEN 0 AND 1000000000000)
);
CREATE TABLE items (
 id uuid PRIMARY KEY,
 template text NOT NULL,
 owner_id uuid NOT NULL REFERENCES accounts(id),
 custody text NOT NULL DEFAULT 'inventory' CHECK (custody IN ('inventory','escrow'))
);
CREATE TABLE listings (
 id uuid PRIMARY KEY,
 item_id uuid NOT NULL REFERENCES items(id),
 seller_id uuid NOT NULL REFERENCES accounts(id),
 price bigint NOT NULL CHECK (price BETWEEN 1 AND 1000000000000),
 state text NOT NULL DEFAULT 'open' CHECK (state IN ('open','sold','cancelled')),
 buyer_id uuid REFERENCES accounts(id),
 CHECK ((state = 'sold') = (buyer_id IS NOT NULL))
);
CREATE UNIQUE INDEX one_open_listing ON listings(item_id) WHERE state='open';
CREATE TABLE operations (
 actor uuid NOT NULL REFERENCES accounts(id),
 request_id uuid NOT NULL,
 operation text NOT NULL,
 payload jsonb NOT NULL,
 result jsonb,
 PRIMARY KEY(actor,request_id)
);
CREATE TABLE ledger (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 actor uuid NOT NULL REFERENCES accounts(id),
 request_id uuid NOT NULL,
 account_id uuid NOT NULL REFERENCES accounts(id),
 gold_delta bigint NOT NULL,
 item_id uuid REFERENCES items(id),
 event text NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(actor,request_id) REFERENCES operations(actor,request_id)
);
CREATE TABLE economy_control (
 singleton boolean PRIMARY KEY CHECK(singleton),
 market_enabled boolean NOT NULL DEFAULT false
);
INSERT INTO economy_control(singleton) VALUES(true);
COMMIT;
