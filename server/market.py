"""Internal transaction layer, not an authenticated public API.
Caller must supply a trusted authenticated actor. No offline save import.
Requires psycopg 3 and PostgreSQL.
"""
import uuid
from psycopg.types.json import Jsonb

MAX_GOLD = 10**12

class MarketError(Exception):
    pass

def _begin(cur, actor, key, operation, payload):
    cur.execute("SELECT market_enabled FROM economy_control WHERE singleton FOR SHARE")
    if not cur.fetchone()[0]:
        raise MarketError("market disabled")
    cur.execute("""INSERT INTO operations(actor,request_id,operation,payload)
        VALUES(%s,%s,%s,%s) ON CONFLICT DO NOTHING RETURNING request_id""",
        (actor,key,operation,Jsonb(payload)))
    if cur.fetchone():
        return None
    cur.execute("SELECT operation,payload,result FROM operations WHERE actor=%s AND request_id=%s FOR UPDATE",(actor,key))
    old, args, result = cur.fetchone()
    if old != operation or args != payload or result is None:
        raise MarketError("request conflict")
    return result

def _finish(cur, actor, key, result):
    cur.execute("UPDATE operations SET result=%s WHERE actor=%s AND request_id=%s",(Jsonb(result),actor,key))
    return result

def list_item(conn, actor, key, item, price):
    if type(price) is not int or not 1 <= price <= MAX_GOLD:
        raise MarketError("invalid price")
    payload = {"item":str(item),"price":price}
    with conn.transaction(), conn.cursor() as cur:
        replay = _begin(cur,actor,key,"list",payload)
        if replay is not None:
            return replay
        cur.execute("UPDATE items SET custody='escrow' WHERE id=%s AND owner_id=%s AND custody='inventory' RETURNING id",(item,actor))
        if not cur.fetchone():
            raise MarketError("item unavailable")
        listing = uuid.uuid4()
        cur.execute("INSERT INTO listings(id,item_id,seller_id,price) VALUES(%s,%s,%s,%s)",(listing,item,actor,price))
        return _finish(cur,actor,key,{"listing":str(listing)})

def buy(conn, actor, key, listing, expected_price):
    if type(expected_price) is not int or not 1 <= expected_price <= MAX_GOLD:
        raise MarketError("invalid price")
    payload = {"listing":str(listing),"price":expected_price}
    with conn.transaction(), conn.cursor() as cur:
        replay = _begin(cur,actor,key,"buy",payload)
        if replay is not None:
            return replay
        cur.execute("SELECT item_id,seller_id,price,state FROM listings WHERE id=%s FOR UPDATE",(listing,))
        row = cur.fetchone()
        if not row:
            raise MarketError("listing missing")
        item,seller,price,state = row
        if state != "open" or seller == actor or price != expected_price:
            raise MarketError("listing unavailable")
        cur.execute("SELECT id,gold FROM accounts WHERE id IN (%s,%s) ORDER BY id FOR UPDATE",(actor,seller))
        balances = dict(cur.fetchall())
        fee = price * 3 // 100
        if balances.get(actor,0) < price or balances[seller] + price - fee > MAX_GOLD:
            raise MarketError("balance limit")
        cur.execute("UPDATE items SET owner_id=%s,custody='inventory' WHERE id=%s AND owner_id=%s AND custody='escrow' RETURNING id",(actor,item,seller))
        if not cur.fetchone():
            raise MarketError("escrow mismatch")
        for account,delta in ((actor,-price),(seller,price-fee)):
            cur.execute("UPDATE accounts SET gold=gold+%s WHERE id=%s",(delta,account))
            cur.execute("INSERT INTO ledger(actor,request_id,account_id,gold_delta,item_id,event) VALUES(%s,%s,%s,%s,%s,'market_sale')",(actor,key,account,delta,item))
        cur.execute("UPDATE listings SET state='sold',buyer_id=%s WHERE id=%s",(actor,listing))
        return _finish(cur,actor,key,{"item":str(item),"price":price,"fee":fee})

def cancel(conn, actor, key, listing):
    with conn.transaction(), conn.cursor() as cur:
        replay = _begin(cur,actor,key,"cancel",{"listing":str(listing)})
        if replay is not None:
            return replay
        cur.execute("SELECT item_id FROM listings WHERE id=%s AND seller_id=%s AND state='open' FOR UPDATE",(listing,actor))
        row = cur.fetchone()
        if not row:
            raise MarketError("listing unavailable")
        cur.execute("UPDATE items SET custody='inventory' WHERE id=%s AND owner_id=%s AND custody='escrow' RETURNING id",(row[0],actor))
        if not cur.fetchone():
            raise MarketError("escrow mismatch")
        cur.execute("UPDATE listings SET state='cancelled' WHERE id=%s",(listing,))
        return _finish(cur,actor,key,{"cancelled":True})
