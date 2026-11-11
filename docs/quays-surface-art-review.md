# Quays dock surfaces — 11 November 2026

The user requested other art improvements that do not depend on Claude's hooks, retaining the current models and style and showing before/after stills. This pass treats the existing Quays surfaces only. It adds no props or model topology and changes no gameplay-owned file.

The current district surface system now supports the Quays. Existing dock and warehouse cargo markers locate the working areas in each generated layout. Dark brine soaking is strongest there; broken dull salt rims stay restrained, while brackish wall staining fades below knee height. Existing plank joints and stock colour remain visible. The first pale salt trial was reduced after visual review because it read as a cloudy coating.

The existing opaque surface shader and PBR lighting remain authoritative. The new branch is selected only for Quays-local material copies. Saltmarket, Tanners' Row and the Shambles keep their previous branches; other districts keep the shared source finish. Local materials still follow the existing rain setting. The Quays receives no new workplace prop node.

## Evidence

`C:/Users/irarm/Documents/Corvasse-review/quays-surfaces-2026-11-11/comparison.html`

Four matched pairs show the actual seed-4243 harbour quay at close and raid-camera distances, dry and with the existing rain-driven wet-surface setting. The wet views compare surface response, not a changed atmosphere. Camera, lighting, layout and equipment are shared. The pre-edit art script and shader are saved beside the captures; the renderer restores those exact sources inside the baseline review process. Both final GPU logs are clean. Before/after raid views were shown before committing.

## Validation

`quays_surface_art`, `district_surfaces`, `wardrobe`, `smoke`, `raid` and `scripts` (223 loaded) passed. The focused test checks two Quays layouts and an untreated Weavers' Steps control: original mesh vertices and instance buffers/counts, actor meshes/materials, collision shapes and navigation sources, the already baked navigation mesh, private material ownership, loading-site data and dry/wet/dry updates. The existing district test also verifies all three earlier district treatments. The broader wardrobe/smoke/raid suites retain resource shutdown warnings; the focused run and final GPU renders have no resource-leak warning.
