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
| 2 | Movement: walk, jog, sprint, crouch, jump, land, roll, swim, foot placement, blending | Done, with recorded gaits, sidesteps and ledge climbing. Carrying objects in the arms is open |
| 2 | Barber and tailor | Part: change your look from the pause menu; nobody in the hamlet does it yet |
| 3 | Light, heavy, combination, running and retreating blows; dodge, guard, parry, stagger, knockback | Done, with finishing blows |
| 3 | Weapon sets: blade, dagger, axe, hammer, staff, bow, fists. Hits follow the weapon | Done |
| 3 | Creature attacks by body and element, wind-up, commitment, recovery | Done |
| 4 | Senses, aggression profiles, pursuit limits, searching, turn-taking, wolf variants, regional levels | Done |
| 5 | Mentor; starter choice of Cindlet, Mossling or Rillet; first capture with a safeguard; fairer odds | Done |
| 6 | Tutorial in nine stages: pause, skip, review, saved | Done |
| 7 | Recorded sound by biome, surface, water and creature; water that differs by place | Done, except rain and thunder, which come with weather. The mix has not been judged by ear |
| 8 | Ingredients, stations, recipes, cooking, effects, treats | Done: 34 dishes on seven kinds of station |
| 9 | Testing and polish, performance | Part: every suite passes; frame rate, a full play-through by hand and dark house interiors are open |

## Asked for on 2026-12-31

| Feature | State |
| --- | --- |
| Better land: plains, ranges, river valleys, tall cliffs, no pits in level ground | Done, for new worlds |
| Coal and charcoal, torches, a furnace with fuel | Done |
| Seven-element chart with exact tiers, physical and elemental damage apart, status rules, resistances, surroundings, words on screen | Done; storm and volcanic bonuses wait for weather and such ground |
| Better human movement and fighting | Done: recorded walk and run, two-handed work, ledges, late dodges, finishing blows |
| 27 families and 102 forms with exact names, each family with its own kind of body | Part: 102 of 102 forms. Ember, Verdant, Tide, Gale, Terra, Frost, Tempest, Umbral and Astral are complete |
| Nine reference sheets, one per element | Open; they will be rendered from the models |
| A guide with everything in the game and photographs of it, `docs/Monsterland_Guide.docx` | Done; make it again when content is added |
| Creative mode for new worlds: flying, no damage, unlimited materials | Done; chosen when the world is made |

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
| Mushrooms, reeds, glowing plants, fossils | Part: mushrooms that can be cooked |
| Waterfalls, mountain lakes, coast detail, arches, crystal caverns | Part: brooks and waterfalls |
| Physically based materials, water, sky, clouds, day and night moods, mist, soft shadows | Done |
| Creatures: fur, feathers, wet skin, stone, bark, ice, living eyes, natural anatomy | Done for all 63 bodies in the game; new species follow |
| Creature animation: idle, walk, run, attack, hurt, sleep, eat, play, celebrate, incapacitated, foot placement | Done, except climbing and swimming strokes |
| Graphics presets Low, Medium, High, Ultra | Part: Fast, Balanced, Sharp |

## 3. Elements and creatures

Nine elements with these exact names: Ember, Verdant, Tide, Gale, Terra, Frost, Tempest, Umbral,
Astral. Never Stone, Thunder, Dark or Light.

27 families, three per element, 102 forms. The names are fixed. Each family has a body plan of its own, and a form
changes in anatomy when it evolves, not only in size. Forms in **bold** are in the game.

