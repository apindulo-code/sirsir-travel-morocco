---
name: sirsir-firebase-security-audit
description: Perform a read-only security review of SirSir Firestore rules for ownership, validation, privilege escalation, data exposure, and resource-abuse risks.
---

# SirSir Firebase security audit

Use this skill to review `firestore.rules`, related data models, authentication flows, and emulator tests. The task is an audit unless a separate change request explicitly asks for remediation.

## Audit checklist

1. **Default behavior:** Confirm unmatched paths are denied. Identify broad wildcard matches and overlapping allow expressions.
2. **Identity and ownership:** For each user-owned document, verify reads, creates, updates, and deletes are scoped to the authenticated owner or a separately verified trusted role.
3. **Authority source:** Never trust client-writable fields such as `role`, `isAdmin`, `ownerId`, or `uid` as proof of authority. Verify trusted token claims or immutable ownership.
4. **Create/update parity:** Check that updates cannot bypass create-time validation or change immutable identity/ownership fields.
5. **Field validation:** Check allowed keys, required keys, types, string lengths, numeric bounds, list/map sizes, and timestamp constraints where appropriate.
6. **Data separation:** Remember rules grant access to whole documents, not individual fields. Identify documents mixing public content with private email, phone, address, or account data.
7. **Query behavior:** Verify actual client queries can prove the rule predicates for all potential results. Rules do not filter unauthorized documents.
8. **Resource abuse:** Identify unbounded arrays/maps, unrestricted writes, and avoidable high-cost access patterns.
9. **Business behavior:** Confirm legitimate public destination/news content remains readable without mandatory login where intended by the product.
10. **Tests:** Map each material finding to an emulator test, including negative cases for unauthorized access and invalid updates.

## SirSir-specific constraints

- Preserve optional registration and anonymous browsing for public travel information.
- Do not weaken existing user-data ownership checks to make a query pass.
- Do not make private user data public.
- Do not introduce a hardcoded administrator email or client-controlled admin flag.
- Treat current production rules and data as protected. Do not deploy, edit Firebase Console settings, or make production writes during an audit.
- Do not change IAM, Workload Identity Federation, service accounts, billing, SMS configuration, or authorized domains.
- No credentials or secrets may be requested, copied, logged, or committed.

## Reporting severity

Use these levels:
- **Critical:** unauthorized private-data access, privilege escalation, or broad write access.
- **High:** ownership bypass, role manipulation, or major validation bypass.
- **Moderate:** sensitive field exposure, inconsistent validation, or materially unsafe query behavior.
- **Low:** bounded integrity or resource-limit gaps with limited impact.
- **Informational:** hardening opportunity without a demonstrated exploit path.

For each finding include the affected path, relevant rule condition, realistic impact, confidence, and a specific remediation idea. Separate confirmed vulnerabilities from assumptions and missing evidence. Do not produce a numeric security score without a defined, reproducible scoring rubric.

## Required verification

- Read the complete rules file and relevant client call sites before concluding.
- Prefer Firebase Emulator tests; never substitute production writes for tests.
- Record the exact test command and result. If emulator execution is unavailable, label the audit as static-only.
- Re-run the relevant emulator tests after any approved rule change.

## Upstream reference

This checklist is informed by Google's `firebase/agent-skills` security-rules-auditor guidance and adapted for SirSir's existing data model and product constraints. It is not a certification or guarantee of security.
