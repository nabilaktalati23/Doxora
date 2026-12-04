# Doxora architecture

The architecture of Doxora is described in one place so that it cannot drift: [the development roadmap](DOXORA_DEVELOPMENT_ROADMAP.md). This file is only a map to it. If the two ever disagree, the roadmap is correct and this file is stale.

## Where to look

| Need | Go to |
|---|---|
| Shape of the system, mobile responsibilities | [Section 8, Target architecture](DOXORA_DEVELOPMENT_ROADMAP.md#8-target-architecture) |
| Engine interfaces (`DocumentRepository`, `PageDetector`, `ImageProcessor`, `PdfEngine`, `OcrEngine`) | [Section 8.3](DOXORA_DEVELOPMENT_ROADMAP.md#83-engine-interfaces-the-seams-that-make-the-plan-safe) |
| Local storage layout | [Section 8.4](DOXORA_DEVELOPMENT_ROADMAP.md#84-local-storage-layout) |
| Target repository layout | [Section 8.6](DOXORA_DEVELOPMENT_ROADMAP.md#86-target-repository-layout) |
| Product principles (offline-first, privacy-first) | [Section 4](DOXORA_DEVELOPMENT_ROADMAP.md#4-product-principles) |
| Approved visual identity | [Section 7](DOXORA_DEVELOPMENT_ROADMAP.md#7-approved-visual-identity) and `design-preview/tokens/doxora.tokens.json` |
| Open technical decisions | [Section 13](DOXORA_DEVELOPMENT_ROADMAP.md#13-unresolved-technical-decisions) |
| Dependencies: approved, candidates, rejected | [Section 14](DOXORA_DEVELOPMENT_ROADMAP.md#14-dependency-register) |

## Decision records

A change to the architecture, a dependency family or a user-visible behaviour is recorded as a decision record in [`decisions/`](decisions/), one file per decision, named `NNNN-short-title.md`. Start from [`decisions/0000-template.md`](decisions/0000-template.md).

Section 13 of the roadmap lists what is still open. When a decision is made, its register entry is marked DECIDED with a link to its record ([section 9.5](DOXORA_DEVELOPMENT_ROADMAP.md#95-decision-records)). The Phase 4 spikes produce the first records.

## Keeping this file current

Keep it short. When a decision record changes the architecture, update section 8 of the roadmap first, then add a line here only if the map changed.
