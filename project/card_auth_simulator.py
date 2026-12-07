# ---------------------------------------------------------------------------
# Card authorisation event simulator
# Sends live card authorisation events to a Fabric Eventstream (custom endpoint).
#
# Where to run : a Fabric notebook (Python or PySpark)
# Install      : %pip install azure-eventhub
# Setup        : Eventstream > Add source > Custom endpoint > Event Hub tab >
#                copy "Connection string-primary key" and paste it below.
# ---------------------------------------------------------------------------
import json, random, time, uuid
from datetime import datetime, timezone
from azure.eventhub import EventHubProducerClient, EventData

CONNECTION_STRING = "<paste the Event Hub connection string from the Eventstream custom endpoint>"
EVENTS_PER_SECOND = 10        # normal traffic rate
RUN_MINUTES       = 10        # how long the simulator runs
SUSPICIOUS_RATE   = 0.02      # share of suspicious patterns

CARD_IDS     = range(1, 25001)    # card_id values in core.cards
MERCHANT_IDS = range(1, 3001)     # merchant_id values in core.merchants
FOREIGN = [("US", "USD"), ("GB", "GBP"), ("SG", "SGD"), ("HK", "HKD"), ("TH", "THB"),
           ("FR", "EUR"), ("JP", "JPY"), ("AU", "AUD")]
RESPONSES = [("00", "Approved", 0.93), ("05", "Do not honour", 0.03),
             ("51", "Insufficient funds", 0.03), ("54", "Expired card", 0.01)]

def now():
    return datetime.now(timezone.utc).isoformat(timespec="milliseconds")

def response():
    r, acc = random.random(), 0
    for code, desc, p in RESPONSES:
        acc += p
        if r <= acc:
            return code, desc
    return "00", "Approved"

def event(card_id=None, country=None, currency=None, amount=None, channel=None):
    if country is None:
        country, currency = ("IN", "INR") if random.random() < 0.95 else random.choice(FOREIGN)
    code, desc = response()
    return {
        "auth_id": str(uuid.uuid4()),
        "event_ts": now(),
        "card_id": card_id or random.choice(CARD_IDS),
        "merchant_id": random.choice(MERCHANT_IDS),
        "merchant_country": country,
        "currency": currency,
        "amount": amount or round(random.lognormvariate(7.0, 1.1), 2),
        "channel": channel or random.choices(["POS", "ECOM", "ATM"], [0.55, 0.35, 0.10])[0],
        "entry_mode": random.choice(["CHIP", "CONTACTLESS", "ONLINE", "SWIPE"]),
        "response_code": code,
        "response_desc": desc,
    }

def suspicious_pattern():
    """Returns a list of events that should trigger fraud rules."""
    card = random.choice(CARD_IDS)
    kind = random.choice(["multi_country", "high_amount", "rapid_fire"])
    if kind == "multi_country":       # same card, several countries within seconds
        return [event(card, c, cur, channel="ECOM") for c, cur in random.sample(FOREIGN, 3)]
    if kind == "high_amount":         # unusually large amount
        return [event(card, amount=round(random.uniform(200000, 900000), 2))]
    return [event(card, "IN", "INR", round(random.uniform(1000, 9999), 2), "ECOM") for _ in range(6)]

producer = EventHubProducerClient.from_connection_string(CONNECTION_STRING)
end_time = time.time() + RUN_MINUTES * 60
sent = 0
with producer:
    while time.time() < end_time:
        batch = producer.create_batch()
        events = [event() for _ in range(EVENTS_PER_SECOND)]
        if random.random() < SUSPICIOUS_RATE * EVENTS_PER_SECOND:
            events += suspicious_pattern()
        for e in events:
            batch.add(EventData(json.dumps(e)))
        producer.send_batch(batch)
        sent += len(events)
        if sent % 500 < len(events):
            print(f"{now()}  events sent: {sent}")
        time.sleep(1)
print(f"Finished. Total events sent: {sent}")
