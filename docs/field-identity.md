# Field identity: how site checkers sign in (MC-1104)

**Status: decided 2026-12-13** by the owner: A for personal phones, C for shared devices, not B
(§5). Part of the §6 check is done (§6); the rest needs a phone and a test e-mail address.
Nothing has been changed in Azure or Entra.

Context: [field-production-study.md](./field-production-study.md) D9, [tenancy.md](./tenancy.md),
[azure-deployment-plan.md §7](./azure-deployment-plan.md#7-auth--roles).

---

## 1. The problem

The production workbook is filled in by about 113 people: checkers at loading points, weighbridge
operators, site staff. They are not in the contractor's Entra directory, and most of them use a
personal e-mail address. Today the platform admits only tokens from that one directory.

Their tickets become supplier statements and pay rental trucks, so each ticket must name a real
person. A shared login would put one name on every ticket, and no statement could then be traced
to whoever recorded it. That rules out the cheap answer.

Some phones belong to one person. Others stay at a weighbridge and pass between shifts. Both
cases need an answer.

## 2. First, what tenancy.md's trigger actually means

tenancy.md §6 says the multi-tenant work starts with "the first customer whose people are not in
the current Entra tenant". Read literally, this customer fires it. Read against §1 of the same
document, it doesn't:

- **A tenant is a contractor organisation.** The isolation requirement exists so that one
  contractor never sees another's projects.
- **The checkers work for the same contractor**, on the same projects. They are a new group of
  users inside tenant 1, not a second tenant.
- **§2 already decided how outsiders get in:** as Entra B2B guests in the contractor's tenant.
  The client's engineers sign in that way today. Their tokens carry the contractor's `tid`, and
  nothing about isolation changes.

So the question is not "do we build the routing datasource now?" It is "which way in keeps the
checkers inside tenant 1?" Two of the three options below do. The third adds a second token
issuer, and tenancy.md §5 warns against that change.

**What tenancy.md needs:** one sentence in §6 saying the trigger is the first *second
contractor*. People who are not in the directory but work for the same contractor come in under
§2. Proposed with this document; not edited until the decision is taken.

## 3. The options

### A. B2B guests with e-mail one-time passcode

Each checker is invited as a guest of the contractor's tenant. Redeeming the invitation, and every
later sign-in, takes a code sent to their e-mail address. They need no password and no Microsoft
account. A Gmail address can instead use Google sign-in if the tenant enables that federation.

- **Token:** issued by the contractor's tenant, same `tid`, same issuer. The FIELD app role comes
  from a group ("Field checkers") that each guest joins.
- **Platform changes:** none to issuer validation, the gateway or any service. MSAL in mc-field
  already signs in against the tenant-specific authority, which is what a guest needs; the
  hands-on check in §6 confirms it.
- **Administration:** 113 invitations. Graph `POST /invitations` can send them in bulk from a
  list, and later from a screen in the office app (§7). Removing someone means removing a guest:
  the same operation as for a departing client engineer.
- **Cost:** guest users are billed per monthly active user, and the first 50,000 a month are
  free. 113 checkers cost nothing. E-mail codes are free. SMS codes are not, and they are not
  proposed.
- **Weakness:** someone without an e-mail address cannot redeem an invitation. That is what
  option C covers.

### B. A separate Entra External ID tenant (customer identity)

A second, customer-facing tenant, where checkers sign up by themselves with an e-mail code.

- **Token:** issued by a **different** issuer (`https://<id>.ciamlogin.com/<id>/v2.0`), with a
  different `tid`.
- **Platform changes:** the gateway and every service the field app calls would accept a second
  issuer and map it to tenant 1's data. tenancy.md §5 calls loosening `issuer-uri` the one change
  that can quietly remove the tenant boundary, and the current guards (TenantBoundaryTest in
  every service) fail on it by design. Doing it safely means an explicit issuer→tenant map with
  unknown issuers refused: most of tenancy.md §6 step 1, built for a population that is not a
  second tenant.
- **Administration:** a second directory to run, with its own policies, branding and admins.
- **Cost:** a free tier of the same order as A, plus the engineering above.
- **When B is right:** when self-service sign-up by people the contractor never listed is a
  requirement, or the population reaches tens of thousands. Neither is true here.

### C. Shared-device mode, for a phone that stays at a weighbridge

The device signs in, not the person. The person identifies themselves on the device.

- **Device sign-in:** one account per device ("weighbridge-03"), a member of the contractor's
  tenant with a new app role, `FIELD_DEVICE`, so the device token is distinguishable. That token
  is option A's token with a different role.
- **Person:** at the start of a shift the operator picks their name from the people assigned to
  that station (MC-1105's `station_assignment`) and enters a PIN. production-service checks the
  PIN and opens a **shift session**. Every ticket in the session records both the device
  (from the token) and the person (from the session).
- **PIN storage:** production-service keeps a slow hash (Argon2id) per person. Five wrong
  attempts lock that person on that device until the office resets it. ⚠️ PIN hashes never go to
  the device: a 4–6 digit PIN hash can be brute-forced offline in seconds.
- **Offline:** a shift session needs the network when it opens. Weighbridges normally have
  power and a connection. If one doesn't, the device records the person as *unverified*, tickets
  sync normally, and each lands in the exceptions list (Sprint 28) for the office to confirm.
  Recording never stops.
- **Personal data (D10):** a display name and a PIN hash. No e-mail address and no phone number.
- **Cost:** none in Azure. About 5 points of work (§7).

## 4. Comparison

| | A. B2B guests | B. External ID tenant | C. Shared device |
|---|---|---|---|
| Who it is for | Anyone with an e-mail address | Self-service sign-up at scale | Phones that pass between people |
| Ticket names a real person | ✅ from the token | ✅ from the token | ✅ declared with a PIN, device from the token |
| New token issuer | No | **Yes** | No |
| Touches tenancy.md's boundary | No | **Yes**: an issuer map in every service | No |
| Azure cost at 113 people | €0 (inside the free 50,000) | €0 plus a second directory to run | €0 |
| Platform work | Invitation tooling only | Issuer map in the gateway and every service the field app calls, tests | Device role, PIN, shift session |
| Works with no e-mail address | No | No | ✅ |

## 5. Decision (taken 2026-12-13)

**A for personal phones, C for shared devices. Not B.**

A uses the decision tenancy.md §2 already made, and needs no change to any service's token
validation. C covers the people A cannot reach and the phones that never belong to one person.
B would loosen the tenant boundary for people who are not a second tenant, and nothing in this
customer's needs calls for it.

## 6. What still has to be checked by hand (30 minutes, tenant admin)

This spike was done from documentation and the platform's own code: no Azure sign-in is
available from the development machine (H4 is the owner's). Before the sprint commits, one
person with the Global Administrator or Guest Inviter role:

1. Confirms **e-mail one-time passcode** is enabled under External Identities → All identity
   providers. Microsoft documents it as on by default; this tenant has never been checked.
2. Invites one test address that is not a Microsoft account, adds it to a test group holding the
   FIELD role on the Milestone Command API's app registration, and redeems the invitation on an
   Android phone through mc-field.
3. Decodes the access token (jwt.ms) and checks that `iss` is the contractor tenant's v2.0
   issuer, that `tid` is the contractor's, and that `roles` contains `FIELD`.
4. Calls `GET /api/v1/production/me/stations` with it through the gateway once
   production-service is deployed, and expects 200 with an empty list.

If step 3 shows a different issuer, the decision is wrong and this document is reopened before
any code is written.

**Checked from the development machine, 2026-12-13** (read-only, with the owner's Azure CLI
sign-in, which now works):

| What | Result |
|---|---|
| The API registration has a `FIELD` app role for users | ✅ enabled |
| Who may invite guests (`authorizationPolicy.allowInvitesFrom`) | ✅ `everyone`: any member can invite, so MC-1104a's service identity will need only the Guest Inviter role |
| mc-field signs in against the tenant-specific authority | ✅ `login.microsoftonline.com/<tenant id>` in `msal-access-token.ts`, which is what a guest needs |
| production-service is deployed and `/me/stations` reachable through the gateway | ✅ since 2026-12-13 |
| E-mail one-time passcode enabled (step 1) | ⬜ Graph answered 403: the Azure CLI's token lacks `Policy.Read.All`. Read it in the portal |
| Invite, redeem on a phone, decode the token (steps 2–3) | ⬜ needs a test address the owner controls and a phone |

Steps 1–3 stay with the owner. Step 4 can be run from this machine once a guest token exists.

**Shared-device mode (MC-1104b, 2026-12-14).** The `FIELD_DEVICE` app role (users) was added to
the API registration from the development machine. Still with the owner, per weighbridge:

1. Create one Entra account for the phone (a name like `weighbridge-north@<tenant>`, never a
   person's), assign it `FIELD_DEVICE` on the Milestone Command API's enterprise application, and
   sign in once on the phone with it.
2. In Templates, Registers, Shared phones, add the people who record there, with their stations
   and PINs.
3. On the phone, open a shift as one of them and record one ticket. The office sees the ticket
   with the person's name; a shift opened offline shows "PIN not checked".

The phone's sign-in lives in `sessionStorage` (as for every Field user), so it asks again after
the app is closed. That is acceptable for the pilot and noted for MC-1131.

**Bulk invitations (MC-1104a, 2026-12-15).** identity-service is deployed with
`POST /api/v1/users/invitations` switched off: it answers 503 `invitations.unavailable` and
sends nothing to Entra. To switch it on, the owner, as a tenant administrator:

1. Choose the identity that will call Graph. A dedicated user-assigned identity, attached to
   ca-identity-service only, keeps the other services, which share `id-milestone-command`, from
   inheriting the right to invite.
2. Grant that identity's service principal the Microsoft Graph **application** permissions
   `User.Invite.All`, `User.Read.All` and `AppRoleAssignment.ReadWrite.All` (admin consent).
3. Set on ca-identity-service:
   - `INVITATIONS_ENABLED=true`
   - `INVITATIONS_REDIRECT_URL`: the Field app's address
   - `INVITATIONS_API_SP_ID`: the object id of the Milestone Command API's enterprise application
   - `INVITATIONS_FIELD_ROLE_ID`: the FIELD app role's id
   - `INVITATIONS_GRAPH_CLIENT_ID`: the identity from step 1's client id; without it, the app's
     `AZURE_CLIENT_ID` is used
4. Invite one test address the owner controls, and complete the §6 phone check with it.

The FIELD role is assigned to each guest directly rather than through a "Field checkers" group:
assigning an app role through a group needs Entra ID P1, which this tenant does not have.

## 7. The work this creates

| Story | What | Points | Sprint |
|---|---|---|---|
| MC-1104a | Invite checkers in bulk: the office uploads names and e-mail addresses, identity-service calls Graph `POST /invitations` and adds each guest to the "Field checkers" group, and reports who redeemed | 3 | 26 |
| MC-1104b | Shared-device mode: `FIELD_DEVICE` role, people and PIN hashes in production-service, the shift session, tickets carrying device and person, lockout and reset | 5 | 27 |
| MC-1104c | tenancy.md §6: the trigger is a second contractor; a sentence and the reason | — | ✅ done with the decision |

⚠️ **These are new points: E11 goes from 140 to 148.** The plan counted the spike, not what
it would find. Sprint 26 would carry 24 points and Sprint 27 would carry 23, both above the
recent 20–21. The pilot gate at the end of Sprint 28 needs both stories: weighbridges cannot
record without C. So if those two sprints cannot take the load, something else moves, not these.
The sprint plan carries both since the decision (2026-12-13).

## 8. What this does not change

- Every service keeps its single-tenant `issuer-uri`, and TenantBoundaryTest keeps failing the
  build if anyone widens it.
- The FIELD role still gates access to production-service; station assignment (MC-1105) still
  decides where a person may record.
- Guests already in the tenant, the client's engineers, are unaffected.
