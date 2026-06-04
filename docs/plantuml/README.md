# Wasteless PlantUML diagrams

## Files

| File | Contents |
|------|----------|
| `wasteless_diagrams.puml` | All figures (1–16, plus schema Figures 23–24) |
| [`../use-case-diagram.md`](../use-case-diagram.md) | **Full merged use case model** — overview, constraints, Mermaid diagram |
| [`../firestore-schema.md`](../firestore-schema.md) | Full Firestore tables, fields, and relationships (Markdown) |
| [`../firestore-schema.docx`](../firestore-schema.docx) | Same content as Word document (for thesis/report) |

Each diagram is wrapped in `@startuml` / `@enduml` — copy **one block at a time** to render.

## How to render

### Online
1. Open https://www.plantuml.com/plantuml/uml/
2. Paste one `@startuml` … `@enduml` block
3. Download PNG or SVG

### VS Code / Cursor
1. Install extension **PlantUML** (jebbs.plantuml)
2. Install Graphviz if prompted (`brew install graphviz` on Mac)
3. Open `wasteless_diagrams.puml`, place cursor inside a diagram, run **Preview Current Diagram**

### Command line
```bash
# Install PlantUML + Java + Graphviz, then:
plantuml -tpng docs/plantuml/wasteless_diagrams.puml
```

## Report figure mapping

| Figure | Diagram name in file |
|--------|----------------------|
| 0 | Figure00_UseCase_SystemOverview |
| 0b | Figure00b_UseCase_FullAppCombined — merged three actor diagrams + checkout/cart/location includes |
| 1 | Figure01_UseCase_BusinessOwner |
| 2 | Figure02_UseCase_Customer |
| 3 | Figure03_UseCase_Charity |
| 4 | Figure04_Activity_ProductionRecommendation |
| 5 | Figure05_Activity_SurplusHandling |
| 6 | Figure06_Activity_CustomerPurchase |
| 7 | Figure07_Activity_EndOfDayFeedback |
| 8 | Figure08_Sequence_DailyRecommendation |
| 9 | Figure09_Sequence_EndOfDayAggregation |
| 10 | Figure10_Sequence_DiscountedPurchase |
| 11 | Figure11_Activity_DonationSurplus |
| 12 | Figure12_Sequence_SystemLearning |
| 13 | Figure13_State_FoodItemLifecycle |
| 14 | Figure14_ClassDiagram |
| 15 | Figure15_Components |
| 16 | Figure16_Deployment |
| 23 | Figure23_DatabaseSchema |
| 24 | Figure24_FirestorePhysicalSchema |

For **all collection fields in one document**, use [`docs/firestore-schema.md`](../firestore-schema.md).

Figures 17–22 in the report are **UI screenshots** from the app (dashboard, checkout, registration, surplus screen) — export those from the emulator, not PlantUML.