| Element | Family | Body |
| --- | --- | --- |
| Ember | **Cindlet**, **Pyremane**, **Solflarion** | Compact fire mammal |
| Ember | **Ashclaw**, **Scorchfang**, **Volcaro**, **Magmara** | Armoured volcanic reptile |
| Ember | **Flarekit**, **Emberlynx**, **Ignivara**, **Pyrosage**, **Infernox** | Insect-like, many-winged |
| Verdant | **Mossling**, **Mossback**, **Elderbloom** | Mossy tortoise |
| Verdant | **Sproutfawn**, **Thornkin**, **Bramblehart** | Antlered woodland animal |
| Verdant | **Vinelet**, **Briarox**, **Verdantyr**, **Grovefather** | Segmented plant serpent |
| Tide | **Rillet**, **Torrusk**, **Abyssail** | River mammal |
| Tide | **Marivex**, **Pelagorn**, **Thalassor**, **Deepmaw** | Long sea serpent |
| Tide | **Droplet**, **Brookfin**, **Reefstrider**, **Leviathide** | Cephalopod of the reef |
| Gale | **Zephkin**, **Galecrest**, **Tempestrix** | Small feathered flier |
| Gale | **Skyrill**, **Cloudrazor**, **Aetherwing**, **Skydrake** | Long-winged glider |
| Gale | **Whiflet**, **Cycloroc**, **Vayurath**, **Stormsoar**, **Aetherion** | Floating, buoyant |
| Terra | **Pebblit**, **Cragback**, **Terragorn** | Armoured four-legged animal |
| Terra | **Dustram**, **Sandmaw**, **Dunecrusher**, **Bastionmaw** | Burrowing desert arthropod |
| Terra | **Shardlet**, **Quartzorn**, **Geolithar**, **Obsidrake** | Living crystal |
| Frost | **Frostuft**, **Hoarfen**, **Glacielle** | Furred arctic mammal |
| Frost | **Snowcalf**, **Drifthorn**, **Rimehorn** | Heavy horned grazer |
| Frost | **Chillbit**, **Cryowolf**, **Borealisk**, **Winterfang**, **Nullglacier** | Many-legged ice hunter |
| Tempest | **Voltkit**, **Stormlynx**, **Thundrake** | Electric feline |
| Tempest | **Sparkit**, **Arcjaw**, **Voltigris**, **Stormrend** | Fast serpent |
| Tempest | **Nimbuspry**, **Tempestrel**, **Fulgarion**, **Squallrend**, **Stormborn** | Floating storm with trailing limbs |
| Umbral | **Gloamwisp**, **Umbraclaw**, **Noctyrr** | Floating wisp |
| Umbral | **Murklet**, **Dreadmaw**, **Vesperax**, **Eclipseon** | Stocky shadow hunter |
| Umbral | **Shadefin**, **Abyssveil**, **Nullmourn**, **Voidreaver** | Long creature of the deep |
| Astral | **Lumibud**, **Solaryn**, **Aurorion** | Small celestial deer |
| Astral | **Starling**, **Astralisk**, **Celesthorn**, **Radiarch** | Owl-like |
| Astral | **Cometlet**, **Nebulyn**, **Galaxion**, **Starlance**, **Cosmiore** | Many limbs, with parts in orbit |

| Feature | State |
| --- | --- |
| Nine elements everywhere (data, combat, interface, effects), with old saves migrated | Done, each with its own sounds |
| Data-driven chart for seven elements, explained in the interface; Umbral and Astral outside it | Done |
| Status effects, wards, passives, lingering ground | Done |
| 27 species with own silhouette, habitat, behaviour, stats, growth, active and passive abilities, loot, capture difficulty, rarity | Part: 102 of 102 forms, in 27 of 27 families, 27 of them complete. `tools/creature_catalogue.py` holds the plan for all 102 |
| Evolution data: level, bond, items, surroundings, quests, exposure, stones; choice of branch | Part: level, bond, stones, place, hour and branches work; quests are open |
| Nine stones: Emberstone, Verdantstone, Tidalstone, Galestone, Terrastone, Froststone, Tempeststone, Umbralstone, Astralstone. They skip the level, never the eligibility, and add no stats | Done; Astralstone and Tempeststone have no source until their creatures arrive |
| Stones from rare sources at 0.5 to 1 %, configurable; also temples, treasure, legendaries, merchants, quests | Part: creature drops |
| Bestiary with rotating models, habitats and progress | Open |

## 4. Capture, loot and ecology

