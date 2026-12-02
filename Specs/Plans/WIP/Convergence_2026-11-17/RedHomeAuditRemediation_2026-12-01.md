# RedHome ecosystem audit remediation

**ACTIVE · planned 1 December 2026 on local `1448806` with published #240 evidence reviewed**

RedHome owns the audit routing, shared guidance and evidence index. The engine and native products own their changes and qualification. Keep the archived convergence item and evidence identities when routing the active audit. Review the current published main, receiving plan, and owning spec before changing a status. [Cross-repository remediation](EcosystemAuditRemediation_2026-12-01.md) · [Convergence queue](../../Done/Convergence_2026-11-17.md#implementation-queue) · [Published #240 evidence](https://github.com/RedSalamanders/RedHome/pull/240)

On 2 December, the shared CI pin and RedMonitor audit reached their recorded acceptance. The convergence ledger separately records RedSalamander's D25 acceptance. RH-01–RH-06 below retain their own checks. [Published pin and convergence evidence](https://github.com/RedSalamanders/RedHome/pull/244) · [D25 evidence](../../Done/Convergence_2026-11-17/DeferredTests.md#d25-portable-launcher-acceptance) · [RedMonitor closeout](../../../../../RedMonitor/Specs/Plans/Done/EcosystemAuditRemediation_2026-12-01.md)

## RH-01 Make RedHome validation reproducible

- [ ] Verify the documentation validator's clean detached engine binding against `.ci/project.json`. Use the reviewed pin and the documented sibling layout. Keep the reusable engine sibling and the pin checkout as distinct roles. Confirm `validate.ps1 -CheckSiblings` works from a fresh layout, and that a wrong engine pin still gives the actionable refusal.
- [ ] Check internal and sibling references with the existing validator. Verify the small set of converted first-party web links with a bounded read-only check on their committed ref and target. Decide any automated web-link scope independently with the validator owner. Preserve offline validation for local files and avoid broad external link crawling.
- Record wrong-pin and missing-sibling fixture results separately from a complete validation pass. [Root validator](../../../../validate.ps1) · [Link handling](../../../../Tools/WikiValidation.psm1)

## RH-02 Reconcile each register row with what it owns

- [ ] **B-05 and H-19.** Verify which products and packages must ship `SettingsStore.schema.json`, including the absent RedPrism schema and RedTilde's existing root placement. Carry compatibility aliases where specified. Audit actual swap-chain owners and supported HRESULTs, and keep standalone D2D targets and SDK receiving pins explicit.
- [ ] **G-01 and G-07.** Record the successful past pin alignment and Static adapter adoption. Link the completed standalone import repair and receiving pin wave to their source-bound ledger entry. Keep failed ARM64 runtime evidence in the ledger with the correct native source.
- [ ] **H-09 and CV-5-07.** Keep JSON5/BOM adoption, each product's permitted values, and finite-value violations separate. Public restore parameters were explicitly preserved. Inspect shared helper use, parity and exact pending clean-restore evidence to decide what remains.
- [ ] **C-11 and D25.** Record the evaluated CRT choices and purpose of the RedXe launcher and AV camera helpers. Preserve D25's existing RedSalamander bootstrap and production acceptance scope.
- [ ] **D21 and the Ghostty gate.** Preserve #435's missing exact pre-merge native receipt as a named exception. Keep #472's ZIP failure, #474's settings child failure, and newer #478 replay as separate source-bound results. Route the Ghostty advisory discrepancy to the exact terminal lock and publication contract, including the authorized disposition.
- Each adjusted row should identify the owning spec, exact accepted change, and replay for each open result. Keep implementation, eligible D21 deferral, and production qualification visible. [Divergence register](../../Done/Convergence_2026-11-17/DivergenceRegister.md) · [D21](../../Done/Convergence_2026-11-17.md#decided) · [Evidence ledger](../../Done/Convergence_2026-11-17/DeferredTests.md)

## RH-03 Refresh stale wiki facts and normalize portable references

- [ ] Update RedTilde's version and status from its tag and capability record. Check other product and engine facts against current owners. Prefer stable owner routes for current guidance and preserve exact immutable commits where they support historical evidence.
- [ ] Replace references that will break when a WIP plan moves with a stable owner or index route. Remove machine-specific write-location examples from shared guidance where a generic policy reference is enough. Keep authorized write boundaries and approved locations owned by the relevant contract.
- Verify amended articles, relative links and any new committed GitHub targets. [Wiki index](../../../../wiki/Index.md) · [Architecture](../../../../wiki/Ecosystem-Architecture.md) · [Working from RedHome](../../../../wiki/Working-From-RedHome.md)

## RH-04 Correct eight shared skill and reference gaps

| Skill or reference | Change and check |
| --- | --- |
| Modern C++ style | Reconcile the documented public/private member naming and header filters with the actual six root configs. Reflect confirmed enforcement and what still needs the CI-04 lane. [Style reference](../../../../.agents/skills/modern-cpp-windows/references/cpp-style.md) |
| Spec workflow | Update the six command maps for the current spec and skill validators. Remove stale presence and ownership claims. [Repository facts](../../../../.agents/skills/spec-workflow/references/repository-facts.md) |
| Performance resources | Reconcile the RedSalamander paired entrypoint and hosted benchmark statement against the actual scripts and the test-evidence skill. Distinguish availability from validated receipt. [Performance resources](../../../../.agents/skills/performance-resources/SKILL.md) |
| WIL and modern C++ | Correct the current DxUi COM ownership example and RedSalamander include-guard status. Keep established ownership guidance and use precisely scoped examples. [WIL RAII](../../../../.agents/skills/wil-raii/SKILL.md) |
| Native build | Verify intermediate output, ASan Debug layout, launcher exception, argument and validator facts against the actual project entrypoints. Move mutable command details to the owner rather than copying all parameters. [Native build](../../../../.agents/skills/native-build/SKILL.md) |
| Crash dumps | Correct owner-specific exit kinds, directory naming, probe switches and worker/reporting differences. Preserve current per-app contracts and pinned source references used as evidence. [Crash dumps](../../../../.agents/skills/crash-dumps/SKILL.md) |
| App settings | Preserve RedXe nested unknown and incompatible handling details and record RedPrism's schema state. Link the actual policies rather than claiming universal support. [App settings](../../../../.agents/skills/app-settings/SKILL.md) |
| Test evidence | Reconcile RedPrism and RedMonitor profile and suite coverage and replace stale RedSalamander current pointers with the live scope/evidence owners. [Test evidence facts](../../../../.agents/skills/test-evidence/references/repository-facts.md) |

- [ ] Check the refreshed skill facts against all affected mains and run the existing skill shape, pointer and example validators. Exercise read-back if discovery or routing changes. [Skill catalog](../../../../wiki/Skill-Catalog.md)

## RH-05 Keep the active evidence queue concise

- [ ] Create a small open-obligation view keyed by owner and exact input scope. Relocate completed chronology only when its source identity, receipts, failed verdicts and inbound anchors remain accessible. Keep immutable archive links where needed and avoid asserting completion from migration of text.
- A reader must be able to locate the active item, its next receipt and the earlier run from the current queue. [Convergence plan](../../Done/Convergence_2026-11-17.md) · [Test ledger](../../Done/Convergence_2026-11-17/DeferredTests.md)

## RH-06 Report workspace freshness and hosted evidence explicitly

- [ ] Add a read-only comparison of local HEAD and the available upstream refs and report their freshness. If authoritative live comparison is requested, query it without switching, fetching into, or rewriting the checkout automatically. Treat last-known `ci-state` and current hosted run conclusion as distinct facts.
- Verify synced, ahead, behind, diverged, absent/stale refs, offline, and a `ci-state` run that finished after the snapshot. Distinguish branch count and worktree inventory from an instruction to prune. Preserve the existing `-Harness` comparison of public command variants. [Workspace status command](../../../../Tools/Get-WorkspaceStatus.ps1)

## Closeout

- [ ] Resolve the RedHome rows and link each exact product and engine receiving plan from the shared remediation. Run documentation validation with the matching engine and sibling layout. Keep reviewed product evidence and newer run conclusions attributable to their owners. Merge durable changes into the appropriate policy and skill files, then archive this execution record with its provenance.
