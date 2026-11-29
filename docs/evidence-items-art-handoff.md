# Evidence item art — handoff for Claude

Three standalone scenes replace the shared scroll silhouette in review. The item catalogue and gameplay have not been edited. Please change only the `model` field for the existing entries in `scripts/items/item_data.gd`:

| Existing item ID | Set `model` to | Visual |
| --- | --- | --- |
| `poppy_ledger` | `res://assets/items/evidence/poppy_ledger.scn` | Bound medical ledger, leather spine, label and poppy mark |
| `treasury_statement` | `res://assets/items/evidence/treasury_statement.scn` | Broad folded Commission statement with writing and wax seal |
| `postern_orders` | `res://assets/items/evidence/postern_orders.scn` | Narrow folded field dispatch, tied and sealed |

The existing keepsake defaults give these scenes white tint and zero model rotation; no `tint` or `model_rot` field is needed. Keep the IDs, evidence links, source, words, rewards, inventory and interaction logic as they are. `ItemModel.build` will load the scenes through the existing model path and fit them into `ItemView`; no runtime art hook is required. The ledger and orders contain an invisible `PreviewFitBounds` mesh, which the existing `ItemModel._fit` includes in its bounds so the fixed icon camera does not clip them. It has no visible geometry, collision or light.

## Matched views

The real `inspect_view.gd::open` screen and `ItemView` were used at 1600×900. Each before/after pair keeps the same ID, text, camera and object angle; the after model was inserted directly into the live widget because the immutable catalogue is not edited. Both fronts and backs were reviewed. The before icon is from the real `ItemView.icon` baker; the directly loaded after icon uses the same `ItemView` stage and fixed icon camera. A separate in-memory resource takeover exercised the **actual** inspect and `ItemView.icon` paths with the new packed scenes, and its 64/128 px images were pixel-identical to those after icons.

- Ledger: [before](art-reviews/evidence-items/poppy_ledger-before-full.png) / [after](art-reviews/evidence-items/poppy_ledger-after-full.png) / [reverse](art-reviews/evidence-items/poppy_ledger-after-reverse.png) / [64 px](art-reviews/evidence-items/poppy_ledger-after-actual-64.png) / [128 px](art-reviews/evidence-items/poppy_ledger-after-actual-128.png).
- Statement: [before](art-reviews/evidence-items/treasury_statement-before-full.png) / [after](art-reviews/evidence-items/treasury_statement-after-full.png) / [reverse](art-reviews/evidence-items/treasury_statement-after-reverse.png) / [64 px](art-reviews/evidence-items/treasury_statement-after-actual-64.png) / [128 px](art-reviews/evidence-items/treasury_statement-after-actual-128.png).
- Orders: [before](art-reviews/evidence-items/postern_orders-before-full.png) / [after](art-reviews/evidence-items/postern_orders-after-full.png) / [reverse](art-reviews/evidence-items/postern_orders-after-reverse.png) / [64 px](art-reviews/evidence-items/postern_orders-after-actual-64.png) / [128 px](art-reviews/evidence-items/postern_orders-after-actual-128.png).

All PNGs, including before icons and the direct-scene icon comparison, are under `docs/art-reviews/evidence-items/`. The background is a diagnostic screen, not a captured campaign playthrough. The item preview was opened with real IDs; no item was awarded or consumed.

## Validation and limitation

- `tools/render_evidence_item_review.gd` passed on Godot 4.7.2 Forward+: all three scenes loaded, carried no collision objects or lights, retained the original catalogue data, and rendered nonblank, unclipped fronts/reverses and 64/128 px icons. The direct-scene run's log contains no script or renderer errors.
- `tools/check_evidence_items_icon.gd` passed the actual `ItemModel.build`, inspect and icon-baker checks through a process-local `Resource.take_over_path` of the existing scroll path, restoring the original resource after each item. The icon pixels matched the direct-scene renders exactly at both sizes. This diagnostic's FBX-path takeover caused repeated renderer `Parameter "material" is null` warnings; it exercises an artificial FBX restyle path that the real `.scn` paths will not use, but the source of the warnings was not independently established. Rerun real inspect and icon checks after Claude wires the actual `.scn` paths and confirm a clean renderer log.
- Test logs: `C:/Users/irarm/Documents/Corvasse-review/evidence-items-export.log`, `evidence-items-review.log` and `evidence-items-icon.log`. The temporary campaigns used isolated save paths.

Reproduce the direct review **before the catalogue handoff is applied** with `godot --path . --resolution 1600x900 -s res://tools/render_evidence_item_review.gd`; the baseline assertion expects the old scroll paths. `tools/export_evidence_items.gd` regenerates the three supplied scenes from the existing `art_parts.gd` primitives.
