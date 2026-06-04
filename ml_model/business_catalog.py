"""Shared test-business SKUs for synthetic data, Kaggle bootstrap, and CSV patches."""
from __future__ import annotations

# Firebase Auth UIDs — must match lib/providers/business_provider.dart legacy map:
#   crumb_bakery_001 → CRUMB, donut_factory_001 → DONUT_FACTORY
CRUMB_BUSINESS_ID = "6U1ObXRBzkVN7QdotPFtzFr6t3s2"
CRUMB_LEGACY_BUSINESS_ID = "crumb_bakery_001"

DONUT_FACTORY_BUSINESS_ID = "0b0tEOKHiLflyEXk1eLFgpPwj2q1"
DONUT_FACTORY_LEGACY_BUSINESS_ID = "donut_factory_001"

# Live business account (Firestore businesses/{uid} → businessName "Crumble")
CRUMBLE_BUSINESS_ID = "uWmuBXe5AXZSbNKg52uTPAPfuX72"

# Matches Firestore surplus_items for Crumb (cookie bakery only).
CRUMB_COOKIE_ITEMS: list[dict] = [
    {"name": "Chocolate Chip Cookie", "base_demand": 60, "price": 1.2, "waste_rate": 0.12},
    {"name": "Oatmeal Raisin Cookie", "base_demand": 35, "price": 1.0, "waste_rate": 0.15},
    {"name": "Double Chocolate Cookie", "base_demand": 55, "price": 1.5, "waste_rate": 0.14},
    {"name": "Peanut Butter Cookie", "base_demand": 40, "price": 1.3, "waste_rate": 0.13},
    {"name": "Sugar Cookie", "base_demand": 45, "price": 1.0, "waste_rate": 0.10},
    {"name": "Snickerdoodle Cookie", "base_demand": 30, "price": 1.2, "waste_rate": 0.16},
    {"name": "White Chocolate Macadamia Cookie", "base_demand": 25, "price": 1.8, "waste_rate": 0.18},
    {"name": "Red Velvet Cookie", "base_demand": 28, "price": 1.6, "waste_rate": 0.17},
]

CRUMB_COOKIE_NAMES: tuple[str, ...] = tuple(i["name"] for i in CRUMB_COOKIE_ITEMS)

# Firestore / sales_logs item names for Donut Factory demo account
DONUT_FACTORY_COOKIE_ITEMS: list[dict] = [
    {"name": "Classic Cookie", "base_demand": 60, "price": 1.2, "waste_rate": 0.12},
    {"name": "Double Chocolate Cookie", "base_demand": 55, "price": 1.5, "waste_rate": 0.14},
    {"name": "Peanut Butter Cookie", "base_demand": 40, "price": 1.3, "waste_rate": 0.13},
]

DONUT_FACTORY_COOKIE_NAMES: tuple[str, ...] = tuple(i["name"] for i in DONUT_FACTORY_COOKIE_ITEMS)

# Defaults for synthetic sales_logs when Firestore has no base_demand (names must match catalog).
CRUMBLE_MENU_ITEMS: list[dict] = [
    {"name": "Cinnamon Cookie", "base_demand": 38, "price": 3.0, "waste_rate": 0.13},
    {"name": "Raspberry Cookie", "base_demand": 32, "price": 2.5, "waste_rate": 0.14},
    {"name": "Date Cookie", "base_demand": 28, "price": 4.0, "waste_rate": 0.12},
    {"name": "Sugar Cookie", "base_demand": 48, "price": 2.0, "waste_rate": 0.11},
]

CRUMBLE_MENU_NAMES: tuple[str, ...] = tuple(i["name"] for i in CRUMBLE_MENU_ITEMS)


def series_id_for(business_id: str, item_name: str) -> str:
    return f"{business_id}__{str(item_name or '').lower()}"


def item_id_for(business_id: str, item_name: str) -> str:
    slug = str(item_name or "").lower().replace(" ", "_")
    return f"{business_id}_{slug}"


def is_cookie_item_name(item_name: str) -> bool:
    """True for Crumb SKUs; excludes donuts and other non-cookie bakery labels."""
    key = str(item_name or "").strip().lower()
    if not key:
        return False
    if "donut" in key or "doughnut" in key:
        return False
    if any(
        x in key
        for x in (
            "croissant",
            "baguette",
            "muffin",
            "danish",
            "manakish",
            "pizza",
            "shawarma",
        )
    ):
        return False
    return "cookie" in key or key.endswith(" biscuit")


def map_legacy_item_to_cookie(item_name: str) -> str:
    """
    Map legacy donut / Kaggle bakery labels to one of three cookie SKUs.
    Stable per original name so re-runs are deterministic.
    """
    key = str(item_name or "").strip().upper()
    if not key:
        return DONUT_FACTORY_COOKIE_NAMES[0]

    if key == "COOKIE" or "BISCUIT" in key:
        return "Classic Cookie"
    if "CHOCOL" in key or "CACAO" in key or "CHOCOLATE" in key:
        return "Double Chocolate Cookie"
    if "PEANUT" in key or "NOISETTE" in key or "AMANDE" in key or "MACADAMIA" in key:
        return "Peanut Butter Cookie"
    if "DONUT" in key or "GLAZED" in key or "BAGUETTE" in key or "CROISSANT" in key:
        return "Classic Cookie"
    if "SUGAR" in key or "CINNAMON" in key or "MAPLE" in key:
        return "Peanut Butter Cookie"

    idx = sum(ord(c) for c in key) % len(DONUT_FACTORY_COOKIE_NAMES)
    return DONUT_FACTORY_COOKIE_NAMES[idx]
