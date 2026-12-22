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
| BLM-D-0011 | 2026-12-16 | Phase 4 plan approved: D1 limits (1-10 requests, 1-50 kg, fee 0-1000 QAR, notes 300, 5 open trips, departure <=30 days ahead, return <=7 days after, 10 new trips a day); D2 listed places only; D3 guest copy trips_public with rounded times (guests lose read on trips); D4 unfinished trip on the phone only | Owner (decision card) | docs/plans/phase-4-plan.md |
| BLM-D-0012 | 2026-12-16 | Trip lifecycle: callables + transactions, 15-minute job, trigger-written guest copy, audit_log | flutter-architect, mobile-security-specialist | docs/adr/0007 |
| BLM-D-0013 | 2026-12-19 | Arabic UI keeps Gulf "هذي" (not "هذه") across the app | mobile-product-designer | lib/core/localization/arb/app_ar.arb |
| BLM-D-0014 | 2026-12-20 | Phase 5 plan approved: D1 limits (quantity 1-20, price/budget max 1000 QAR, fee 0-1000, 10 offers, offer lives 24 h, 10 open requests per customer, 1 per trip, 20 waiting per trip, 20 new a day); D2 offer maker approves, other side accepts; D3 order made in Phase 7; D4 one item photo for the two only | Owner (decision card) | docs/plans/phase-5-plan.md |
| BLM-D-0015 | 2026-12-20 | Requests and offers: callables + transactions, offers subcollection, single photo slot, product link copy-only (no in-app open) | flutter-architect, mobile-security-specialist | docs/adr/0008 |
| BLM-D-0016 | 2026-12-21 | Phase 6 plan approved: D1 chat open from request sent, read-only after close; D2 limits (text 1-1000, caption 0-300, photo 5 MB, 200 messages and 30 photos a day, 20 a minute, numbers/emails/links typed in chat refused, Share my number only after the fee is agreed); D3 block closes the chat and open/agreed requests between the two, blocked person sees a neutral reason; D4 chat photos and receipts, server re-encodes chat, item and profile photos | Owner (decision card) | docs/plans/phase-6-plan.md |
| BLM-D-0017 | 2026-12-22 | Phase 7 plan and order state machine approved: D1 time limits (confirm 12 h, not bought 12 h after trip return expires, not handed over 72 h goes on hold, 24 h problem window); D2 cancel only before purchase; D3 delivery code 6 digits, 10 min, 5 tries, Customer can confirm without it; D4 problem puts the order on hold, block after purchase = on hold (changes BLM-D-0016 D3) | Owner (decision card) | docs/plans/phase-7-plan.md, docs/order-state-machine.md |
