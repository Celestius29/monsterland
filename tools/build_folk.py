"""Writes the people of the camp and the hamlet, the tasks they give, and the lessons a new
traveller starts with. Run: python tools/build_folk.py
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_creature_data import Raw, Tres, name

ROOT = Path(__file__).resolve().parent.parent
WARM, GRUFF, DREAMY, LIVELY, CAREFUL = range(5)
# Item categories a merchant may buy.
RESOURCE, TOOL, WEAPON, FOOD, CHARM, PIECE = range(6)
BYE = {"say": "Goodbye."}


def table(kind, entries):
    return Raw(f"Dictionary[StringName, {kind}]({{%s}})" % ", ".join(f'&"{k}": {v}' for k, v in entries.items()))


def strings(entries):
    return Raw("PackedStringArray(%s)" % ", ".join(json.dumps(e, ensure_ascii=False) for e in entries))


def quest_nodes(quests):
    """The start entries and nodes that every task needs, from its lines."""
    start, nodes, offers = [], {}, []
    for id, q in quests.items():
        start.append({"if": f"quest:{id}:ready", "go": f"{id}_ready"})
        nodes[f"{id}_ready"] = {"say": q["ready"], "choices": [{"say": q["hand_over"], "do": f"finish:{id}", "go": f"{id}_done"}]}
        nodes[f"{id}_done"] = {"say": q["done"], "choices": [{"say": "Glad to help.", "go": "chat"}, BYE]}
        nodes[f"{id}_offer"] = {"say": q["offer"], "choices": [{"say": q["accept"], "do": f"quest:{id}", "go": f"{id}_taken"}, {"say": "Not now.", "go": "chat"}]}
        nodes[f"{id}_taken"] = {"say": q["taken"]}
        offers.append({"say": q["ask"], "if": f"can:{id}", "go": f"{id}_offer"})
    return start, nodes, offers


MAREN_QUESTS = {
    "two_more": dict(title="A Fuller Fire", description="Maren says two creatures by one fire is company, and three is a home.",
        goal="Bond with two more creatures", report="Tell Maren", event="bond", amount=2, coins=30, experience=80, rewards={"keepers_charm": 3},
        ask="Is there anything I can do for you?", accept="I'd like that.",
        offer=["You have a way with them. I watched you.", "Go and win over two more, of any kind you like. Not for me. For the look on the first one's face when they come home with you."],
        taken=["Some like food best, and some want a good chase first. You'll know which when you meet them."],
        ready=["I can hear them from here. That is a proper fireside, that is."], hand_over="They're a handful.",
        done=["Good. A handful is what hands are for.", "Take these. I weave them on winter evenings, and they hold better than the plain ones."]),
}
ELDER_QUESTS = {
    "listening_stones": dict(title="The Listening Stones", description="Old stones stand all over the valley. Corin's grandmother could tell the weather from them. He would like to know if any still answer.",
        goal="Lay a hand on two waystones", report="Tell Corin what the stones did", event="landmark", amount=2, coins=45, experience=90, rewards={"lumen_shard": 2},
        ask="Is there work for a stranger?", accept="I'll find two of them.",
        offer=["Work? There is always work. There is also something better.", "You'll have seen the standing stones. My grandmother laid her palm on them and they lit. I tried it for sixty years. They have never so much as warmed my hand.", "Try two of them. Then come and tell me if I am an old fool."],
        taken=["High ground, mostly. Our forebears liked a view."],
        ready=["Well? You have the look of someone with an answer."], hand_over="They lit up. Both of them.",
        done=["Both of them.", "Then it isn't the stones that went quiet. Something further off did. We'll talk about that, you and I, when you've seen more of the valley."]),
}
COOK_QUESTS = {
    "pie_day": dict(title="Pie Day", description="Hesta bakes on market day, and the boars got to the berries first.",
        goal="Bring Hesta eight handfuls of sunberries", report="Take the berries to Hesta", items={"sunberry": 8}, coins=20, experience=45, rewards={}, teaches=["berry_pie"],
        ask="Something smells good.", accept="Eight. I'll be back.",
        offer=["It smells of flour and regret. Market day, no berries. The boars had the lot.", "Bring me eight good handfuls of sunberries and I'll show you what my mother did with them."],
        taken=["Red ones! The orange ones are for people I don't like."],
        ready=["Is that berries I smell, or are you just pleased to see me?"], hand_over="Eight handfuls, all red.",
        done=["Bless you. Now watch closely, because I only show people once."]),
}
SMITH_QUESTS = {
    "good_iron": dict(title="Good Iron", description="The road to the mines is too wild for carts, so Odran's forge is cold half the week.",
        goal="Bring Odran four iron ore", report="Take the ore to Odran", items={"iron_ore": 4}, coins=40, experience=70, rewards={"iron_ingot": 3},
        ask="Do you need anything for the forge?", accept="Four lumps of ore. Done.",
        offer=["Ore. That's what I need. No carts since spring.", "Red boulders, up where it gets rocky. You want a pickaxe, not your fists. Bring me four."],
        taken=["A stone pickaxe will do it. A bench will make you one."],
        ready=["That clanking. Is that for me?"], hand_over="Four, as you asked.",
        done=["Good weight. No slag.", "Here. Three ingots I had put by. Don't spend them on something silly."]),
}
FARMER_QUESTS = {
    "barley": dict(title="Boars in the Barley", description="Feral boars come down at dusk and turn Lise's field over like a bed.",
        goal="Drive off two feral boars", report="Tell Lise the field is safe", event="defeat:feral_boar", amount=2, coins=40, experience=100, rewards={"beast_hide": 2},
        ask="How is the field?", accept="I'll see to the boars.",
        offer=["Half of it's in rows. The other half is wherever the boars left it.", "They paw the ground before they run at you. Step aside and they go straight past, and then you've got their back. Do that to two of them and the rest will think again."],
        taken=["If one is too much for you, leave. They don't follow far."],
        ready=["It was quiet last night. Was that you?"], hand_over="Two fewer boars.",
        done=["I slept! I forgot what it's like. Here, this is fair pay for a night's sleep."]),
}
HERB_QUESTS = {
    "sap": dict(title="Slow Medicine", description="Ysolde needs green sap, which verdant creatures leave where they have been scratched.",
        goal="Bring Ysolde three vials of green sap", report="Take the sap to Ysolde", items={"green_sap": 3}, coins=35, experience=70, rewards={"sunberry_tonic": 2},
        ask="What are you making?", accept="I'll look for some.",
        offer=["Something for knees. It wants green sap, and my knees won't take me to fetch it. You see the difficulty.", "Mosslings and thornkin carry it. Three vials. A creature that has been beaten fairly doesn't seem to mind."],
        taken=["Don't warm it. It gets ideas."],
        ready=["You smell of moss. Did you bring it?"], hand_over="Three vials, kept cool.",
        done=["Perfect. It will take nine days, so you had better have something now."]),
}

HAIR = dict(black="1e1918", dark="4c3a32", brown="6f553f", chestnut="8f7053", sand="b59768", blond="d3bc95", red="a25b38", grey="aca9a6", white="e4e0dc")


def look(person, frame, hair, hair_color, tone, eyes, age, shapes, parts, dyes, **more):
    return {"name": person, "frame": frame, "tone": tone, "age": age, "eye_color": eyes, "hair_color": HAIR[hair_color], "beard_color": HAIR[more.pop("beard_color", hair_color)],
            "shapes": {"brow_angle": .28, "smile": .35, "eye_open": .3, **shapes}, "parts": {"hair": hair, **parts}, "dyes": dyes, **more}


PEOPLE = {
    "maren": dict(display_name="Maren Oakhollow", trade="Creature keeper", temper=WARM, place="keepers_camp", voice_pitch=1.05,
        appearance=look("Maren", "slight", "hair_braid", "grey", 1, "5a6b3e", .62, {"cheekbones": .45, "nose_length": .2, "muscle": .25, "face_full": -.2}, {"brows": "brow_soft", "shirt": "linen_shirt", "outer": "long_coat", "trousers": "leather_trousers", "boots": "cuffed_boots", "gloves": "bracers", "belt": "belt_pouches", "jewellery": "pendant"}, {"outer": "4d5a3a", "trousers": "4a3a2a"}, height=1.0),
        waits_at="welcome stand", waits_for="met_maren",
        bed="bed", work=["training look", "cart arrange", "bench mend", "welcome stand", "fire look"], meals=["seat eat"], leisure=["seat sit", "fire look", "tent stand"],
        wakes_at=5.5, sleeps_at=22.5,
        greetings=["Sit a while. The fire's free.", "Mind the small one, it bites laces.", "You're walking better already."],
        goods={"bond_charm": 12, "keepers_charm": 3, "sunberry": 20}, buys=[RESOURCE],
        quests=MAREN_QUESTS,
        start=[{"if": "!met_maren", "go": "hello"}, {"if": "!starter", "go": "choose"}, {"if": "starter & !told_starter", "go": "after_choice"}, {"if": "hit_post & companion_hit & !heard_danger", "go": "danger"},
               {"if": "bond & !told_bond", "go": "first_bond"}, {"if": "opened_companions & !told_cooking", "go": "cooking"}],
        nodes={
            "hello": {"say": ["There you are. I saw you sleeping under the oak and thought, that one has either walked very far or lost an argument with a boar.", "I'm Maren. I look after creatures nobody else has time for. These hills are full of them, and most are better company than people say.", "You won't get far out here alone, {name}. Nobody does. But a creature that trusts you will stand beside you when it counts."],
                      "do": "event:met_maren", "choices": [{"say": "How do I earn that trust?", "go": "trust"}, {"say": "What is this place?", "go": "where"}]},
            "where": {"say": ["Greenvale. The road runs on to a hamlet with a good cook and a bad well. Beyond that it's old stones and weather.", "There was something here before us. It held the seasons together, my mother said. Now the seasons do as they like."], "choices": [{"say": "And how do I earn a creature's trust?", "go": "trust"}]},
            "trust": {"say": ["Slowly, and with food. Three of my young ones are ready to see the world, and I think one of them should see it with you.", "Pick some sunberries first. They grow on the low bushes all round the camp. Three handfuls will do. Nobody makes friends with empty hands."], "choices": [{"say": "Three handfuls. I'll be right back."}]},
            "choose": {"say": ["Go on, meet them. They've been fidgeting since you came up the path.", "Cindlet is all sparks, Mossling is all patience, and Rillet has never once stood still. There's no wrong one. Take your time."], "choices": [{"say": "Let me see them.", "do": "starter"}, {"say": "What makes them different?", "go": "elements"}, {"say": "I'll walk over."}]},
            "elements": {"say": ["Every creature carries one of nine elements. Ember burns Verdant, Verdant drinks Tide, and Tide puts out Ember. The others have quarrels of their own.", "It matters in a fight. It doesn't matter at all at the fireside."], "choices": [{"say": "Let me see them.", "do": "starter"}, {"say": "I'll walk over."}]},
            "after_choice": {"say": ["Ha! I wondered which it would be. Look at it. It's decided it's taller now.", "It will follow you, fight for you, and steal your supper. If it falls in a fight it isn't gone. It's only tired. Rest, and it comes back.", "See the straw fellows over there? Hit one. Then let your friend have a go."], "do": "event:told_starter", "choices": [{"say": "Poor straw fellows."}]},
            "danger": {"say": ["Good arms. Now the part that keeps you alive.", "Everything out here warns you first. A boar paws the ground. A wolf drops low before it jumps. When you see it, roll, or raise your guard, and hit back while it finds its feet.", "And when it's too much, leave. Run, get something solid between you, or come back to a fire. They lose interest long before you run out of hills.", "If you do fall, you'll wake where you last rested, with everything still in your bag. It only hurts your pride."],
                       "do": "event:heard_danger; give:bond_charm 5", "choices": [{"say": "Watch, dodge, and know when to leave."}]},
            "first_bond": {"say": ["You did it! With a charm and a bit of nerve. That little one could have run, you know. It didn't."], "do": "event:told_bond", "choices": [{"say": "What now?", "go": "cooking"}, BYE]},
            "cooking": {"say": ["Now, supper. Anyone can eat a raw berry. Put it over a fire first and it does you some real good for an hour or two.", "Use my campfire. When you've eaten, follow the road. The hamlet's a short walk, and they'll be glad of a new face.", "And here's one of mine. Two handfuls of berries and any vegetable, over the fire. They'll love you for it. Creatures, I mean."], "do": "event:told_cooking; learn:trail_treat", "choices": [{"say": "Thank you, Maren."}]},
            "chat": {"say": ["What can I do for you?"], "choices": [{"say": "Could you see to my companions?", "do": "heal", "go": "healed"}, {"say": "Show me what you have to trade.", "do": "trade"}, {"say": "Any advice about creatures?", "go": "advice"}, {"say": "May I rest here?", "do": "rest"}, BYE]},
            "healed": {"say": ["There. Good as new, and twice as cheeky."], "choices": [{"say": "Thank you.", "go": "chat"}, BYE]},
            "advice": {"say": ["A tired creature takes a charm more kindly than a fresh one. Point a charm at it and you'll feel how the odds lie.", "Food works too, with the calm ones. Walk, don't run, and let it see your hands. Feed one often enough and it will simply follow you home.", "The rare ones and the big ones are hard. They should be."], "choices": [{"say": "Good to know.", "go": "chat"}, BYE]},
        }),
    "corin": dict(display_name="Corin Vale", trade="Elder", temper=DREAMY, place="greenvale_hamlet", voice_pitch=.85,
        appearance=look("Corin", "broad", "hair_swept", "white", 1, "6d7f8c", .95, {"heavy": .12, "nose_length": .4, "face_square": -.2, "ear_size": .5, "cheekbones": .3}, {"beard": "beard_long", "brows": "brow_wild", "shirt": "undershirt", "outer": "long_coat", "trousers": "wool_trousers", "boots": "ankle_boots", "belt": "belt_plain", "jewellery": "pendant"}, {"outer": "3c4654", "trousers": "57504a"}, height=.98),
        bed="hall_bed_elder", work=["notices look", "bench_3 sit", "green_n look", "chat_3 talk", "well look"], meals=["hall_eat_1 eat", "hall_eat_2 eat"], leisure=["bench_3 sit", "bench_1 sit", "chat_4 talk"],
        greetings=["Fair weather. It won't last. It never has.", "Ah, the one with the creature.", "Mind the third step of the well."], quests=ELDER_QUESTS,
        start=[{"if": "!met_corin", "go": "hello"}],
        nodes={"hello": {"say": ["A traveller, and with company! Sit, sit. Or stand. The benches are older than I am.", "Corin. They call me elder, which means I am blamed for the rain. Greenvale isn't much, but the bread is honest and the doors are open.", "Tobin sells, Hesta cooks, Odran hits things, Ysolde mends people, and Lise feeds us all. If you want to be liked here, make yourself useful."], "do": "event:met_corin", "choices": [{"say": "I can do that.", "go": "chat"}, BYE]},
               "chat": {"say": ["What brings you to my bench?"], "choices": [{"say": "Tell me about the valley.", "go": "valley"}, {"say": "What is the shrine?", "go": "shrine"}, BYE]},
               "valley": {"say": ["Six kinds of country, and each thinks it's the only one. Meadow, wood, pine hills, ice, sand and gold grass.", "They were one thing once. A root ran under all of it. The Worldroot, if you want its proper name. I have never met anyone who has seen it."], "choices": [{"say": "Go on.", "go": "shrine"}, BYE]},
               "shrine": {"say": ["Something stands guard there. It was put there to keep the root safe, and now it keeps everyone out, which I suppose is one way to do it.", "It has forgotten which side it is on. Don't go near it until you and yours are strong."], "choices": [{"say": "I'll remember.", "go": "chat"}, BYE]}}),
    "tobin": dict(display_name="Tobin Reed", trade="Merchant", temper=LIVELY, place="greenvale_hamlet", voice_pitch=1.1,
        appearance=look("Tobin", "broad", "hair_curls", "dark", 7, "3d2817", .18, {"kin_a": .8, "kin_b": -.2, "face_round": .3, "smile": .5, "lips": .2, "heavy": .15}, {"beard": "beard_moustache", "brows": "brow_arched", "shirt": "linen_shirt", "outer": "tunic", "trousers": "loose_trousers", "boots": "ankle_boots", "belt": "satchel", "jewellery": "earrings"}, {"outer": "8a5a24", "shirt": "cfc3a8", "trousers": "4a4038"}, height=1.02),
        bed="store_bed", work=["stall arrange", "stall stand", "stall talk", "store_table arrange"], meals=["hall_eat_3 eat", "bench_2 eat"], leisure=["chat_1 talk", "bench_2 sit", "chat_4 talk", "stall_front look"],
        greetings=["You look like someone with a full bag!", "Two of those for the price of two!", "Fresh this morning. Most of it."],
        goods={"bond_charm": 6, "sunberry": 15, "fibre": 20, "resin": 10, "wood": 20, "stone": 20, "lantern": 2, "arrow": 40, "lumen_shard": 2, "flour": 8, "honey": 2, "river_fish": 4, "mussels": 10, "citrus": 6, "ember_pepper": 3, "note_seafood_platter": 1}, buys=[RESOURCE, FOOD, CHARM, WEAPON, TOOL],
        start=[{"if": "!met_tobin", "go": "hello"}], quests={},
        nodes={"hello": {"say": ["A customer! No, don't deny it, I can hear your pockets.", "Tobin Reed, buyer and seller of nearly everything. If you've cut it, picked it or pulled it off a boar, I'll give you coins for it. And coins, my friend, become other things."], "do": "event:met_tobin; give:bond_charm 1", "choices": [{"say": "Show me what you have.", "do": "trade"}, {"say": "How do prices work?", "go": "prices"}, BYE]},
               "prices": {"say": ["Fairly! I pay a bit under half of what I ask, or I'd be out on the road with you.", "Bring me ten of one thing and the tenth fetches less. New day, new prices. That's the whole trade, and I've told you for free."], "choices": [{"say": "Let's see the goods.", "do": "trade"}, BYE]},
               "chat": {"say": ["Buying, selling, or hiding from Corin?"], "choices": [{"say": "Show me what you have.", "do": "trade"}, {"say": "How do prices work?", "go": "prices"}, BYE]}}),
    "hesta": dict(display_name="Hesta Marl", trade="Cook", temper=LIVELY, place="greenvale_hamlet", voice_pitch=1.0,
        appearance=look("Hesta", "slight", "hair_bob", "red", 0, "4e7a55", .38, {"kin_a": -.6, "heavy": .6, "face_full": .5, "face_round": .4, "smile": .5}, {"brows": "brow_soft", "shirt": "linen_shirt", "outer": "tunic", "trousers": "wool_trousers", "boots": "ankle_boots", "belt": "belt_plain", "jewellery": "earrings"}, {"shirt": "d8cdb8", "outer": "7a2f24", "trousers": "50463c"}, freckles=.7, height=.96),
        bed="hall_bed_cook", work=["hall_stove cook", "pot cook", "oven cook", "hall_stove cook", "garden_2 harvest"], meals=["hall_eat_4 eat"], leisure=["hall_eat_3 sit", "chat_2 talk", "bench_1 sit"], wakes_at=5.0, works_from=5.4,
        greetings=["You're too thin. Everyone's too thin.", "If it's burnt, it's a crust.", "Wipe your boots. And your creature's."],
        goods={"sunberry": 12, "raw_meat": 6, "flour": 12, "milk": 6, "egg": 8, "honey": 3, "onion": 10, "river_fish": 5, "note_market_pie": 1, "note_honey_cake": 1, "note_fruit_tart": 1, "note_festival_platter": 1}, buys=[FOOD, RESOURCE], quests=COOK_QUESTS,
        start=[{"if": "!met_hesta", "go": "hello"}],
        nodes={"hello": {"say": ["Hesta. This is my kitchen, that's my pot, and you may use either if you leave them cleaner.", "Cooking's simple. Know your fire, and take it off when it's ready, not when you are."], "do": "event:met_hesta", "choices": [{"say": "I'll keep that in mind.", "go": "chat"}, BYE]},
               "chat": {"say": ["Hungry, or helpful?"], "choices": [{"say": "What's in the larder?", "do": "trade"}, {"say": "Any tips for a beginner?", "go": "tips"}, BYE]},
               "tips": {"say": ["A campfire does simple things. A pot does soup. For bread and pies you want an oven, and patience.", "Throw things together if you like. Half my recipes were accidents. The other half were my mother's accidents."], "choices": [{"say": "Thank you.", "go": "chat"}, BYE]}}),
    "odran": dict(display_name="Odran Pike", trade="Blacksmith", temper=GRUFF, place="greenvale_hamlet", voice_pitch=.72,
        appearance=look("Odran", "broad", "hair_cropped", "black", 3, "2b1a0e", .42, {"kin_b": .4, "muscle": .85, "heavy": .3, "jaw_width": .5, "brow_height": -.3, "smile": -.1}, {"beard": "beard_short", "brows": "brow_heavy", "shirt": "undershirt", "outer": "jerkin", "trousers": "leather_trousers", "boots": "traveller_boots", "gloves": "gauntlets", "belt": "belt_plain"}, {"shirt": "6a5f50", "outer": "3a2a1e"}, scar=1, height=1.06),
        bed="smith_bed", work=["anvil hammer", "forge mend", "anvil hammer", "smith_yard look"], meals=["hall_eat_2 eat", "hall_eat_1 eat"], leisure=["smith_yard look", "bench_4 sit"],
        greetings=["Hm.", "Don't touch that. Hot.", "You again. Good."],
        goods={"iron_ingot": 4, "stone_axe": 1, "stone_pickaxe": 1, "stone_hammer": 1, "flint_dagger": 2, "hunting_bow": 1, "arrow": 40}, buys=[RESOURCE, TOOL, WEAPON], quests=SMITH_QUESTS,
        start=[{"if": "!met_odran", "go": "hello"}],
        nodes={"hello": {"say": ["Odran. Smith.", "You're holding that wrong. Doesn't matter. You'll learn or you'll drop it."], "do": "event:met_odran", "choices": [{"say": "What do you sell?", "do": "trade"}, {"say": "Any advice on weapons?", "go": "weapons"}, BYE]},
               "chat": {"say": ["What."], "choices": [{"say": "Let me see your work.", "do": "trade"}, {"say": "Any advice on weapons?", "go": "weapons"}, BYE]},
               "weapons": {"say": ["Dagger, you hit often. Sword, you hit well. Hammer, you hit once.", "Hold the swing for a heavy blow. It knocks them off their feet if they're not ready. Bow's for people who don't like being hit."], "choices": [{"say": "Clear enough.", "go": "chat"}, BYE]}}),
    "lise": dict(display_name="Lise Fenn", trade="Farmer", temper=CAREFUL, place="greenvale_hamlet", voice_pitch=1.15,
        appearance=look("Lise", "slight", "hair_ponytail", "blond", 2, "5d7fa0", .15, {"kin_b": .5, "cheekbones": .3, "slim": .2, "muscle": .4}, {"brows": "brow_thin", "shirt": "undershirt", "outer": "jerkin", "trousers": "loose_trousers", "boots": "cuffed_boots", "gloves": "gloves", "belt": "belt_pouches"}, {"shirt": "8f9a74", "outer": "6b4a2c", "trousers": "57503c"}, freckles=.4, height=1.0),
        bed="farm_bed", work=["field_1 harvest", "field_2 plant", "field_3 water", "garden_1 harvest", "field_gate look"], meals=["hall_eat_3 eat", "farm_table stand"], leisure=["well look", "chat_1 talk", "bench_4 sit", "farm_step look"], wakes_at=5.2, works_from=6.0,
        greetings=["Watch the seedlings, please.", "Rain by evening, I think.", "Did you hear something last night?"],
        goods={"sunberry": 18, "fibre": 15, "carrot": 12, "potato": 14, "cabbage": 6, "pumpkin": 4, "tomato": 10, "milk": 5, "egg": 8, "flour": 10}, buys=[FOOD, RESOURCE], quests=FARMER_QUESTS,
        start=[{"if": "!met_lise", "go": "hello"}],
        nodes={"hello": {"say": ["Oh! You came up quietly. I'm Lise. The field's mine, or I'm the field's.", "If you find seeds or anything odd growing out there, I'd like to see it."], "do": "event:met_lise", "choices": [{"say": "I'll keep an eye out.", "go": "chat"}, BYE]},
               "chat": {"say": ["I can talk while I work."], "choices": [{"say": "What have you got to sell?", "do": "trade"}, {"say": "What grows around here?", "go": "plants"}, BYE]},
               "plants": {"say": ["Berries on the low bushes, everywhere. Roots where the soil's loose, mint by the water, mushrooms under old trees.", "The hills have their own things. Colder country, sweeter berries. My grandfather swore by it."], "choices": [{"say": "Thank you.", "go": "chat"}, BYE]}}),
    "ysolde": dict(display_name="Ysolde Wick", trade="Herbalist", temper=DREAMY, place="greenvale_hamlet", voice_pitch=.95,
        appearance=look("Ysolde", "slight", "hair_coils", "grey", 8, "4a2c14", .7, {"kin_a": 1.0, "kin_b": -.2, "cheekbones": .4, "face_full": -.2, "slim": .3}, {"brows": "brow_arched", "shirt": "linen_shirt", "outer": "tunic", "trousers": "wool_trousers", "boots": "ankle_boots", "cloak": "cloak", "belt": "satchel", "jewellery": "circlet"}, {"outer": "4f3b5c", "cloak": "3f4a34", "shirt": "c9bfa6"}, marking=4, marking_color="b7ad99", height=1.03),
        bed="herbs_bed", work=["garden_1 harvest", "garden_2 water", "herbs_table arrange", "herbs_step look"], meals=["hall_eat_4 eat", "herbs_table stand"], leisure=["herbs_step look", "bench_2 sit", "chat_2 talk", "well look"],
        greetings=["You've been bitten. Recently.", "Smell this. No? Your loss.", "Quiet feet. Good."],
        goods={"sunberry_tonic": 5, "resin": 8, "green_sap": 1, "mint": 8, "thyme": 8, "sage": 6, "basil": 6, "rosemary": 6, "feverleaf": 5, "herbal_tea": 4, "restorative": 2, "note_restorative": 1}, buys=[RESOURCE, FOOD], quests=HERB_QUESTS,
        start=[{"if": "!met_ysolde", "go": "hello"}],
        nodes={"hello": {"say": ["Hold still. No, not you. The one behind you with the wet nose.", "Ysolde. I mend people and creatures, and I don't charge for it, because then they come before it's too late."], "do": "event:met_ysolde", "choices": [{"say": "Could you see to us?", "do": "heal", "go": "healed"}, {"say": "Good to meet you.", "go": "chat"}, BYE]},
               "healed": {"say": ["Clean, closed and scolded. Off you go."], "choices": [{"say": "Thank you.", "go": "chat"}, BYE]},
               "chat": {"say": ["Where does it hurt?"], "choices": [{"say": "Could you see to us?", "do": "heal", "go": "healed"}, {"say": "Do you sell remedies?", "do": "trade"}, BYE]}}),
}

MOVE, GATHER, FRIEND, FIGHT, WILD, MAKE, COOK, TOWN, FAR = ("Moving about", "Living off the land", "Your first companion", "Holding your own", "Friends in the wild", "Making things", "Something to eat", "The hamlet", "Finding your way")
# id, stage, title, hint, event, amount, mark, extra
LESSONS = [
    ("look", MOVE, "Look around", "Move the mouse. {toggle_camera} switches between seeing yourself and seeing through your own eyes.", "looked", 6, "", dict(needs_people=False)),
    ("walk", MOVE, "Stretch your legs", "{move_forward}, {move_left}, {move_backward} and {move_right} to walk.", "walked", 12, "", dict(needs_people=False, tip="{move_forward}, {move_left}, {move_backward} and {move_right} to walk, {walk} to go slowly, {crouch} to crouch. Creatures hear you far less when you crouch.")),
    ("sprint", MOVE, "Run", "Hold {sprint} while moving.", "sprinted", 14, "", dict(needs_people=False, tip="Hold {sprint} to run. It takes stamina, the green bar, which comes back when you slow down.")),
    ("jump", MOVE, "Jump twice", "{jump} to jump. Jump at a ledge and keep walking towards it to climb up. In water it takes you up.", "jumped", 2, "", dict(needs_people=False)),
    ("maren", MOVE, "Meet the keeper", "Someone is waving by the fire. Walk up to her and press {interact}.", "met_maren", 1, "maren", dict(is_essential=True, tip="Press {interact} to talk, open, rest at a fire, and use whatever you point at.")),
    ("berries", GATHER, "Pick sunberries", "Hold {primary_action} on a low bush with red berries. The arrow shows the nearest.", "collect:sunberry", 3, "berries", dict(experience=25, tip="Hold {primary_action} on plants, trees and rocks to gather. The right tool is faster: an axe for wood, a pickaxe for stone and ore, a shovel for ground.")),
    ("bag", GATHER, "Look in your bag", "Press {inventory}. Drag things onto the bar to have them at hand, and press {inventory} again to close it.", "opened_bag", 1, "", dict(tip="{inventory} opens your bag. The numbers 1 to 8 choose from the bar. Hold a berry and press {secondary_action} to eat it.")),
    ("starter", FRIEND, "Choose a companion", "Maren has three young creatures. Point at one and press {interact} to get to know it.", "starter", 1, "choice", dict(is_essential=True, experience=60, tip="Every creature has an element, a temper and skills of its own. Yours grows with you, and it never dies. If it falls it needs rest.")),
    ("call", FRIEND, "Send it back, then call it", "Press {summon} twice. It waits in its charm when you want to go alone.", "summoned", 1, "", dict(tip="{summon} calls your companion or sends it back. {companion_stay} tells it to stay or follow. Empty-handed, {interact} strokes it, and it eats what you hold.")),
    ("strike", FIGHT, "Strike the straw figure", "Choose the club with 1, stand close and press {primary_action}. Keep pressing for a run of blows.", "hit_post", 4, "training", dict(experience=25, tip="{primary_action} strikes, and pressing again carries on into the next blow. Each kind of weapon moves in its own way.")),
    ("heavy", FIGHT, "Land a heavy blow", "Hold {primary_action} until you swing.", "heavy_hit", 1, "training", dict(tip="Hold {primary_action} for a heavy blow. It costs more stamina, and it can knock an enemy off balance.")),
    ("dodge", FIGHT, "Dodge", "Press {dodge} while moving. Nothing can hit you while you roll.", "dodged", 1, "", dict(tip="{dodge} rolls out of the way. Hold {secondary_action} with a weapon to guard. Raise your guard at the last moment and the blow is turned aside, which leaves your enemy open. Roll at the last moment, and your next blow hurts more.")),
    ("send", FIGHT, "Send your companion", "Point at a straw figure and press {command_attack}.", "companion_hit", 1, "training", dict(tip="{command_attack} sends your companion at what you point at. {companion_ability} uses its strongest skill.")),
    ("danger", FIGHT, "Ask Maren about danger", "She knows how to get out of trouble.", "heard_danger", 1, "maren", dict(experience=40, tip="Everything warns you before it strikes. Roll or guard, then hit back while it recovers. If it is too much, run, break its line of sight or get to a camp. Enemies give up after a while. If you fall you wake where you last rested, with everything you had.")),
    ("find", WILD, "Find a wild Pebblit", "One is grazing nearby. Follow the arrow, and walk up to it slowly.", "found_creature", 1, "creature", dict(tip="Calm creatures let you come close if you walk. Shy ones run from quick steps, and some defend their ground.")),
    ("bond", WILD, "Win it over", "Hold a bond charm and throw it with {secondary_action}. Your chance is shown. Tire the creature with a light blow first, or feed it berries, and the chance rises.", "bond", 1, "creature", dict(experience=60, rewards={"bond_charm": 2}, tip="Hold a charm and point at a creature to see your chance. It rises when the creature is tired, burning, chilled or otherwise troubled, and when it trusts you. Food earns trust. Rare, grown and high-level creatures are harder.")),
    ("manage", WILD, "See who is with you", "Press {companions}.", "opened_companions", 1, "", dict(tip="{companions} shows your companions: their skills, their gifts, and what they still need to grow into something new. Six can travel with you, and the rest wait at home.")),
    ("wood", MAKE, "Gather wood and stone", "Hold {primary_action} on a tree or a fallen branch, and on loose rocks.", "collect:wood", 3, "", dict(rewards={"stone": 2, "fibre": 2}, tip="Wood comes from trees, stone from boulders and rock, and fibre from bushes and tall plants.")),
    ("craft", MAKE, "Make a flint dagger", "Open your bag with {inventory} and find it on the right. It needs no workbench.", "craft:flint_dagger", 1, "", dict(tip="Everything you can make is on the right of your bag. Some things need a workbench, a hearth or a kitchen nearby.")),
    ("cook", COOK, "Cook something", "Point at Maren's campfire and press {interact}. Roast sunberries will do.", "cooked", 1, "fire", dict(experience=40, tip="Point at a fire, a pot or an oven and press {interact} to cook. Take the food off when the mark is in the bright part. Try your own mixtures, too: that is how recipes are found.")),
    ("eat", COOK, "Eat it", "Put it on your bar, hold it and press {secondary_action}.", "ate_meal", 1, "", dict(tip="Cooked food does more than heal. Its effect lasts a while and is shown beside your health. One meal and one drink can work at a time. You never have to eat.")),
    ("hamlet", TOWN, "Follow the road to the hamlet", "The mark shows the way. If it is late, ask Maren if you may rest first.", "place:greenvale_hamlet", 1, "greenvale_hamlet", dict(experience=50, tip="People keep their own hours. They work by day, eat together in the hall, and sleep at night.")),
    ("trade", TOWN, "Trade with Tobin", "Buy or sell anything at all.", "trade", 1, "tobin", dict(coins=0, tip="Merchants pay less than they ask, and less again for the tenth of the same thing. Stock and prices are fresh every morning.")),
    ("task", TOWN, "Take on a task", "Somebody always needs a hand. Ask Corin, Hesta, Odran, Lise or Ysolde.", "quest_accepted", 1, "corin", dict(tip="Tasks are written in your journal, {journal}. Go back to whoever asked when you are done.")),
    ("service", TOWN, "Let Ysolde look you over", "She mends travellers and creatures for nothing.", "service", 1, "ysolde", dict(tip="Ysolde and Maren heal you and everyone who travels with you.")),
    ("map", FAR, "Open your map", "Press {map}. Drag to look around, and use the wheel to come closer.", "opened_map", 1, "", dict(tip="{map} opens the map. Only land you have seen is drawn. Below it you can read how dangerous the country around you is. It gets wilder the further you go from where you began.")),
    ("landmark", FAR, "Find a waystone", "Old stones stand on open ground. Lay a hand on one with {interact}.", "landmark", 1, "waystone", dict(experience=60, tip="A waystone shows you the land around it and takes away your aches.")),
    ("journal", FAR, "Open your journal", "Press {journal}. Everything you learned is written there.", "opened_journal", 1, "", dict(experience=60, rewards={"lumen_shard": 2}, tip="{journal} opens the journal, with your tasks and these lessons.")),
]
# What old items are worth, in coins.
VALUES = dict(bond_charm=14, earth=0, fibre=1, hearth=30, iron_axe=60, iron_ingot=16, iron_ore=6, iron_pickaxe=60, iron_shovel=50, iron_sword=80, lantern=18, lumen_shard=30, lumen_staff=160, nest=20, resin=3, stone=1,
    stone_axe=12, stone_blade=14, stone_floor=6, stone_pickaxe=12, stone_shovel=10, stone_wall=8, sunberry=2, sunberry_tonic=22, thatch_roof=5, timber_doorway=6, timber_fence=4, timber_floor=5, timber_stairs=6, timber_wall=5, timber_window=6,
    warden_core=0, wood=1, wooden_club=4, workbench=15)


def write_people():
    for id, p in PEOPLE.items():
        p = dict(p)
        quests, start, nodes = p.pop("quests"), p.pop("start"), dict(p.pop("nodes"))
        first, more, offers = quest_nodes(quests)
        nodes.update(more)
        chat = dict(nodes["chat"])
        chat["choices"] = offers + chat["choices"]
        nodes["chat"] = chat
        dialogue = {"start": start + first + [{"go": "chat"}], **nodes}
        for node, content in nodes.items():
            for choice in content.get("choices", []):
                assert choice.get("go", "chat") in nodes, (id, node, choice)
        for key in ("work", "meals", "leisure", "greetings"):
            p[key] = strings(p[key])
        for key in ("place", "bed", "waits_for"):
            if key in p:
                p[key] = name(p[key])
        p["goods"] = table("int", p.get("goods", {}))
        p["buys"] = Raw("PackedInt32Array(%s)" % ", ".join(map(str, p.get("buys", []))))
        Tres("NpcDefinition", "people/npc_definition").save(f"data/folk/{id}.tres", id=name(id), dialogue=dialogue, **p)
        for quest, q in quests.items():
            Tres("QuestDefinition", "progression/quest_definition").save(f"data/quests/{quest}.tres", id=name(quest), title=q["title"], giver=name(id), description=q["description"], goal=q["goal"], report=q["report"],
                event=name(q.get("event", "")), amount=q.get("amount", 1), items=table("int", q.get("items", {})), rewards=table("int", q["rewards"]), coins=q["coins"], experience=q["experience"],
                teaches=Raw("Array[StringName]([%s])" % ", ".join(f'&"{t}"' for t in q.get("teaches", []))))


def write_lessons():
    for old in (ROOT / "data/objectives").glob("00_*.tres"):
        old.unlink()
    for i, (id, stage, title, hint, event, amount, mark, extra) in enumerate(LESSONS, 1):
        extra = dict(extra)
        extra.pop("coins", None)
        Tres("ObjectiveDefinition", "progression/objective_definition").save(f"data/objectives/00_{i:02}_{id}.tres", id=name("lesson_" + id), title=title, hint=hint, event=name(event), amount=amount,
            experience=extra.pop("experience", 15), rewards=table("int", extra.pop("rewards", {})), mark=name(mark), is_lesson=True, stage=stage, needs_people=extra.pop("needs_people", True), **extra)


def write_values():
    for id, worth in VALUES.items():
        path = ROOT / f"data/items/{id}.tres"
        lines = [l for l in path.read_text(encoding="utf8").rstrip().split("\n") if not l.startswith("value = ")]
        path.write_text("\n".join(lines + [f"value = {worth}"]) + "\n", encoding="utf8", newline="\n")
    Tres("ItemDefinition", "inventory/item_definition").save("data/items/keepers_charm.tres", id=name("keepers_charm"), display_name="Keeper's Charm", description="Maren's own weave. Creatures find it hard to say no.",
        category=CHARM, model="res://assets/models/items/bond_charm.glb", max_stack=50, rarity=1, value=45, bond_bonus=.18, tint=Raw("Color(0.72, 0.9, 0.62, 1)"))


if __name__ == "__main__":
    write_people()
    write_lessons()
    write_values()
    print(len(PEOPLE), "people,", len(LESSONS), "lessons")
