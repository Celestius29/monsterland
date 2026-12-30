# Feature checklist

The plan for the expansion, by milestone. **Done** means built, connected to the game and tested.
**Part** means some of it is done, with the rest named. **Open** means not started.

The loop everything serves: explore, discover, capture, bond, train, evolve, craft, build, trade,
explore further.

## First: the opening

Takes priority over everything below. The first five minutes must be a pleasure. A new player makes a
traveller, meets a mentor, chooses a starter, learns to move and fight, befriends a wild creature, gathers,
cooks, visits a village and sets out.

| Part | Feature | State |
| --- | --- | --- |
| 1 | Audit | Done |
| 2 | Traveller: body, face, hair, clothes, hands; creation screen; saved | Done |
| 2 | Movement: walk, jog, sprint, crouch, jump, land, roll, swim, foot placement, blending | Done, except climbing and carrying |
| 2 | Barber and tailor | Part: change your look from the pause menu; people for it come with villages |
| 3 | Light, heavy, combination, running and retreating blows; dodge, guard, parry, stagger, knockback | Done, except finishers |
| 3 | Weapon sets: blade, dagger, axe, hammer, staff, bow, fists. Hits follow the weapon | Done |
| 3 | Creature attacks by body and element, wind-up, commitment, recovery | Done |
| 4 | Senses, aggression profiles, pursuit limits, searching, turn-taking, wolf variants, regional levels | Done |
| 5 | Mentor; starter choice of Cindlet, Mossling or Rillet; first capture with a safeguard; fairer odds | Open |
| 6 | Tutorial in nine stages: pause, skip, review, saved | Open |
| 7 | Recorded sound by biome, surface, water and creature; water that differs by place | Open |
| 8 | Ingredients, stations, recipes, cooking, effects, treats | Open |
| 9 | Testing and polish, performance | Open |

## 1. Audit and foundation

| Feature | State |
| --- | --- |
| Inventory of systems, in DEVELOPMENT_LOG.md | Done |
| Stable baseline, all tests passing | Done |

## 2. Visual upgrade

Detailed, realistic 3D fantasy. Never voxels or blocks. RTX 5070 8 GB laptop, 1080p, about 60 FPS.

| Feature | State |
| --- | --- |
| Terrain: hills, valleys, mountains, cliffs, dunes, lakes, rivers, caves, slope-aware materials | Done |
| Trees, grass, flowers, ferns, roots, logs, desert and snow plants | Done |
| Mushrooms, reeds, glowing plants, fossils | Open |
| Waterfalls, mountain lakes, coast detail, arches, crystal caverns | Open |
| Physically based materials, water, sky, clouds, day and night moods, mist, soft shadows | Done |
| Creatures: fur, feathers, wet skin, stone, bark, ice, living eyes, natural anatomy | Done for all 38 bodies in the game; new species follow |
| Creature animation: idle, walk, run, attack, hurt, sleep, eat, play, celebrate, incapacitated, foot placement | Done, except climbing and swimming strokes |
| Graphics presets Low, Medium, High, Ultra | Part: Fast, Balanced, Sharp |

## 3. Elements and creatures

Nine elements with these exact names: Ember, Verdant, Tide, Gale, Terra, Frost, Tempest, Umbral,
Astral. Never Stone, Thunder, Dark or Light.

27 regular species, three per element, each a family of 3 to 5 forms (81 to 135 forms). Forms grow in
a line; the last step may branch into forms that play differently, not only look different.

| Element | Species |
| --- | --- |
| Ember | Cindlet, Ashclaw, Volcaro |
| Verdant | Mossling, Thornkin, Bloomhart |
| Tide | Rillet, Marivex, Abyssail |
| Gale | Zephkin, Skyrill, Tempestrix |
| Terra | Pebblit, Dustram, Terragorn |
| Frost | Frostuft, Glacielle, Rimehorn |
| Tempest | Voltkit, Stormlynx, Thundrake |
| Umbral | Gloamling, Umbraclaw, Noctyrr |
| Astral | Lumibud, Solaryn, Aurorion |

| Feature | State |
| --- | --- |
| Nine elements everywhere (data, combat, interface, effects), with old saves migrated | Done; own sounds are open |
| Data-driven advantage table with neutral pairs, explained in the interface | Done |
| Status effects, wards, passives, lingering ground | Done |
| 27 species with own silhouette, habitat, behaviour, stats, growth, active and passive abilities, loot, capture difficulty, rarity | Part: 18 of 90 forms, in 8 of 27 families. Two families are complete: Sproutfawn, Thornkin, Bramblehart and Snowcalf, Drifthorn, Rimehorn. The other 72 are designed in `tools/creature_catalogue.py` and need models |
| Evolution data: level, bond, items, surroundings, quests, exposure, stones; choice of branch | Part: level, bond, stones, place, hour and branches work; quests are open |
| Nine stones: Emberstone, Verdantstone, Tidalstone, Galestone, Terrastone, Froststone, Tempeststone, Umbralstone, Astralstone. They skip the level, never the eligibility, and add no stats | Done; Astralstone and Tempeststone have no source until their creatures arrive |
| Stones from rare sources at 0.5 to 1 %, configurable; also temples, treasure, legendaries, merchants, quests | Part: creature drops |
| Bestiary with rotating models, habitats and progress | Open |

## 4. Capture, loot and ecology

