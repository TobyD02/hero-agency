# 29. Area maps

**Goal:** the map looks the scale of what the agency watches, and changes when it moves.

**Done when**

- There is a map for each size, and at a glance each reads as its scale, without its title:
  - **Neighbourhood**: a few streets, separate houses with gardens, a park.
  - **District**: many small blocks, a main road, a school or square, a railway.
  - **City**: a dense mesh of streets, a centre of big buildings, a river with bridges, parks, a ring road.
  - **Region**: a city as one built-up patch, towns, fields, woods, hills and roads joining them.
  - **Country**: a whole coastline in the sea, towns as marks by size, mountains, main roads.
- Maps are data in `content/maps/`: land, as now, and layers of shapes and lines on it, named by kind. The
  colours and widths for each kind are the panel's. Repeated things, such as houses, may be made by code
  from a few numbers, but come out the same every time.
- Call dots stand out clearly on every map, at each colour they take, and dots stay the size they are.
- Every map says where the one before it lies inside it, all on land. When the agency moves, open calls and
  those due to come back are moved to match, so each is still on land and in the same place in the world.
- The panel redraws the map only when it or its bounds change, not shape by shape every frame.
- Without LÖVE, tests check for every map that calls find a spot on land, that the one before fits on its
  land, and that open and returning calls are moved.
- The PR has a screenshot of each map, taken in the game at 1280x720 with some calls open.

**Read:** `DESIGN.md` Headquarters and size, The agency screen; `ARCHITECTURE.md` on `agency/`.

**Likely files:** `game/content/maps/`, `map_panel.lua`, a new module for drawing the layers, `campaign.lua`,
`agency.lua`, `call_generator.lua`, `agency_scene.lua`.

**Out of scope:** zooming or panning the map, sprites, calls placed by their kind, buildings of other agencies.

**Decisions**

- Maps are 800 by 400, the panel's shape, rather than the old 800 by 600, which left wide margins. Calls in older saves are squeezed to fit.
- Each map shows the one before at its place (the neighbourhood's main street is part of the district's main road, the city's river crosses the region), but not redrawn in detail.
- No labels or scale bar on the maps.
- Calls are picked evenly over the land's area, at least 20 units in from the map's edges.
- The city's river is real water, which calls avoid. The region's and country's rivers are too thin for that and are only drawn.
- Country towns are square marks, so that they don't look like calls, and the country's small islands have no calls.
- Dots have a dark halo to stand out; their size is unchanged.
