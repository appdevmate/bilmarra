# BLM decisions

| ID | Date | Decision | By | Record |
|---|---|---|---|---|
| BLM-D-0001 | 2026-12-14 | Stack exception: Flutter + Firebase, not AWS (plan doc called it JMK-D-0001) | Owner | docs/adr/0001 |
| BLM-D-0002 | 2026-12-14 | No payments in the app; users settle between themselves; no platform fee at launch | Owner | docs/SPEC.md (Business model, section 12) |
| BLM-D-0003 | 2026-12-14 | Temporary app ID com.bilmarra.app until the owner has a domain | Owner (decision card) | docs/adr/0003 |
| BLM-D-0004 | 2026-12-14 | Build in GitHub repo appdevmate/bilmarra; board kept in docs/board | Owner | this file |
| BLM-D-0005 | 2026-12-14 | Install Flutter 3.50.3 and Firebase CLI 15.39.0 in the cloud session | Owner (decision card) | docs/adr/0002 |
| BLM-D-0006 | 2026-12-14 | Use package:material_ui (Flutter 3.47+), Riverpod 3 without codegen, GoRouter 18 | flutter-architect | docs/adr/0002, 0004 |
| BLM-D-0007 | 2026-12-14 | Western digits (0-9) in Arabic UI, Arabic-keyboard digits accepted in forms | mobile-product-designer | lib/shared/utils/formatters.dart |
| BLM-D-0008 | 2026-12-15 | Phase 2 plan approved: sign-in by email, phone, Google, Apple; browse without an account; phone needed before the first trip or request | Owner (decision card) | docs/plans/phase-2-plan.md |
| BLM-D-0009 | 2026-12-15 | Phase 3 plan approved: D1 trips from the Firestore emulator with seeded sample trips; D2 simple built-in map (no Google Maps key); D3 "near you" from a chosen area, no GPS; D4 guests see times rounded to the hour on screen | Owner (decision card) | docs/plans/phase-3-plan.md, docs/adr/0006 |
| BLM-D-0010 | 2026-12-15 | Trip search: one server filter + device filters, cursor paging, 15-id place chunks (max 30), 100-trip sort window | flutter-architect | docs/adr/0006 |
