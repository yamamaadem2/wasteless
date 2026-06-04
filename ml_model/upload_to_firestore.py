#!/usr/bin/env python3
"""
Upload Synthetic Sales Data to Firestore

This script uploads the synthetic sales logs (Crumb and Donut Factory)
from CSV to Firestore so ML predictions can be generated for each business.

Uploads data for:
- Crumb: Cookie bakery with 8 cookie flavors
- Donut Factory: 3 cookie flavors (Classic, Double Chocolate, Peanut Butter)

Usage:
    python3 upload_to_firestore.py
"""

import os
import sys
import pandas as pd
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo
import firebase_admin
from firebase_admin import credentials, firestore

_script_dir = os.path.dirname(os.path.abspath(__file__))
if _script_dir not in sys.path:
    sys.path.insert(0, _script_dir)

from generate_synthetic_dataset import BUSINESSES, synthetic_item_id

# Set up service account
project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
service_account_key = os.path.join(project_root, 'service-account-key.json')

if os.path.exists(service_account_key):
    os.environ['GOOGLE_APPLICATION_CREDENTIALS'] = service_account_key
    print(f"✅ Using service account: {service_account_key}")
else:
    print(f"❌ Service account key not found: {service_account_key}")
    sys.exit(1)

# Initialize Firebase
if not firebase_admin._apps:
    cred = credentials.Certificate(service_account_key)
    firebase_admin.initialize_app(cred)
    print("✅ Firebase initialized")

db = firestore.client()


def today_amman_ymd():
    return datetime.now(ZoneInfo("Asia/Amman")).date().isoformat()


def upload_surplus_items():
    """
    Upsert surplus_items with document id == synthetic sales_logs itemId
    ({businessId}_{name_slug}) so orders, aggregation, and ML use one key space.
    """
    date_str = today_amman_ymd()
    expiry = datetime.now(timezone.utc) + timedelta(days=1)
    # Firestore accepts timezone-aware datetime for Timestamp fields
    expiry_ts = expiry

    batch = db.batch()
    n = 0
    total = sum(len(b["items"]) for b in BUSINESSES)

    for business in BUSINESSES:
        bid = business["id"]
        for item in business["items"]:
            item_id = synthetic_item_id(bid, item["name"])
            sold_qty = int(item["base_demand"])
            waste = float(item["waste_rate"])
            produced_qty = max(
                sold_qty + 1,
                int(round(sold_qty / max(0.01, 1.0 - waste))),
            )
            surplus_qty = produced_qty - sold_qty
            discount_pct = int(round(waste * 100))
            discount_pct = max(15, min(55, discount_pct))

            data = {
                "businessId": bid,
                "businessName": business["name"],
                "businessType": business["type"],
                "businessArea": business["area"],
                "name": item["name"],
                "producedQuantity": produced_qty,
                "soldQuantity": sold_qty,
                "originalPrice": float(item["price"]),
                "discountPercentage": discount_pct,
                "expiryDate": expiry_ts,
                "listingType": "sale",
                "status": "available",
                "quantityAvailable": surplus_qty,
                "autoDonatePending": False,
                "reservedForApp": True,
                "dateString": date_str,
                "createdAt": firestore.SERVER_TIMESTAMP,
                "updatedAt": firestore.SERVER_TIMESTAMP,
            }

            ref = db.collection("surplus_items").document(item_id)
            batch.set(ref, data, merge=True)
            n += 1

            if n % 400 == 0:
                batch.commit()
                batch = db.batch()

    if n % 400 != 0:
        batch.commit()

    print(f"\n✅ Upserted {total} surplus_items (doc id = sales_logs itemId)")
    print(f"   dateString (Amman today): {date_str}")
    return total


