"""Attribute observed Act outcomes using ZoneRun and Buddies receipts.

Score stays signed. A positive award count can coincide with a net penalty.
The meter delta includes any stored charge actually released in this Act.
Virtual Rings are separate from physical pickups and the reroll bank.

An absent entry means no payout measured here. Physics changes, slot grants,
starting stock, a primed effect, progress toward growth and unused overflow
cannot be valued from these receipts. The raw counters remain on the Act.
"""


def effects(act):
    """Return nonzero observations by equipped Buddy, excluding run totals."""
    counts = act["counters"]
    result = {}
    for buddy in act["build"]:
        values = {
            "points": act["contributions"].get(buddy, 0),
            "awards": act["bonuses"].get(buddy, 0),
            "charge": counts.get("charge:" + buddy, 0),
            "virtual_rings": counts.get("virtual_rings:" + buddy, 0),
            "rescues": act["rescues"].get(buddy, 0),
        }
        # Only these named counters are direct non-score benefits. Others
        # can count intermediate inputs such as individual bumper contacts.
        if buddy == "jade_wisp":
            values["refunds"] = act["refunds"]
        elif buddy == "hero_chao":
            values["earned_balls"] = counts.get(buddy, 0)
        elif buddy in ("cyan_wisp", "pink_wisp", "sage_blue"):
            values["extensions"] = counts.get(buddy, 0)
        paid = {metric: value for metric, value in values.items() if value}
        if paid:
            result[buddy] = paid
    return result
