"""
Synthetic Dataset Generator for WasteWise ML Training

This script generates realistic synthetic data with BOTH produced and sold quantities
for immediate ML training without waiting for real data collection.

Features:
- 2 businesses:
  * Crumb - Cookie bakery with 8 different cookie flavors
  * Donut Factory - Cookie shop (3 flavors) for demo account 0b0tEOKHiLflyEXk1eLFgpPwj2q1
- 11 total food items
- 90 days of historical data
- Realistic production/sales patterns
- Proper waste rates (10-22%)
- Weekend/weekday variations
- Special events (Ramadan, holidays)
- Seasonal trends

Usage:
    python generate_synthetic_dataset.py

Output:
    data/synthetic_sales_logs.csv - Ready for ML training
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import random
import os

from business_catalog import (
    CRUMB_BUSINESS_ID,
    CRUMB_COOKIE_ITEMS,
    DONUT_FACTORY_BUSINESS_ID,
    DONUT_FACTORY_COOKIE_ITEMS,
    item_id_for,
)

# Set random seed for reproducibility
np.random.seed(42)
random.seed(42)

# ============================================================================
# BUSINESS CONFIGURATIONS
# ============================================================================

BUSINESSES = [
    {
        # Matches Firestore surplus_items / sales_logs for Crumb (cookies only).
        'id': CRUMB_BUSINESS_ID,
        'name': 'Crumb',
        'type': 'bakery',
        'area': 'Downtown Amman',
        'base_customers': 150,
        'items': CRUMB_COOKIE_ITEMS,
    },
    {
        # Matches Firestore `sales_logs` + Kaggle bootstrap for this Auth UID.
        'id': DONUT_FACTORY_BUSINESS_ID,
        'name': 'Donut Factory',
        'type': 'bakery',
        'area': 'Abdali',
        'base_customers': 130,
        'items': DONUT_FACTORY_COOKIE_ITEMS,
    }
]


def synthetic_item_id(business_id: str, item_name: str) -> str:
    """Stable surplus / sales_log item key: matches CSV column `itemId`."""
    return item_id_for(business_id, item_name)


# ============================================================================
# SPECIAL DAYS CONFIGURATION
# ============================================================================

def get_special_days(year=2026):
    """Define special days that affect demand"""
    return [
        # Ramadan 2026 (approximate - Feb 18 to Mar 19)
        {'start': datetime(year, 2, 18), 'end': datetime(year, 3, 19), 
         'name': 'Ramadan', 'demand_multiplier': 1.4},
        
        # Eid al-Fitr (Mar 20-22)
        {'start': datetime(year, 3, 20), 'end': datetime(year, 3, 22),
         'name': 'Eid al-Fitr', 'demand_multiplier': 1.6},
        
        # Christmas/New Year period
        {'start': datetime(year, 12, 24), 'end': datetime(year, 12, 26),
         'name': 'Christmas', 'demand_multiplier': 1.3},
    ]

# ============================================================================
# DEMAND PATTERN GENERATORS
# ============================================================================

def get_day_of_week_multiplier(date):
    """Weekend has higher demand"""
    day = date.weekday()  # 0=Monday, 6=Sunday
    
    if day == 4:  # Friday
        return 1.35
    elif day == 5:  # Saturday
        return 1.40
    elif day == 6:  # Sunday
        return 1.20
    elif day in [0, 1]:  # Monday, Tuesday
        return 0.90
    else:  # Wednesday, Thursday
        return 1.00

def get_seasonal_multiplier(date):
    """Seasonal variations throughout the year"""
    month = date.month
    
    # Summer months have higher tourism/demand
    if month in [6, 7, 8]:  # Summer
        return 1.15
    elif month in [12, 1]:  # Winter holidays
        return 1.10
    elif month in [3, 4]:  # Spring
        return 1.05
    else:
        return 1.00

def get_special_day_info(date, special_days):
    """Check if date is a special day"""
    for special in special_days:
        if special['start'] <= date <= special['end']:
            return True, special['name'], special['demand_multiplier']
    return False, None, 1.0

def generate_demand(base_demand, date, special_days):
    """Generate realistic daily demand with all factors"""
    
    # Base demand
    demand = base_demand
    
    # Apply multipliers
    demand *= get_day_of_week_multiplier(date)
    demand *= get_seasonal_multiplier(date)
    
    # Special days
    is_special, special_name, special_mult = get_special_day_info(date, special_days)
    demand *= special_mult
    
    # Add random noise (±15%)
    noise = np.random.uniform(0.85, 1.15)
    demand *= noise
    
    # Round to integer
    demand = max(1, int(round(demand)))
    
    return demand, is_special, special_name

def generate_production(sold_quantity, waste_rate):
    """
    Generate produced quantity based on sold quantity and waste rate
    
    Business logic: Businesses tend to overproduce to avoid stockouts
    produced = sold / (1 - waste_rate) + some variance
    """
    # Calculate base production
    base_production = sold_quantity / (1 - waste_rate)
    
    # Add variance (businesses aren't perfect at forecasting)
    variance = np.random.uniform(-0.05, 0.10)  # -5% to +10% variance
    produced = base_production * (1 + variance)
    
    # Ensure produced >= sold (can't sell more than you make)
    produced = max(sold_quantity, int(round(produced)))
    
    return produced

# ============================================================================
# DATASET GENERATION
# ============================================================================

def generate_dataset(start_date, num_days=90):
    """Generate complete synthetic dataset"""
    
    print("🏭 Starting synthetic dataset generation...")
    print(f"📅 Date range: {start_date.strftime('%Y-%m-%d')} to {(start_date + timedelta(days=num_days-1)).strftime('%Y-%m-%d')}")
    print(f"🏪 Businesses: {len(BUSINESSES)}")
    print(f"📦 Total items: {sum(len(b['items']) for b in BUSINESSES)}")
    print()
    
    special_days = get_special_days(start_date.year)
    records = []
    
    # Generate data for each business, item, and day
    for business in BUSINESSES:
        print(f"🏪 Generating data for: {business['name']}")
        
        for item in business['items']:
            item_id = synthetic_item_id(business['id'], item['name'])
            
            for day_offset in range(num_days):
                current_date = start_date + timedelta(days=day_offset)
                
                # Generate natural demand (sold quantity)
                sold_qty, is_special, special_name = generate_demand(
                    item['base_demand'], 
                    current_date, 
                    special_days
                )
                
                # Generate produced quantity (includes waste)
                produced_qty = generate_production(sold_qty, item['waste_rate'])
                
                # Calculate derived metrics
                over_produced = produced_qty - sold_qty
                
                # Simulate app clearance (10-30% of overproduced gets sold via app)
                cleared_via_app = int(over_produced * np.random.uniform(0.10, 0.30))
                
                # Simulate donations (5-15% of remaining surplus)
                remaining_after_app = over_produced - cleared_via_app
                cleared_via_donation = int(remaining_after_app * np.random.uniform(0.05, 0.15))
                
                # Truly wasted
                truly_wasted = over_produced - cleared_via_app - cleared_via_donation
                
                # Sold out if produced exactly what was demanded or less
                sold_out = produced_qty <= sold_qty
                
                # Discount percentage (higher for older items, higher waste)
                discount_pct = int(np.random.uniform(20, 50)) if over_produced > 0 else 0
                
                # Date features
                day_of_week = current_date.weekday()  # 0=Monday
                week_number = current_date.isocalendar()[1]
                month = current_date.month
                year = current_date.year
                
                # Create record
                record = {
                    'businessId': business['id'],
                    'businessName': business['name'],
                    'businessType': business['type'],
                    'businessArea': business['area'],
                    'itemId': item_id,
                    'itemName': item['name'],
                    'date': current_date.strftime('%Y-%m-%d'),
                    'dayOfWeek': day_of_week,
                    'weekNumber': week_number,
                    'month': month,
                    'year': year,
                    'producedQuantity': produced_qty,
                    'naturalDemand': sold_qty,  # This is the ML target
                    'overProduced': over_produced,
                    'clearedViaApp': cleared_via_app,
                    'clearedViaDonation': cleared_via_donation,
                    'trulyWasted': truly_wasted,
                    'soldOut': sold_out,
                    'discountPercentage': discount_pct,
                    'listingType': 'sale',
                    'isSpecialDay': is_special,
                    'specialDayId': None,
                    'specialDayName': special_name if is_special else None,
                    'createdAt': current_date.isoformat(),
                    'updatedAt': current_date.isoformat()
                }
                
                records.append(record)
        
        print(f"   ✅ Generated {len(business['items']) * num_days} records")
    
    df = pd.DataFrame(records)
    
    print("\n" + "="*70)
    print("📊 DATASET SUMMARY")
    print("="*70)
    print(f"Total records: {len(df):,}")
    print(f"Businesses: {df['businessId'].nunique()}")
    print(f"Items: {df['itemId'].nunique()}")
    print(f"Date range: {df['date'].min()} to {df['date'].max()}")
    print(f"Days: {df['date'].nunique()}")
    print()
    print(f"📦 Production Statistics:")
    print(f"   Total produced: {df['producedQuantity'].sum():,} units")
    print(f"   Total sold (natural demand): {df['naturalDemand'].sum():,} units")
    print(f"   Total overproduced: {df['overProduced'].sum():,} units")
    print(f"   Cleared via app: {df['clearedViaApp'].sum():,} units")
    print(f"   Donated: {df['clearedViaDonation'].sum():,} units")
    print(f"   Truly wasted: {df['trulyWasted'].sum():,} units")
    print()
    print(f"📈 Waste Statistics:")
    total_waste_rate = (df['trulyWasted'].sum() / df['producedQuantity'].sum()) * 100
    print(f"   Overall waste rate: {total_waste_rate:.1f}%")
    print(f"   Average daily production: {df['producedQuantity'].mean():.1f} units/item")
    print(f"   Average daily sales: {df['naturalDemand'].mean():.1f} units/item")
    print()
    print(f"🎯 Special Days:")
    special_days_count = df[df['isSpecialDay'] == True].shape[0]
    print(f"   Records on special days: {special_days_count:,}")
    if special_days_count > 0:
        print(f"   Special events: {', '.join(df[df['isSpecialDay'] == True]['specialDayName'].dropna().unique())}")
    print("="*70)
    
    return df

def save_dataset(df, filename='synthetic_sales_logs.csv'):
    """Save dataset to CSV"""
    
    # Ensure data directory exists
    os.makedirs('data', exist_ok=True)
    
    filepath = os.path.join('data', filename)
    df.to_csv(filepath, index=False)
    
    print(f"\n✅ Dataset saved to: {filepath}")
    print(f"📁 File size: {os.path.getsize(filepath) / 1024:.1f} KB")
    print("\n🚀 Ready for ML training!")
    print("\nNext steps:")
    print("   1. Run: python train_model.py")
    print("   2. Or replace your existing training data with this synthetic data")

# ============================================================================
# MAIN EXECUTION
# ============================================================================

if __name__ == "__main__":
    # Generate 90 days of data ending today
    end_date = datetime.now()
    start_date = end_date - timedelta(days=89)  # 90 days including today
    
    # Generate dataset
    df = generate_dataset(start_date, num_days=90)
    
    # Save to CSV
    save_dataset(df)
    
    print("\n" + "="*70)
    print("✨ SYNTHETIC DATASET GENERATION COMPLETE!")
    print("="*70)
