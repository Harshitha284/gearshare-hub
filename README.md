# GearShare (v0.1 Interactive Prototype)

Hyperlocal peer-to-peer rental and resale marketplace for Bengaluru, built with **Flutter**.

- **Live Web Demo:** https://gearshare-demo.harshithasuresh284.workers.dev
- **Repository:** https://github.com/Harshitha284/gearshare-hub

## Current Status
This is a **v0.1 clickable prototype** designed to validate UX, trust rules, and unit economics before wiring up the production backend. All listings, authentication, and payment steps are currently mocked client-side in lib/data/seed_data.dart.

## Key Features Implemented
- **Bengaluru Categories & Area Filters:** Includes Bharatanatyam temple jewelry, cameras, camping gear, furniture, and empty-area fallbacks (e.g., Brookefield).
- **Sell Only Policy for Laptops & PCs:** Listings under Laptops & PCs lock to outright sale (FOR SALE) to avoid rental data-privacy risks.
- **Owner-Set Pricing & Fee Split:** Live reasonableness warnings on user-entered prices, ₹12 platform fee split, and ₹0 upfront UPI Mandate deposit flow.
- **Trust & Play Store Readiness:** Gated residential address unlock, 4-photo handover checklist, legal policy screens, account deletion flow, and a Preview Mode toggle for sample listings.

## Planned Next Steps
1. **Backend & Security:** Connect Supabase (Auth, Postgres, Storage) with Row-Level Security (RLS) and server-side price/fee validation.
2. **Payments:** Integrate Razorpay UPI Mandate and server-side webhook verification.
3. **Android Release:** Generate and test the Play Store .aab bundle.

## Note on Repo Structure
- Active app: Flutter (lib/, web/, ndroid/, ios/, pubspec.yaml).
- Archived prototype: Older React/Vite files are moved to rchive/legacy-vite/.
