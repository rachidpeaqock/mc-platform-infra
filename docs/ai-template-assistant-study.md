# AI template assistant — feasibility and cost study

*2026-12-08. A study, not a decision: nothing here is built or deployed, and no Azure AI resource exists yet.*

## 1. The idea

A planner types a short brief — *"LNG train, 2 trains, 18 months, piping and cryo commissioning, owner roles from our usual crew"* — and gets back a **draft template**: phases, work packages and milestones, with owner roles, working-day offsets and finish-to-start dependencies. The draft opens in the existing tree-grid editor in mc-templates, **unsaved**. The planner edits it and saves it through the normal save path, exactly as if they had typed it.

Same rule as Epic E8: **suggestion only, the human confirms, and what is saved is the human's choice.**

## 2. Verdict: feasible, cheap, and does not need to wait for E8

| Question | Answer |
|---|---|
| Does the data model suit AI generation? | **Yes, very well.** A template is one flat, ordered list of rows (`V1__baseline.sql`): `kind`, `name`, `owner`, `area`, `offset_days`, `depends_on` (position of an earlier milestone). That is a plain JSON array — exactly what structured output produces. |
| Can the output be trusted structurally? | **Yes.** Structured outputs constrain the response to a JSON schema, and template-service's own save-time rules (predecessor earlier, milestone-only fields, non-blank names, unique name) already reject anything malformed. A bad draft cannot reach the database. |
| Does the stack support it? | **Yes.** Spring AI 2.0 went GA in June 2026 and targets Spring Boot 4.0/4.1 — template-service runs Boot 4.1.1 on Java 21. Its Anthropic module is built on the official Anthropic Java SDK, and it has an Azure OpenAI module. |
| Does it need the audit trail, like E8? | **No.** E8 is late because its classifier learns from months of real reason captures. A template generator learns from nothing: it is grounded on the existing template library and the brief. It can ship before E8. |
| Can it run on Azure only? | **Yes.** Claude is on Microsoft Foundry (billed through the Azure Marketplace at Anthropic's standard rates); GPT models are on Azure OpenAI. Both bill on the same subscription and show under the same budget. |

## 3. How it would work

```
mc-templates                    template-service                     Foundry
"Draft with AI" dialog ──POST──► /api/v1/templates/drafts/generate ──► model (structured output)
   brief + sector                 1. prompt = rules + JSON schema       │
                                     + 2 similar library templates      │
                                     + the brief                        │
                                  2. validate with the SAVE rules ◄─────┘
                                  3. one repair round if invalid
   ◄── draft rows (unsaved) ─────  4. return rows, never saved here
tree-grid: planner edits, then the normal PUT save
```

**Where it lives: inside template-service, not a new service.** The draft is template-service's own shape, its validation rules are already there, and the service already scales to zero. A new container app would add a repo, a pipeline and a deployment for one endpoint. (E8 plans a separate Python `mc-ai-service` for Kafka-driven features; this feature has no Kafka and no Python reason, so it does not need to wait for it.)

**Grounding, not RAG.** The library is small (the seed library is ~20 KB, all templates together ~6k tokens), so the two templates nearest the brief's sector are pasted into the prompt. No vector store, no embeddings, no extra Azure resource.

**Identity.** The endpoint sits behind the gateway like every other one, with the same Entra token and an `Editor` role check. The model is called with the service's managed identity (Entra) or a Key Vault secret — no key in config.

## 4. What one generation costs

**Assumed size of one session** (one first draft + one "change this" refinement + a repair round about 1 time in 5):

| | Tokens |
|---|---|
| Input: rules + schema (~2.5k), two library templates (~6k), brief (~0.5k), and the previous draft sent again for the refinement | **~30k** |
| Output: a ~100-row template is ~6k tokens, twice, plus model reasoning | **~20k** |

Output is about three-quarters of the bill, so prompt caching (which only discounts input) saves 10–15% at most; the figures below leave it out.

**Price per session** (list prices, USD converted at 0.91; Claude prices are Anthropic's standard rates, which Foundry bills; Azure OpenAI prices are the EU **Data Zone** rates from the Azure retail prices API, Sweden Central, today):

| Model | $ / 1M in | $ / 1M out | **€ per session** |
|---|---|---|---|
| Claude Opus 5.5 (on Foundry) | 4.00 | 20.00 | **€0.47** |
| Claude Sonnet 5.5 (on Foundry) | 2.00 | 10.00 | **€0.24** |
| Claude Haiku 5.5 (on Foundry) | 0.10 | 0.50 | **€0.01** |
| GPT-5.1, EU Data Zone (Azure OpenAI) | 1.375 | 11.00 | **€0.24** |
| GPT-5 mini, EU Data Zone (Azure OpenAI) | 0.275 | 2.20 | **€0.05** |

## 5. What it costs per month

New templates are rare — a planner makes one per new kind of project, not one per project. Three volumes:

| Model | Pilot — 20 sessions | Active — 100 sessions | Heavy — 500 sessions |
|---|---|---|---|
| Claude Opus 5.5 | **€9** | **€47** | €237 |
| Claude Sonnet 5.5 | €5 | €24 | €118 |
| Claude Haiku 5.5 | <€1 | €1 | €6 |
| GPT-5.1 (EU DZ) | €5 | €24 | €119 |
| GPT-5 mini (EU DZ) | €1 | €5 | €24 |

**Infrastructure on top: ~€0.** The endpoint runs in template-service, which already exists and scales to zero. A Foundry resource with pay-per-token deployments has no fixed monthly charge. Token metrics go to the existing Log Analytics workspace (under its 1 GB/day cap).

⚠️ **Against today's €30 budget:** the pilot fits on any model. "Active" on Opus 5.5 (€47) would be more than the whole current estate costs. Hence the controls in §7.

## 6. Which model

**Recommendation: start on Claude Opus 5.5, then measure whether a cheaper model holds the quality.**

- At pilot volume the difference between models is a few euros a month. Quality is what decides whether planners trust the drafts. A 100-row plan with sensible offsets and dependencies is a reasoning task, where the strongest model has the clearest edge.
- The eval (§8) then says, with numbers, whether Sonnet 5.5, Haiku 5.5 or GPT-5 mini produces drafts that pass the same checks. If one does, switching is one line of config: Spring AI keeps the model behind one `ChatClient`.
- **Claude vs GPT is not a cost question here.** Sonnet 5.5 and GPT-5.1 cost the same per session. Choose on eval quality and on the facts in §9 (EU hosting, Marketplace availability).

## 7. Keeping the bill under control

1. **A per-user quota**: e.g. 10 generations a day, enforced in template-service. It caps the worst case whatever happens.
2. **`max_tokens` on every call**: a runaway generation cannot cost more than ~€1 even on Opus.
3. **Cost per generation logged**, from the token counts in each response: model, input/output tokens, user, success or failure. One Log Analytics query gives the monthly AI bill.
4. **Its own budget alert**: a second consumption budget filtered on the Foundry/OpenAI resource, e.g. €20/month, alerting at 50/80/100%. It sits next to the €30 estate budget, so the alert names which part is overspending.
5. **A kill switch**: one app setting turns the button off, without a deploy.

## 8. How we know it works

Before any prompt tuning: **15–20 realistic briefs**, written by a planner, each with an automatic check:

- the draft passes template-service's save rules on the first try (target ≥ 90%, ≥ 98% after the repair round)
- phase → work package → milestone order is coherent, with no empty phases
- every `depends_on` points to an earlier milestone, and offsets never go backwards along a dependency
- owner labels come from the library's existing roles unless the brief names new ones
- total duration within ±20% of what the brief asked

Plus one human score per draft: *"would you start from this?"*. Running the whole set on one model costs about €10 on Opus and €5 on Sonnet, and it is also how a cheaper model gets accepted (§6).

## 9. Risks and open points

| Risk | Mitigation |
|---|---|
| **Plausible but wrong durations.** The model's offsets are educated guesses. | Labelled "AI draft — check every duration" in the grid; grounded on the library's real offsets; the planner saves, not the AI. |
| **Data leaving the estate.** Briefs may name clients or sites. | Azure OpenAI: use the **EU Data Zone** deployment (priced above). Claude on Foundry: **check where the deployment is hosted** ("hosted on Azure" vs "hosted on Anthropic") and its region before the pilot. |
| **Marketplace access.** Claude on Foundry is bought through the Azure Marketplace, and some subscription/tenant types cannot buy Marketplace offers. | Check on the new pay-as-you-go subscription in the first story, before any code. Azure OpenAI is the fallback, with no Marketplace step. |
| **Spring AI ↔ Foundry wiring is unverified.** Spring AI's Anthropic module calls Anthropic's API; whether it exposes the SDK's Foundry backend is not confirmed. | Spike it first (½ day). Fallback: call the official Anthropic Java SDK directly (it has a documented Foundry backend) behind a small interface — the same amount of code. |
| **Cost runaway.** | §7: quota, `max_tokens`, its own budget alert, kill switch. |
| **Prompt injection** | Low: the only input is the user's own brief, the model has no tools, and the output is validated data, never executed. |

## 10. Effort

| Story | Days |
|---|---|
| Spike: Foundry/Marketplace access on the subscription + Spring AI → Foundry call from template-service | 1 |
| `ai.bicep`: Foundry resource and model deployment, opt-in (off by default), managed identity role, budget alert | 1 |
| template-service: `drafts/generate` endpoint, JSON schema, prompt, library grounding, validate + one repair round, quota, cost logging | 3–4 |
| mc-templates: "Draft with AI" dialog, draft loaded unsaved into the grid, "AI draft" banner | 2–3 |
| Eval set (15–20 briefs + checks) and one model comparison run | 2 |
| **Total** | **~9–11 days — one sprint** |

## 11. Suggested decision

1. Approve the **spike** (1 day, ~€1 of tokens). It settles the two unknowns: Marketplace access and Spring AI on Foundry.
2. If it passes: build it in **one sprint**, behind the kill switch, on **Claude Opus 5.5**, with a **€20/month AI budget** and a per-user quota.
3. After the pilot month: run the eval on Sonnet 5.5 / Haiku 5.5 / GPT-5 mini and switch if one holds the quality.

**Expected running cost at pilot: ~€10/month on top of today's estate.**

## 12. As built (2026-12-08)

Where the build departed from the plan above:

- **The Anthropic Java SDK, not Spring AI.** `anthropic-java` + `anthropic-java-foundry` 3.18.0 with an Entra token from `azure-identity`. Spring AI's Anthropic module wraps the same SDK. Using the SDK directly removed one of the spike's two unknowns.
- **No repair round.** The model answers through structured output (a JSON schema built from a Java record), so the shape is guaranteed. The service then repairs in code: it drops forward dependencies, clamps negative offsets and names untitled rows. It runs the save rules and returns warnings. A draft that still fails is a 502, not a second paid call.
- **The quota is a Postgres ledger** (`assistant_usage`, migration V2). An in-memory count would reset on every scale-to-zero cold start. The limits are 10 a person a day, 20 a day in all and 40 a month, which comes to about €19.
- **Region: `swedencentral`, Global Standard only.** That is the one European option for Claude on Foundry. There is no EU data zone, so requests may be processed outside the EU (risk table, §9). The brief sheet tells planners to leave client names out.
- **Deployment is a separate template**, `bicep/ai.bicep`, because it accepts the Marketplace offer. How to deploy it is in runbook §8.3.

---

Sources: Azure retail prices API (`prices.azure.com`, service "Foundry Models", Sweden Central, Data Zone meters, read 2026-12-08); Anthropic model pricing (standard API rates, which Foundry bills); [Spring AI 2.0.0 GA announcement](https://spring.io/blog/2026/06/12/spring-ai-2-0-0-GA-available-now/); [Spring AI 2.0 Anthropic chat reference](https://docs.spring.io/spring-ai/reference/2.0/api/chat/anthropic-chat.html); `mc-template-service` `V1__baseline.sql`; `platform-architecture.md` (AI section) and `sprint-plan.md` (Epic E8).