| Feature | State |
| --- | --- |
| Several ways to capture; chance from condition, status, rarity, level and method; never certain | Part: food and charms, with chance from health, level and difficulty, and a safeguard for the first; status does not count yet |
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
| Villages by climate, 10 to 25 people each: Greenvale Hamlet, Redpine Outpost, Frostfell Refuge first | Part: Greenvale Hamlet, with six people. Redpine Outpost and Frostfell Refuge are open |
| Ten core professions, each with own look, work, talk and service: Village Elder, Merchant, Blacksmith, Herbalist, Culinarian, Creature Breeder, Farmer, Hunter, Guard, Researcher; then fisher, builder, healer | Part: elder, merchant, blacksmith, herbalist, cook and farmer in the hamlet, and the creature keeper at the camp. Breeder, hunter, guard and researcher are open |
| Dress and customs by region: Forestfolk, Highlanders, Coastfolk, Nomads, Northern settlers | Open |
| Travelling Merchant, Explorers' Guild, Umbral Conclave, Astral Order, with reputation | Open |
| Names, personalities, schedules, utility decisions, navigation, talk, arguments, reactions to weather, danger and the player | Part: names, tempers, homes, hours, walking between places, talk, fear of danger. Arguments and weather are open |
| Simple simulation when far away | Part: people far off are not posed, and stand where the hour puts them when you return |

## 6. Economy and crafting

| Feature | State |
| --- | --- |
| Item database: id, name, description, category, icon, rarity, stack, uses, value, sources | Part: 170 items with these facts; nine still have no source |
| Currency, merchant stock, buying and selling, supply and demand, restocking, reputation, travelling traders, no profit loop | Part: coins, stock that returns every morning, prices that follow what you buy and sell, no profit loop. Reputation and travelling traders are open |
| Natural, botanical, creature and processed resources, each with its own source | Part: coal, charcoal, food plants and animal parts are in |
| Cooking: stations, recipes, quality, combinations, discovery, buffs with limits. Never hunger or thirst | Done: 34 dishes. Six are known, twenty are found by trying, eight are taught |
| Alchemy: distilling, brewing, healing, stamina, resistance, combat, creature healing, cures | Part: one tonic |
| Fragrances: extract, distil, blend, bottle, trade; eight profiles; tastes of people and creatures | Open |
| Paint from pigments, resin and oil; custom colours, palettes, finishes; a crafted resource, not free | Open |

## 7. Building and farming

| Feature | State |
| --- | --- |
| Snapping, rotating, preview, checks | Done |
| Free placement, height, moving, surface snapping, no floating or overlapping pieces | Part: torches and other small things stand where you put them |
| Foundations, roofs, doors, gates, furniture, storage, lighting, decoration | Part: floors, walls, windows, doorways, stairs, roofs, fences, furniture, chests, torches and seven cooking stations |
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
| Main, side, village, creature, exploration and temple quests; the Worldroot and the Hollow Warden | Part: 39 goals with the lessons, six village tasks and the Warden |
| Sanctuary: store, care for and breed companions; balanced inheritance | Part: nest and genes |

## 9. Interface, sound and onboarding

| Feature | State |
| --- | --- |
| Wayfarer's Sanctuary: caretaker, choice of Cindlet, Mossling or Rillet, bonding scene | Done: Maren and the three starters at her camp |
| Gentle tutorial for 13 basics, which can be read again | Done, and can be read again in the journal |
| Screens: collection, details, evolution, breeding, journal, map, cooking, alchemy, fragrance, building, merchant, talk, sanctuary | Part: map, journal, cooking, furnace, trade, talk, chest, starter and companions are in. Alchemy, fragrance and sanctuary are open |
| Controller-friendly navigation, tooltips | Open |
| Weather: clear, rain, heavy rain, fog, thunderstorm, snow, wind, clouds; affects light, sight, sound, creatures and people | Open |
| Sound for climates, villages, creatures, crafting; distance and surroundings | Done with recordings; judging the mix by ear is open |
| Dodging, blocking, distinct combat roles, telegraphs | Done, with last-moment dodges and finishing blows |

## 10. Testing and polish

| Feature | State |
| --- | --- |
| Versioned saves with migration, checks, backup and recovery | Done: older worlds are converted step by step |
| Tests for creatures, evolution, loot, people, economy, crafting, building, saves | With each milestone |
| Performance measured in villages, forests and fights | Part: 95 FPS on Balanced and 75 to 85 on Sharp in a meadow with 20 creatures, before the new people, land and water. To be measured again |
| New Windows build | Open |

Afterwards: co-op with an authoritative host.