| Feature | State |
| --- | --- |
| Several ways to capture; chance from condition, status, rarity, level and method; never certain | Part: food and charms, with chance from health, level and difficulty; status does not count yet |
| Trust, personalities, commands, following, fighting | Done |
| Companions never die for good: incapacitated, carried or recalled, healed by rest or sanctuary | Part: check and extend |
| Loot tables per species by rarity, with bonus drops, no guaranteed rares, no farming exploit | Done: rolled tables, and overhunted land yields less until it recovers |
| Roaming, feeding, sleeping, socialising, fleeing, hunting, territory, guarding young, weather and time | Part: all but guarding young and weather |
| Spawning by habitat, shore, rock and hour, with population limits, on firm ground only | Done |
| Enemies: Feral Boar, Razor Wolf, Sporeling, Rock Golemlet, Void Wraith, Ember Wasp, Mire Ooze; each with its own tactic | Done |
| Storm Elemental | Part: model and behaviour made; it appears once there is weather |
| Wildlife: red deer, fallow does, two hares, turtle, crow, grouse | Done; fish are open |
| Hazards: Thornvine, Crystal Crust | Open |
| Bosses: Ruin Sentinel, Blight Treant, Abyss Leviathan, beside the Hollow Warden | Open |
| Legendary creatures: own models, abilities, lore, places, hard to win | Open |

## 5. Villages and people

| Feature | State |
| --- | --- |
| Villages by climate, 10 to 25 people each: Greenvale Hamlet, Redpine Outpost, Frostfell Refuge first | Open |
| Ten core professions, each with own look, work, talk and service: Village Elder, Merchant, Blacksmith, Herbalist, Culinarian, Creature Breeder, Farmer, Hunter, Guard, Researcher; then fisher, builder, healer | Open |
| Dress and customs by region: Forestfolk, Highlanders, Coastfolk, Nomads, Northern settlers | Open |
| Travelling Merchant, Explorers' Guild, Umbral Conclave, Astral Order, with reputation | Open |
| Names, personalities, schedules, utility decisions, navigation, talk, arguments, reactions to weather, danger and the player | Open |
| Simple simulation when far away | Open |

## 6. Economy and crafting

| Feature | State |
| --- | --- |
| Item database: id, name, description, category, icon, rarity, stack, uses, value, sources | Part |
| Currency, merchant stock, buying and selling, supply and demand, restocking, reputation, travelling traders, no profit loop | Open |
| Natural, botanical, creature and processed resources, each with its own source | Part |
| Cooking: stations, recipes, quality, combinations, discovery, buffs with limits. Never hunger or thirst | Open |
| Alchemy: distilling, brewing, healing, stamina, resistance, combat, creature healing, cures | Part: one tonic |
| Fragrances: extract, distil, blend, bottle, trade; eight profiles; tastes of people and creatures | Open |
| Paint from pigments, resin and oil; custom colours, palettes, finishes; a crafted resource, not free | Open |

## 7. Building and farming

| Feature | State |
| --- | --- |
| Snapping, rotating, preview, checks | Done |
| Free placement, height, moving, surface snapping, no floating or overlapping pieces | Open |
| Foundations, roofs, doors, gates, furniture, storage, lighting, decoration | Part: 13 pieces |
| Paint, material variants, saved configurations | Open |
| Farming: soil, seeds, water, growth, harvest variation, flowers, herbs, berries | Open |

## 8. Exploration

| Feature | State |
| --- | --- |
| Ruins, bridges, watchtowers, abandoned settlements, hidden structures | Open |
| Nine elemental temples with own architecture, puzzles, lore, rewards and guardians | Open |
| Chests: common, uncommon, rare, ancient, elemental, legendary; hidden, locked, puzzle; never refill on reload | Open |
| Dungeons with rooms, traps and bosses | Open |
| Fishing, mining tiers, treasure maps, puzzles | Open |
| Riding: faster, swimming, gliding, climbing | Open |
| Main, side, village, creature, exploration and temple quests; the Worldroot and the Hollow Warden | Part: 11 goals and the Warden |
| Sanctuary: store, care for and breed companions; balanced inheritance | Part: nest and genes |

## 9. Interface, sound and onboarding

| Feature | State |
| --- | --- |
| Wayfarer's Sanctuary: caretaker, choice of Cindlet, Mossling or Rillet, bonding scene | Open |
| Gentle tutorial for 13 basics, which can be read again | Part |
| Screens: collection, details, evolution, breeding, journal, map, cooking, alchemy, fragrance, building, merchant, talk, sanctuary | Part |
| Controller-friendly navigation, tooltips | Open |
| Weather: clear, rain, heavy rain, fog, thunderstorm, snow, wind, clouds; affects light, sight, sound, creatures and people | Open |
| Sound for climates, villages, creatures, crafting; distance and surroundings | Part |
| Dodging, blocking, distinct combat roles, telegraphs | Part |

## 10. Testing and polish

| Feature | State |
| --- | --- |
| Versioned saves with migration, checks, backup and recovery | Done: older worlds are converted step by step |
| Tests for creatures, evolution, loot, people, economy, crafting, building, saves | With each milestone |
| Performance measured in villages, forests and fights | Part: meadow with 20 creatures, 95 FPS on Balanced, 75 to 85 on Sharp |
| New Windows build | Open |

Afterwards: co-op with an authoritative host.