def upload_sales_logs():
    """Upload sales logs from CSV to Firestore"""
    
    csv_path = 'data/synthetic_sales_logs.csv'
    
    if not os.path.exists(csv_path):
        print(f"❌ Error: {csv_path} not found")
        print("Run: python3 generate_synthetic_dataset.py first")
        sys.exit(1)
    
    print(f"\n📂 Loading data from {csv_path}...")
    df = pd.read_csv(csv_path)
    print(f"✅ Loaded {len(df)} records")
    
    # Show businesses being uploaded
    businesses = df.groupby('businessId')['businessName'].first()
    print(f"\n🏪 Businesses to upload:")
    for bus_id, bus_name in businesses.items():
        item_count = df[df['businessId'] == bus_id]['itemName'].nunique()
        record_count = len(df[df['businessId'] == bus_id])
        print(f"   • {bus_name} ({bus_id})")
        print(f"     - {item_count} items, {record_count} records")
    
    print("\n🔄 Uploading to Firestore...")
    print("   This may take a few minutes...")
    
    batch = db.batch()
    batch_count = 0
    total_uploaded = 0
    
    for idx, row in df.iterrows():
        # Create document
        doc_ref = db.collection('sales_logs').document()
        
        # Convert row to dict with all fields
        data = {
            'businessId': str(row['businessId']),
            'businessName': str(row['businessName']),
            'businessType': str(row['businessType']),
            'businessArea': str(row['businessArea']),
            'itemId': str(row['itemId']),
            'itemName': str(row['itemName']),
            'date': str(row['date']),
            'dayOfWeek': int(row['dayOfWeek']),
            'weekNumber': int(row['weekNumber']),
            'month': int(row['month']),
            'year': int(row['year']),
            'naturalDemand': int(row['naturalDemand']),
            'producedQuantity': int(row['producedQuantity']),
            'overProduced': int(row['overProduced']),
            'clearedViaApp': int(row['clearedViaApp']),
            'clearedViaDonation': int(row['clearedViaDonation']),
            'trulyWasted': int(row['trulyWasted']),
            'soldOut': bool(row['soldOut']),
            'discountPercentage': float(row['discountPercentage']),
            'listingType': str(row['listingType']),
            'isSpecialDay': bool(row['isSpecialDay']),
            'createdAt': firestore.SERVER_TIMESTAMP,
        }
        
        # Add optional fields
        if pd.notna(row.get('specialDayId')):
            data['specialDayId'] = str(row['specialDayId'])
        if pd.notna(row.get('specialDayName')):
            data['specialDayName'] = str(row['specialDayName'])
        
        batch.set(doc_ref, data)
        batch_count += 1
        
        # Firestore batch limit is 500 operations
        if batch_count >= 400:
            batch.commit()
            total_uploaded += batch_count
            print(f"   📤 Uploaded {total_uploaded}/{len(df)} records...")
            batch = db.batch()
            batch_count = 0
    
    # Commit remaining
    if batch_count > 0:
        batch.commit()
        total_uploaded += batch_count
    
    print(f"\n✅ Successfully uploaded {total_uploaded} records to Firestore!")
    print(f"   Collection: sales_logs")
    
    # Show summary per business
    print(f"\n📊 Summary by Business:")
    for bus_id, bus_name in businesses.items():
        business_data = df[df['businessId'] == bus_id]
        print(f"\n   🏪 {bus_name}:")
        print(f"      Items: {business_data['itemName'].nunique()}")
        print(f"      Date range: {business_data['date'].min()} to {business_data['date'].max()}")
        print(f"      Total demand: {business_data['naturalDemand'].sum():,} units")
        print(f"      Total produced: {business_data['producedQuantity'].sum():,} units")
        print(f"      Total wasted: {business_data['trulyWasted'].sum():,} units")
        waste_rate = (business_data['trulyWasted'].sum() / business_data['producedQuantity'].sum()) * 100
        print(f"      Waste rate: {waste_rate:.1f}%")
    
    return total_uploaded

if __name__ == '__main__':
    print("\n" + "="*60)
    print("📤 UPLOAD SALES LOGS TO FIRESTORE")
    print("="*60)
    
    try:
        uploaded = upload_sales_logs()
        upload_surplus_items()

        if uploaded > 0:
            print("\n✅ Upload complete!")
            print("\n💡 Next step: Generate predictions")
            print("   Run: python3 predict_to_firestore.py")
        
    except Exception as e:
        print(f"\n❌ Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
