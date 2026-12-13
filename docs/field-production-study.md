# Field production log — study and specification

*2026-12-13. A study and a specification, not a build: nothing in §5 onwards exists yet. The
sprint breakdown is [Epic E11 in the sprint plan](./sprint-plan.md#epic-e11--field-production-log--sprints-2531).*

---

## 1. Why this study exists

A road-works contractor runs its sites on **Google Forms feeding one Google Sheet**. Every truck
that brings material to a site, every load hauled from the river to the crusher, every asphalt
truck weighed at the plant and received on site, is typed into a form on a phone by a site
checker, and the sheet's pivot tables are the daily report.

A copy of that workbook was studied to answer one question: **what would Driftpilot need so that
this contractor could replace the sheet with it?** Driftpilot today tracks *milestones* — a
planned date, a real date, the drift between them, and a cost the PM types in. This contractor's
working day is a **continuous stream of quantities**. That gap is the subject of this document.

⚠️ **The workbook contains third-party personal data** — people's names, e-mail addresses, truck
plates. It stays on the machine it was downloaded to. **This document carries aggregate figures
only**, and no name, address or plate from it appears anywhere in this repository.

---

## 2. What the workbook is

Six form feeds and eight pivot tables built on them. Period: 2026-06-10 to 2026-12-13.

| Feed | Entries | What one entry records |
|---|---|---|
| Deliveries to sites (the main form) | **25,736** | Site, supplier, product, truck type, owned or rented, m³, number of trips, plate, loader code, driver, delivery-note number, checker |
| Quarry hauling to the crusher | **7,556** | Source (river / stockpile), destination (stockpile / hopper), loader code, truck code, 17 m³ or 4 m³ bucket, trip number |
| Asphalt at the plant weighbridge | **2,848** | Site, plate, product (GB2 / BBSG), gross or net, weight |
| Asphalt received on site | **1,720** | Site, plate, owned or rented, product |
| Quarry sales | **2,030** | Delivery-note number, buyer, plate, m³, unit price, amount |
| Crusher deliveries with fuel | **146** | As deliveries, plus litres of diesel |
| *Trip validation* | **0** | Supplier, site, note number, plate, product, quantity, *confirmed by* — **created, never used** |

The pivots are: a daily recap per site, supplier, product and truck; a recap of quarry hauling;
a weighbridge recap per day and site; an asphalt follow-up; totals per supplier and product; quarry
sales per day and buyer.

### How it is used — the shape of the stream

| Measure | Value | What it means for a design |
|---|---|---|
| Entries submitted the **same day** as the date they record | **98 %** | It is used live, not as end-of-day paperwork |
| Volume | ~220 entries a day on average; the busiest day of the main feed alone had ~370; entries spread over **08:00–19:00** | Trivial load (well under 1 write/s), but all day long, so the board must be live, not batched |
| Active days | 185 of 187 | Seven days a week |
| People entering data | **113** checkers (after folding case) | Most are **not** office staff and **not** in any directory |
| Sites | 22 | Plus plants, quarries, crushers, a depot |
| Suppliers | 97 distinct, **52 with fewer than 5 entries** | A long tail of one-off suppliers and rented trucks |
| Trucks owned vs rented (main feed) | 12,696 owned / 13,040 rented | Half the trips are billed by a truck owner |
| Languages on the form | French and Arabic side by side | Neither is English |

---

## 3. What the data shows is missing — the ten findings

Each finding is a measured fact from the workbook, then what Driftpilot lacks.

### F1 — Quantities are recorded from the field; Driftpilot records only dates
~40,000 movements in six months. Field today can move a milestone's real date and attach a photo.
There is nowhere to say *"truck, product, quantity, from here to there"*.

### F2 — Free text where there should be lists
| Field | Spellings | Real values |
|---|---|---|
| Truck plate (main feed) | 624 | 466 |
| Loader code | 204 | 123 |
| Checker name | 129 | 113 |
| Driver name | 798 | 587 |
| Supplier | 104 | 93 |
| Asphalt product | 6 | 2 |

Every recap that groups by one of these columns is wrong by the number of spellings.

### F3 — Double submissions
**5,300 entries are identical to another entry from the same feed within ten minutes**
(2,136 deliveries, 3,133 hauling trips) — the signature of weak signal and a second tap on *Send*.
A form cannot tell a retry from a second truck.

### F4 — Delivery notes are not enforced
Only **35 %** of deliveries carry a usable note number; the rest are blank or `??`, `....`, `؟؟`.
**238** note numbers appear twice for the same supplier. The note is what a supplier's invoice is
checked against.

### F5 — Two records of the same load disagree, and nothing notices
The asphalt plant weighs every truck out; the site records every truck in. On the 69 days both
feeds were kept:

| | Loads |
|---|---|
| Weighed at the plant **and** received on site | 1,394 |
| Weighed at the plant, **never received** | **368** |
| Received on site, **never weighed** | **229** |

**597 of 1,991 loads (30 %) do not reconcile.** Some are clerical, some may be real losses, and
nobody can tell which. The empty *Trip validation* form is the contractor's own attempt at the
check — it failed because it was a third form to fill in, not a consequence of the first two.

### F6 — Units and plausibility
- The column *"Weight (tonnes)"* holds **kilograms** (median 45,580).
- **1,431** deliveries claim more than 60 m³ for one truck; the fleet's capacities are 17, 23, 25
  and 34 m³.
- **1,561** quantities are `***`.

### F7 — Cost and progress live in quantities; Driftpilot's are typed in or equal-weighted
Quarry sales carry *unit price × quantity = amount*; rented trucks are paid per trip; suppliers are
paid per m³ or tonne. Driftpilot's project cost (milestone-service 2.14.0) is **five numbers a PM
types**, and its CPI counts every milestone as equal weight — a documented simplification.

### F8 — The daily report is eight pivot tables
Daily recap per site, totals per supplier, asphalt follow-up, quarry sales per buyer. Each is
rebuilt by hand when a column moves, and none is live on a phone.

### F9 — French and Arabic
Form labels are bilingual. Driftpilot is English only, with no right-to-left layout and a typeface
(Archivo) that has no Arabic glyphs.

### F10 — Fuel and machines
A fuel column was added and filled **twice in 146 rows**. Loader and truck codes are on every
hauling entry, so machine use is already half-recorded and never summed.

---

## 4. Requirements

Numbered so stories can cite them. **R-x.y** traces to finding **F-x**.

| ID | Requirement |
|---|---|
| R1.1 | A field user records a movement ("ticket"): kind, project, from, to, supplier, product, vehicle, loader, driver, trips, quantity, delivery note, time, position |
| R1.2 | Ticket kinds: **DELIVERY** (supplier → site), **HAUL** (internal: river → stockpile → hopper), **DISPATCH** (plant/quarry → out, with weighbridge weights), **RECEIPT** (in, at site), **SALE** (quarry → outside buyer), **FUEL** (litres into a machine or truck) |
| R1.3 | Recording a repeat of the last truck takes **≤ 3 taps**; a new truck **≤ 6** |
| R1.4 | Works offline for a full shift; nothing recorded offline is ever lost |
| R2.1 | Every coded field is chosen from a **register**: sites/stations, suppliers, products, vehicles, machines, drivers |
| R2.2 | A field user can add an unknown vehicle or supplier **as provisional**, offline, without blocking the ticket |
| R2.3 | An admin merges duplicates; a merge keeps the old spelling as an **alias**, so imports and later typing resolve to the same entry |
| R2.4 | Vehicles can be picked by scanning a QR sticker on the cab |
| R3.1 | A ticket sent twice is stored once, whatever the network did (**idempotent by construction**) |
| R3.2 | Two *different* tickets that look the same (same vehicle, product, route within 10 min) are kept and **flagged** as a possible duplicate, never silently dropped |
| R4.1 | Per supplier and ticket kind, the delivery note can be **required**; the note photo is captured with the ticket |
| R4.2 | A note number reused for the same supplier opens an exception; the ticket is still accepted (field must never be refused offline) |
| R5.1 | DISPATCH and RECEIPT tickets are **matched automatically**: by note number when both have it, otherwise by vehicle + product + time window |
| R5.2 | Unmatched or mismatched loads appear in an **exceptions queue** within one matching cycle (≤ 5 min), each resolved with a reason by a named person |
| R5.3 | Quantity tolerance per product (e.g. asphalt net weight ±2 %, aggregate volume ±1 m³) |
| R6.1 | Every product has one unit (m³, t, L, unit); weights are stored in **kilograms, as integers** |
| R6.2 | Quantity is checked against the vehicle's capacity; out-of-range needs an explicit override with a note |
| R6.3 | Weighbridge: gross and tare in, **net computed by the server** |
| R7.1 | **Price lists**: supplier × product (× project), per unit or per trip, with validity dates |
| R7.2 | **Actual cost** of a project = Σ priced tickets; it replaces the typed "spent" figure when a project has price lists |
| R7.3 | **Bill of quantities**: planned quantity per product per work package; progress = placed ÷ planned |
| R7.4 | A milestone can be tied to a quantity; when it is reached, Driftpilot **proposes** completion and a person confirms — the same "suggestion only" rule as Pilot |
| R7.5 | Earned value by quantity where a BoQ exists; CPI stops being equal-weighted for those projects |
| R8.1 | Live "Today" board per project: trips and quantity per site, product and hour, updating within 5 s of a ticket |
| R8.2 | Daily site report; supplier statement; rental (per truck owner) statement; quarry sales statement — each as screen, PDF and Excel |
| R9.1 | Every app in French, Arabic (right-to-left) and English, switchable at runtime per user |
| R9.2 | Register entries carry labels in each language; server errors carry a code the client translates |
| R10.1 | FUEL tickets with litres and meter reading (hours or km) |
| R10.2 | Machine use per day from tickets (loads per loader) and meter readings; fuel per m³ moved |
| R-X.1 | **Import the history**: a Google Forms export becomes tickets, through a preview that shows every alias it resolved and every row it could not |
| R-X.2 | Field users who are not in the contractor's directory can sign in (see §5, D9) |

### Acceptance measured against the baseline

The workbook is the baseline. E11 is done when the same six months, imported (R-X.1), would show:

| Measure | Workbook | Target |
|---|---|---|
| Spellings per vehicle | 624 for 466 | **1** |
| Silent double submissions | ~5,300 | **0** stored twice; look-alikes flagged |
| Deliveries with a usable note (where required) | 35 % | **≥ 95 %** |
| Quantities out of range accepted without a note | 2,992 | **0** |
| Asphalt loads not reconciled | 597, unnoticed | Each one in the queue within 5 min, each closed with a reason |
| Time from truck to report | Next pivot refresh | **< 5 s** on the Today board |

---

## 5. Design decisions

### D1 — A new service, `production-service`, with its own database
**Chosen.** Tickets, registers, matches, exceptions, price lists and the BoQ live in a new
service. Reasons:

- **§7's boundary is untouched.** Nothing about a truck needs to commit in the same transaction as
  a milestone date. A ticket is an independent fact.
- **Different shape.** Append-only, bursty, ~200–400 rows a day per contractor, with background
  matching. milestone-service is a small, highly-invariant tree.
- **The extension test** ([architecture §0](./platform-architecture.md#the-extension-test)). If this
  needed a core change, a seam would be missing. The only core touch is *reading* project and
  work-package ids, which the published API already serves.

*Rejected: tables inside milestone-service.* It would put the highest-volume write path in the
service that holds the audit trail, and give one database two unrelated reasons to lock.

### D2 — Tickets are immutable; corrections are amendments
A supplier is paid from tickets. Like `milestone_log` (V3), a ticket is never updated or deleted:
a correction **voids** it with a reason and, if needed, records a replacement that points at it.
Statements are always reproducible for a past date.

### D3 — The client mints the ticket id
The ticket's primary key is a UUID generated on the phone **when the ticket is created**, before
it is queued. A replay is an `INSERT … ON CONFLICT (id) DO NOTHING` returning the stored row. This
is stronger than the `idempotency_key` table (V6): there is no separate key to lose, and it holds
across reinstalls because the id travels inside the queued body.

Consequence for Field: the outbox today holds **one pending update per milestone** (deliberately —
Sprint 11). Tickets are creates, not updates; the outbox gains a second lane where **every queued
ticket is kept**, in order, independently.

### D4 — Units: one per product, kilograms as integers
`product.unit ∈ {M3, T, L, UNIT}`. Volumes are `numeric(10,3)`; weights are **`bigint` kilograms**
whatever the display unit, so the F6 tonnes/kilograms confusion cannot be stored. Net weight is
computed by the database (`gross_kg − tare_kg`), never typed.

### D5 — Registers with provisional entries and aliases
A rented truck turns up that nobody has seen. Refusing the ticket loses the data; free text brings
back F2. So the phone creates a **provisional** vehicle (client-minted id, like D3), the ticket
references it, and an admin later confirms it or **merges** it into an existing one. A merge writes
the provisional's spelling into `register_alias` and re-points tickets through the alias, not by
rewriting them (D2).

Normalisation for matching aliases: upper-case, strip accents, spaces and separators — the same
rule that folded 624 plate spellings to 466 in this study.

### D6 — Matching: note first, then vehicle and window, and humans close the rest
A **matcher job** (every 5 min, and on each new DISPATCH/RECEIPT) pairs tickets:

1. Same supplier + same note number → match.
2. Otherwise same vehicle + same product, DISPATCH before RECEIPT, within the product's window
   (asphalt 4 h, aggregates 12 h) → nearest unmatched pair.
3. Quantity outside the product's tolerance → match **with a mismatch exception**.
4. A DISPATCH older than its window with no RECEIPT → `UNRECEIVED`; a RECEIPT with no DISPATCH
   once the window has passed → `UNDISPATCHED`.

Matches are suggestions too: a person can undo a match and pair manually; the method is recorded
(`NOTE`, `WINDOW`, `MANUAL`). Exceptions are resolved with a reason from a catalogue served by the
service (the MC-344 rule: the client never invents the list).

### D7 — Live through the existing channel
Every committed ticket writes an outbox row in its own transaction; the relay publishes to Web
PubSub group `project-<id>` — **the same pattern as milestone-service V13**. The message carries
ids and a kind, never a number; clients re-read. The Today board needs no new infrastructure.

### D8 — Translation at runtime, in the design system
Field is installed once on shared phones and must switch language per user. Angular's build-time
`$localize` would mean three builds per app. **Chosen:** a small runtime dictionary service in the
design system (`McI18n`, signals), JSON catalogues per app, `dir="rtl"` on `<html>` for Arabic, CSS
moved to logical properties (`margin-inline-start`), and an Arabic face (IBM Plex Sans Arabic) added
next to Archivo. Server problem details carry a stable `code`; the client owns the sentence.

### D9 — Who may record where, and how they sign in
**Two separate problems, both triggered by this customer.**

- **Sign-in.** The 113 checkers are not in the contractor's Entra directory, and most use personal
  e-mail. [tenancy.md](./tenancy.md) names "the first customer whose people are not in the current
  Entra tenant" as the trigger for its implementation — **this is it**. Proposed: Entra External ID
  for the field population (e-mail one-time code, no password), plus a **shared-device mode** for
  a phone that lives at a weighbridge, where the checker picks their name and enters a PIN and the
  ticket records both device and person.
  **Revised by the MC-1104 spike ([field-identity.md](./field-identity.md), proposed 2026-12-13):**
  the checkers work for the same contractor, so they come in as B2B guests of its tenant with an
  e-mail code (tenancy.md §2), not through a separate External ID tenant. No issuer is widened.
  The shared-device mode stays.
- **Scope.** A checker records only at the stations they are assigned to. That assignment is
  **production-service's own data** (`station_assignment`), checked by production-service — it is
  not a platform role, so it does not reopen `user_project_role`. The FIELD app role still gates
  access to the service at all.

### D10 — Personal data, minimised
Drivers are a display name and an optional phone number, nothing else. Tickets do **not** store
an e-mail address (the forms collected one on every row); the actor comes from the token. Ticket
photos follow the evidence rules of MC-424. A retention period is configured per tenant. (Moroccan
law 09-08 and CNDP declaration are the customer's obligation; the platform must make them possible.)

### D11 — Cost: one source per figure
milestone-service keeps **budget, committed and forecast** (typed by the PM). For a project with
price lists, **spent** comes from production-service and the cost form shows it read-only with
"from tickets". For a project without, it stays typed. The two services never both own "spent" for
the same project.

### D12 — Completion proposals, not automatic completion
When placed quantity reaches a milestone's tied quantity, production-service publishes a
`QuantityReached` proposal. Field and Dashboards show it; confirming it calls the **existing**
real-date endpoint as the person who tapped. No service sets a real date on its own — that would
put an unattributed line in the audit trail.

---

## 6. Data model (production-service, V1)

```
station            id, project_id, kind SITE|PLANT|QUARRY|CRUSHER|DEPOT|STOCKPILE, name, labels jsonb, active
supplier           id, name, labels, provisional, active
product            id, code, labels, family AGGREGATE|ASPHALT|FILL|WATER|FUEL|SERVICE, unit M3|T|L|UNIT,
                   match_window, tolerance
vehicle            id, plate_norm UNIQUE, plate_display, fleet_code, kind, capacity_m3, max_payload_kg,
                   tare_kg, ownership OWN|RENTED, owner_supplier_id, provisional, active
machine            id, code UNIQUE, kind LOADER|EXCAVATOR|GRADER|ROLLER|CRUSHER|OTHER, meter HOURS|KM, active
driver             id, display_name, phone, provisional, active
register_alias     register, raw_norm, target_id            -- PK (register, raw_norm)
station_assignment user_id, station_id, granted_by, granted_at

ticket             id uuid (client-minted), project_id, kind, occurred_at, recorded_at, received_at,
                   actor_id, device_id,
                   from_station_id, to_station_id, supplier_id, product_id, vehicle_id, machine_id, driver_id,
                   trips smallint, quantity numeric(10,3), unit,
                   gross_kg bigint, tare_kg bigint, net_kg bigint GENERATED,
                   note_number, note_photo_id, buyer, unit_price, amount,
                   litres numeric(8,1), meter_reading numeric(10,1),
                   override_note, position,
                   voided_by uuid, void_reason, replaces uuid
ticket_match       id, dispatch_id, receipt_id, method NOTE|WINDOW|MANUAL, delta, matched_by, undone_at
production_exception id, kind UNRECEIVED|UNDISPATCHED|QTY_MISMATCH|DUPLICATE_NOTE|POSSIBLE_DUPLICATE|
                   OUT_OF_RANGE|PROVISIONAL_REGISTER, ticket_ids uuid[], opened_at,
                   resolved_at, resolved_by, reason_code, note
price_list         id, supplier_id NULL, product_id, project_id NULL, basis PER_UNIT|PER_TRIP,
                   unit_price, currency, valid_from, valid_to
boq_line           id, project_id, work_package_id, product_id, planned_qty, unit
quantity_trigger   milestone_id, boq_line_id, threshold_qty, proposed_at, confirmed_at
outbox             as milestone-service V13
```

Rules held by the database, not only the code: a ticket row is never updated except to set
`voided_by` once (trigger, like V3); `net_kg` is generated; a quantity is required unless the kind
is FUEL; a `price_list` has no overlapping validity for the same key (exclusion constraint).

**Volume.** One contractor of this size: ~220 tickets/day, ~80,000/year, a few hundred bytes each.
Photos dominate storage, as they already do for evidence.

---

## 7. API (contract production 1.0.0)

All under `/api/v1/production`, behind the gateway, versioned from the first commit.

| Method | Path | Who | Notes |
|---|---|---|---|
| GET | `/{register}`: `stations`, `suppliers`, `products`, `vehicles`, `machines`, `drivers` | any signed-in | `?changedSince=` so phones sync deltas for offline lists, merged entries included; stations also take `?projectId=`. One typed path per register, so the contract names every shape |
| PUT | `/{register}/{id}` | PM, PLANNER, ADMIN; FIELD for suppliers, vehicles, machines, drivers (provisional only) | Client-minted id: 201 first time, 200 after. A field proposal that spells a known entry is stored merged into it; FIELD never edits an existing entry |
| POST | `/{register}/{id}/merge` | PM, PLANNER, ADMIN | Body `{into}`; writes the alias |
| GET | `/resolve?register=&text=` | any signed-in | Which entries a spelling means: key, then alias, merges followed |
| PUT · DELETE | `/stations/{id}/assignments/{userId}` | PM, PLANNER, ADMIN | Who may record at a station (D9). GET `/stations/{id}/assignments` lists them |
| GET | `/me/stations` | any signed-in | The stations the caller may record at |
| PUT | `/tickets/{id}` | FIELD (assigned stations), PM, SERVICE | **PUT with the client id**: create-or-return. 201 first time, 200 on replay |
| POST | `/tickets/{id}/void` | PM, ADMIN, the recorder within 15 min | Reason required |
| GET | `/projects/{id}/tickets` | project readers | Filters: day, station, kind, supplier, product |
| GET | `/projects/{id}/today` | project readers | Totals for the Today board |
| GET | `/projects/{id}/exceptions` | PM, ADMIN | `?status=OPEN` |
| POST | `/exceptions/{id}/resolve` | PM, ADMIN | Reason code + note |
| POST | `/matches` · DELETE `/matches/{id}` | PM, ADMIN | Manual pair / undo |
| GET | `/projects/{id}/reports/{daily\|supplier\|rental\|sales}` | PM, ADMIN, accountant | `Accept: application/json`, `…/pdf`, `…spreadsheetml.sheet` |
| GET/PUT | `/projects/{id}/price-lists` · `/projects/{id}/boq` | PM, ADMIN | |
| GET | `/projects/{id}/cost` | project readers | Actual from tickets (D11) |
| POST | `/imports/forms` · POST `/imports/{id}/commit` | ADMIN | Preview, then commit (the P6 pattern) |

---

## 8. The screens

**Field** — a second tab beside *My milestones*: **Trucks**.

```
┌ navy header: station pill · today's count ──────────┐
│  [ Repeat last: CM14 · GNF · 17 m³ ]   ← one tap    │
│  [ + Record a truck ]                               │
│  Today  ▸ 38 trips · 612 m³    2 waiting to send    │
│  ─ 10:42  CM14   GNF  17 m³  note 4471  ✓ sent      │
│  ─ 10:31  RM08   GB2  45.6 t note ⚠ missing        │
└─────────────────────────────────────────────────────┘
Record: vehicle (scan / recent / search / + new) → product (defaults from vehicle)
        → quantity (defaults to capacity; out of range asks why) → note no. + photo → Send
Weighbridge mode: vehicle → product → gross (tare from register, editable) → net shown
```

**Dashboards** — project screen gains **Production** (Today board, tickets, exceptions) and
**Reports**; Cost shows *spent from tickets* (D11); Milestones shows quantity progress and
*Confirm completion* proposals (D12). Portfolio gains an *Open exceptions* column.

**Templates (admin)** — **Registers**: stations, suppliers, products, vehicles (QR sticker sheet
printable), machines, drivers; provisional entries to confirm; merge. **Price lists** and **BoQ**
per project. **Import** from a Forms export.

---

## 9. Risks and open questions

| | |
|---|---|
| ⚠️ **Field has never run on a phone** | The standing E4 risk. A production log is used all day by 100+ people; it **cannot** pilot on a debug APK. A signed Android release and an MDM or managed-Play distribution are prerequisites (story MC-1131), not polish |
| ⚠️ **Sign-in for non-directory users** | D9 depends on Entra External ID, which is new to this estate. Spike before committing the sprint |
| Matching windows and tolerances | Values in D6 are starting guesses from this data; the contractor must set them per product |
| Who resolves exceptions | Assumed PM or a works accountant (new persona P9). To confirm with the customer |
| Quarry **sales** | A commercial flow, not project control. Specified (SALE kind, sales statement) but sequenced last; drop if the customer's ERP already does it |
| Weighbridge hardware | Most indicators have a serial/USB output. Reading it directly is out of scope for E11; noted for E9 |
| Arabic UI | Needs a native reader to review every screen before the pilot; machine translation is a draft, not a release |
| Offline register size | ~500 vehicles, ~100 suppliers: a few hundred KB, synced by delta (`changedSince`) |

---

## 10. What this does not change

The milestone model, the audit trail, §7's boundary, the real-date write path, Pilot, and the
existing cost endpoint's contract. Every new number has exactly one owner, and every number a
person did not type is labelled with where it came from.
