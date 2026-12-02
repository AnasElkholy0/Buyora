#!/usr/bin/env python3
"""Import DummyJSON products and categories into Supabase using its REST API."""

from __future__ import annotations

import json
import os
import sys
import time
import base64
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

PRODUCTS_URL = "https://dummyjson.com/products"
CATEGORIES_URL = "https://dummyjson.com/products/categories"
PAGE_SIZE = 30
MAX_ATTEMPTS = 4


def key_kind(key: str) -> str:
    if key.startswith("sb_secret_"):
        return "secret"
    if key.startswith("sb_publishable_"):
        return "publishable"
    parts = key.split(".")
    if len(parts) == 3:
        try:
            payload = parts[1] + "=" * (-len(parts[1]) % 4)
            role = json.loads(base64.urlsafe_b64decode(payload)).get("role")
            if role == "service_role":
                return "service_role"
            if role == "anon":
                return "anon"
        except (ValueError, json.JSONDecodeError):
            pass
    return "unknown"


def fetch_json(url: str):
    last_error = None
    for attempt in range(MAX_ATTEMPTS):
        request = Request(url, headers={"User-Agent": "Buyora-Dataset-Importer/1.0"})
        try:
            with urlopen(request, timeout=90) as response:
                return json.loads(response.read().decode("utf-8"))
        except (HTTPError, URLError, TimeoutError, json.JSONDecodeError) as error:
            last_error = error
            if attempt + 1 < MAX_ATTEMPTS:
                time.sleep(2 ** attempt)
    raise last_error


def fetch_all_products() -> list[dict]:
    products: list[dict] = []
    total = None
    while total is None or len(products) < total:
        page = fetch_json(f"{PRODUCTS_URL}?{urlencode({'limit': PAGE_SIZE, 'skip': len(products)})}")
        if not isinstance(page, dict) or not isinstance(page.get("products"), list):
            raise ValueError("DummyJSON returned an unexpected products response.")
        batch = page["products"]
        total = page.get("total")
        if not batch:
            break
        products.extend(batch)
        print(f"Downloaded {len(products)} of {total or '?'} products...")
    if isinstance(total, int) and len(products) != total:
        raise ValueError(f"Dataset incomplete: received {len(products)} of {total} products.")
    return products


def rest_request(url: str, key: str, payload: list[dict]) -> None:
    body = json.dumps(payload).encode("utf-8")
    headers = {
        "apikey": key,
        "Content-Type": "application/json",
        "Prefer": "resolution=merge-duplicates,return=minimal",
    }
    # New sb_secret keys are API keys, not JWTs. Legacy service_role keys are
    # JWTs and must also be the Authorization bearer token to select that role.
    if not key.startswith("sb_secret_"):
        headers["Authorization"] = f"Bearer {key}"
    request = Request(
        url,
        data=body,
        method="POST",
        headers=headers,
    )
    with urlopen(request, timeout=60) as response:
        response.read()


def slug_name(value: object) -> tuple[str, str]:
    if isinstance(value, dict):
        slug = str(value.get("slug") or value.get("name") or "uncategorized")
        name = str(value.get("name") or slug.replace("-", " ").title())
    else:
        slug = str(value or "uncategorized")
        name = slug.replace("-", " ").title()
    return slug.strip().lower().replace(" ", "-"), name.strip()


def main() -> int:
    base_url = os.environ.get("SUPABASE_URL", "").rstrip("/")
    key = os.environ.get("SUPABASE_SECRET_KEY") or os.environ.get(
        "SUPABASE_SERVICE_ROLE_KEY", ""
    )
    if not base_url or not key:
        print(
            "Set SUPABASE_URL and either SUPABASE_SECRET_KEY or SUPABASE_SERVICE_ROLE_KEY first.",
            file=sys.stderr,
        )
        return 2
    kind = key_kind(key)
    if kind not in ("secret", "service_role"):
        print(
            "Wrong import key type. Use a Supabase Secret key (sb_secret_...) "
            "or legacy service_role JWT from Project Settings > API Keys. "
            f"The selected key is {kind}; publishable/anon keys cannot bypass table RLS.",
            file=sys.stderr,
        )
        return 2

    try:
        products = fetch_all_products()
        raw_categories = fetch_json(CATEGORIES_URL)
    except (HTTPError, URLError, TimeoutError, json.JSONDecodeError, ValueError) as error:
        print(f"Could not load DummyJSON: {error}", file=sys.stderr)
        return 1

    if not isinstance(raw_categories, list):
        print("DummyJSON returned an unexpected categories response.", file=sys.stderr)
        return 1

    categories: dict[str, dict] = {}
    for value in raw_categories:
        slug, name = slug_name(value)
        categories[slug] = {"slug": slug, "name": name}
    for product in products:
        slug, name = slug_name(product.get("category"))
        categories.setdefault(slug, {"slug": slug, "name": name})

    try:
        endpoint = f"{base_url}/rest/v1"
        rest_request(f"{endpoint}/categories?on_conflict=slug", key, list(categories.values()))
        rows = []
        for item in products:
            if not isinstance(item, dict) or item.get("id") is None:
                print("Dataset contains a product without a stable ID.", file=sys.stderr)
                return 1
            slug, _ = slug_name(item.get("category"))
            rows.append({
                "source_id": str(item["id"]),
                "title": str(item.get("title") or ""),
                "description": str(item.get("description") or ""),
                "price": float(item.get("price") or 0),
                "discount_percentage": float(item.get("discountPercentage") or 0),
                "category": slug,
                "brand": str(item.get("brand") or ""),
                "thumbnail": str(item.get("thumbnail") or ""),
                "images": [str(image) for image in (item.get("images") or []) if image],
                "rating": float(item.get("rating") or 0),
                "stock": int(item.get("stock") or 0),
            })
        for start in range(0, len(rows), 250):
            rest_request(
                f"{endpoint}/products?on_conflict=source_id",
                key,
                rows[start : start + 250],
            )
    except (HTTPError, URLError, TimeoutError, json.JSONDecodeError, ValueError) as error:
        detail = error.read().decode("utf-8", "replace") if isinstance(error, HTTPError) else str(error)
        print(f"Supabase import failed: {detail}", file=sys.stderr)
        return 1

    print(f"Imported {len(rows)} products and {len(categories)} categories.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
