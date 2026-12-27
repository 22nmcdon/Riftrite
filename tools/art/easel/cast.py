"""Who's in the pictures: every figure's own words (recipe.py has the ones
they share). A hero is one person through every form: `WHO` says who, and a
form only what's changed on them. An apex is its path's form, larger, with
the rift's light in it."""

WHO = {
    "brannoc": ("a broad heavy old knight in dented iron plate and an open-faced iron helm, a short white beard, a torn wine-red surcoat and cloak", "a broad old knight with a short white beard in a dented open-faced iron helm, iron pauldrons and a torn wine-red cloak"),
    "maren": ("a lean fair-skinned woman ranger with short auburn hair, a moss-green hooded cloak over worn leather and dark trousers", "a lean grown woman ranger, thirty, with short auburn hair and a moss-green hooded cloak over worn leather"),
    "vell": ("a slender woman healer with warm light brown skin in a long bone-white hooded robe with plum trim and a thin veil", "a slender woman healer in a bone-white hood with plum trim and a thin veil, calm lowered eyes"),
    "garrow": ("a huge bald dark-skinned man with a braided beard, bare scarred arms, a rust-red leather harness over a sleeveless hide jerkin, long heavy dark trousers and boots, and heavy iron chains wound round both forearms", "a huge bald dark-skinned man with a braided beard, a rust-red leather harness and iron chains over his shoulders"),
    "tamsin": ("a small wiry woman in dusk-violet cloth wrappings and a hood, the lower half of her face masked", "a small wiry woman in a dusk-violet hood, the lower half of her face masked, sharp eyes"),
    "aldous": ("a tall thin old man with long grey hair and beard in a slate-grey cassock with bronze clasps", "a thin old man with long grey hair and beard in a slate-grey cassock with bronze clasps"),
    "severine": ("a pale gaunt woman with long black hair in a torn black silk gown that falls to the floor, long fingers stained red to the wrist", "a pale gaunt woman with long black hair, a high torn black silk collar and a red mouth"),
    "edric": ("a stern middle-aged man with a shaved head in a heavy cream vestment down to his feet with dusty blue bands, a great bronze seal hung on his chest", "a stern middle-aged man with a shaved head in a heavy cream vestment with dusty blue bands"),
    "ilse": ("a young woman with wild flame-red hair in a scorched ash-grey dress with glowing cinder hems", "a young woman with wild flame-red hair in a scorched ash-grey dress, freckled, fierce"),
    "ottilie": ("a stout older woman alchemist in a plum coat and stained leather apron, brass goggles pushed up on grey hair", "a stout older woman alchemist in a plum coat, brass goggles pushed up on grey hair"),
    "kestra": ("a tall weathered woman in layered furs and hide with bone beads, long dark braids", "a tall weathered woman in layered furs with bone beads in long dark braids"),
    "lucan": ("a tall elegant man with pale shoulder-length hair in a long dusk-blue-grey coat with silver threads", "an elegant man with pale shoulder-length hair in a high-collared dusk-grey coat with silver threads"),
    "hob": ("a short grinning goblin-like scavenger in a patchwork hooded coat under a huge bulging pack hung with trinkets", "a short grinning goblin-like scavenger in a patchwork hood, big ears, one gold tooth"),
}

# How far down what they wear goes, for a figure painted after a portrait.
HEMS = {"maren": "a green cloak to her knees, dark trousers and boots", "vell": "her robe reaching the ground", "severine": "her gown reaching the floor", "aldous": "his cassock reaching his ankles", "edric": "his vestment reaching his ankles",
        "ottilie": "her coat over a long skirt", "lucan": "his coat reaching his calves"}

FORMS = {
    "brannoc": {
        "base": "a big round iron-bound shield on the near arm, a short sword held low.",
        "hearthwall": "braced behind a tower shield as tall as he is, its boss glowing like a banked hearth.",
        "ironbrand": "without a cloak, swinging a great red-hot iron maul in both hands.",
        "last_watch": "his plate cracked open and burning from inside, helm split, a notched greatsword held upright.",
        "unbroken_gate": "grown into a walking gate: two towering iron doors for shields, a crown of battlements on his helm, molten light in the seams.",
        "hearthkeeper": "carrying a tower shield with a real fire burning in its middle, warm light pouring round him, sparks in his cloak.",
        "forgebreaker": "carrying an anvil-headed hammer white with heat, forge slag dripping from glowing plates.",
        "warlord": "with a horned helm and a torn red war banner on his back, a burning maul raised to call a charge.",
        "martyrs_pyre": "wreathed in a column of fire, arms open, his plate melting, his helm a black shape in the flame.",
        "undying_oath": "an empty suit of cracked black armor with nobody inside, fire burning in the hollow helm where a head would be and pouring out of the neck and joints, a broken greatsword still raised.",
    },
    "maren": {
        "base": "drawing a longbow.",
        "deadeye": "hood down, kneeling to aim a very long dark bow, one eye a point of coral light.",
        "trapper": "crouched low with a short bow on her back, setting an iron-toothed snare, coils of thorn rope at her belt.",
        "volley": "mid stride with a short recurve bow, three arrows on the string at once, a fat quiver on each hip.",
        "eagle_eye": "with a great feathered mantle like folded eagle wings, drawing a tall bow whose arrow is a line of white light.",
        "stormline": "her cloak torn by wind, drawing a bow strung with lightning, a long bright line of light along the arrow.",
        "warden_of_thorns": "wrapped in living briars that climb from the ground, a crown of thorns, a bow grown out of twisted roots.",
        "huntmaster": "in a stag-skull hood with great antlers, a horn at her belt, a heavy hunting bow and a boar spear.",
        "hailstorm": "leaning back to loose a whole fan of glowing arrows at the sky, her cloak full of falling sparks.",
        "windrunner": "leaping, almost weightless, her cloak streaming into long strokes of wind, a light curved bow drawn mid-air.",
    },
    "vell": {
        "base": "holding up a small lantern of warm light in one hand.",
        "lanternbearer": "carrying a tall staff with a great iron lantern hung from its crook, warm light flooding her robe.",
        "wardweaver": "her veil lifted, weaving bright threads of pale light between spread hands into a web.",
        "vigil_keeper": "in a bone breastplate over the robe, holding a flanged mace that burns with white light.",
        "the_beacon": "in a long bone-white hooded robe with plum trim down to the ground, and inside the hood no head but a blazing lamp of ivory light like a lighthouse, many small lanterns hung on the robe.",
        "dawnbringer": "with a rising half sun of ivory and coral light behind her shoulders, a lantern staff raised high.",
        "loomwarden": "standing inside a great loom frame of light, long glowing threads running out from her sleeves.",
        "thornweave": "threads of light round her turned to long bright thorns, her robe hem torn into needles.",
        "inquisitor": "in a tall pointed iron mask, a burning brand in one hand and a mace in the other, plum mantle.",
        "sanctifier": "arms raised as a shaft of white light falls on her, a halo of cracked gold leaf, light pooling on the hem.",
    },
    "garrow": {
        "base": "fists raised, loops of chain hanging.",
        "aegisfang": "in heavy overlapping plates of dark iron from neck to boots, a closed iron war helm with two long iron tusks, a jagged-edged iron shield strapped to each forearm.",
        "chainwarden": "in a long dark iron-studded coat, hauling on a massive chain that ends in a great iron ship's hook, more heavy chains wound across his chest and trailing on the ground.",
        "spitemail": "in black iron armor from neck to boots, covered all over in long iron spikes, a spiked closed helm, leaning in shoulder first.",
        "endless_bulwark": "almost buried in layer on layer of iron plates like a walking tortoise of armor, light in the gaps.",
        "shatterburst": "his plate armor bursting outward in shards with coral light exploding from the cracks.",
        "grinder": "whirling many chains with blades on them round himself in a blurred ring.",
        "undertow": "in a long heavy sea-dark coat over iron plate, commanding a whirlpool of great iron chains that flies round him through the air like dark water, hooks turning in it.",
        "thorned_king": "crowned with a ring of iron thorns, spiked armor grown into a throne-like mantle, blood-red cloth.",
        "vengeance": "his armor glowing red hot from blows it took, handprints and dents shining, fists together.",
    },
    "tamsin": {
        "base": "crouched with a curved knife in each hand.",
        "nightblade": "half vanished into black smoke, only one arm, a long thin blade and her eyes clear.",
        "headhunter": "carrying a big notched executioner's axe over her shoulder, tokens and tags hung from her belt.",
        "garrote": "pulling a thin bright wire taut between two gloved fists.",
        "phantom": "made only of dark violet smoke inside an empty hood, a blank white mask floating in it, two pale curved blades, her edges drifting off in strokes of smoke.",
        "veilmaster": "throwing out a huge cloak of living shadow with small stars of light in it, daggers floating.",
        "executioner": "in a black hood with a tall crescent axe bigger than she is, its edge glowing coral.",
        "bloodtrail": "mid sprint, low to the ground, long red ribbons streaming behind her, twin hooked knives.",
        "strangler": "with many long black silk cords uncoiling from her sleeves like spider legs.",
        "pinmaster": "with a fan of long bright needles in each hand and threads running from them into the ground.",
    },
    "aldous": {
        "base": "holding up a bronze hand bell.",
        "chorister": "singing with a hand on his heart, an open hymn book, small bronze bells sewn on his sleeves.",
        "windcaller": "leaning on a tall staff hung with bronze wind chimes, hair and robe blown forward by wind.",
        "bellwarden": "carrying a heavy church bell on his back by a chain, a bronze striker in his hand.",
        "grand_chorus": "arms wide as a conductor, a ring of floating bronze bells and pale singing masks round him.",
        "wellspring": "pouring glowing pale water of light from an upturned bell, it streams up round him.",
        "long_wind": "blowing a very long curved bronze horn, the wind made of long sweeping strokes.",
        "singing_arrows": "his staff turned into a great harp-bow of bronze, small bells flying from it like arrows.",
        "the_great_bell": "standing under a colossal cracked bronze bell that hangs over his shoulders like a cloak, coral light under it.",
        "requiem": "in a long black hooded funeral robe down to the ground, a bare white skull inside the hood, tolling a black iron hand bell held out before him, a violet stole, pale ghosts drifting off him.",
    },
    "severine": {
        "base": "one clawed hand held out, a thread of blood floating over it.",
        "bloodglut": "her gown swollen into heavy dark red folds, wine-dark blood brimming from a great goblet.",
        "plaguebearer": "swinging a smoking iron censer, sickly yellow-green haze, a beaked half mask.",
        "hemomancer": "blood drawn from her own cut palms curling round her in floating blades.",
        "leviathan": "risen on a huge dark red wave of blood with the shape of a sea beast's jaws behind her.",
        "sanguine_nova": "blood bursting outward from her in a ring of bright crimson spikes, arms thrown back.",
        "gravecaller": "in a crown of finger bones, a grave lantern in hand, skeletal hands reaching up at her hem.",
        "pestilence": "in a long beaked plague mask and a cloak of flies and sickly yellow-green smoke.",
        "blood_tide": "half her gown turned to a pouring tide of blood that runs down and spreads, eyes glowing.",
        "blood_rite": "holding a curved ritual knife over a burning bowl, red sigils floating round her head like a crown.",
    },
    "edric": {
        "base": "holding a round ward of pale blue light on one palm.",
        "aegis": "carrying a tall kite shield of carved bone and blue glass light.",
        "tithe_collector": "with an iron-bound collection chest on a chain and a long-handled brass scale.",
        "psalmist": "reading from a huge floating open psalter whose letters rise as pale blue light.",
        "bastion_of_saints": "with a ring of tall stained-glass shields standing round him like chapel windows.",
        "reforged_ward": "holding a shield broken in pieces that float together, joined with seams of molten gold.",
        "golden_aegis": "with a great round shield of beaten old gold like a sun, gold leaf flaking from his vestment.",
        "collector_of_debts": "in a tall miter with a huge iron key ring, chains of coins hung round his shoulders, a ledger.",
        "choir_of_wards": "singing, with many small round wards of blue light circling him like a choir.",
        "evensong": "with candle stubs burning all over his shoulders and miter, evening blue light, a small bell.",
    },
    "ilse": {
        "base": "holding a live flame in one bare hand.",
        "furnace": "in a heavy iron breastplate with a grated furnace door in it, white-hot inside, soot-black arms.",
        "wildfire": "running, her hair and hem one long wild flame, fire catching on the ground behind her.",
        "ember_choir": "singing with embers flying from her mouth and hands like birds.",
        "blast_furnace": "with two great smoking chimneys of iron on her back and molten metal running down her arms.",
        "crucible": "lifting a glowing crucible that pours liquid light, her arms cracked like cooling lava.",
        "living_flame": "her body turned to flame, only dark eyes and hands left in it.",
        "ring_of_fire": "inside a wheel of fire that turns round her, arms spread.",
        "cinder_saint": "with a halo of burning coals and a mantle of ash, hands pressed together, eyes closed.",
        "kindred_flame": "holding a warm hearth flame against her chest, small flames like children round her hem.",
    },
    "ottilie": {
        "base": "a bubbling glass flask in each hand.",
        "catalyst": "goggles down, throwing two flasks, one ember orange and one sickly green, that crack together.",
        "transmuter": "holding a lump of lead half turned to gold over a small brazier, gold dust on her gloves.",
        "apothecary": "with a wooden pack of drawers and hanging herbs on her back, holding out a small blue tonic.",
        "grand_reaction": "with a copper still on her back boiling over, orange and green fumes twisting together above her.",
        "solvent": "a bulbous glass helmet on, spraying a stream of dissolving pale acid from a brass hose.",
        "midas_touch": "her right arm turned to solid old gold, coins falling from it, gold spreading over her coat.",
        "grand_transmutation": "inside a floating ring of brass alchemical circles, lifting a glowing red stone.",
        "panacea": "with a tall staff ending in a glass vial of ivory light, snakes of herbs round it, a white apron.",
        "mana_flood": "pouring out a great glass amphora of glowing blue liquid that floods round her boots.",
    },
    "kestra": {
        "base": "a short spear in hand and a hawk glove on the other.",
        "cinderhound": "in singed furs with a hound's skull on her shoulder, holding a burning torch spear.",
        "serpent_keeper": "with a thick green-black viper coiled round her arms and shoulders, scaled bracers.",
        "packleader": "howling, a wolf pelt over her head, two hunting knives, claw marks painted on her arms.",
        "hellhound": "in a cloak of fire with horned hound-skull armor, a spear of molten iron.",
        "firestarter": "throwing burning brands from a sling of chain, sparks in her braids.",
        "viper_queen": "crowned with a hood of living cobras, a scaled green mantle, a venom-wet curved blade.",
        "brood_mother": "with many small snakes and eggs woven in her furs, a serpent-headed staff.",
        "alpha": "a huge white wolf pelt with the jaws over her brow, a heavy bone club, standing over the pack.",
        "wild_hunt": "with great antlers, blowing a hunting horn, ghostly hounds of pale strokes running round her legs.",
    },
    "lucan": {
        "base": "holding a small silver hand mirror.",
        "mirrorwright": "with tall shards of mirror floating round him, each showing his face.",
        "veilweaver": "drawing a sheer grey veil across himself, half of him gone behind it.",
        "puppeteer": "fingers spread with silver strings running down from them to a small jointed puppet.",
        "thousand_faces": "with many copies of his face fanned out behind his head like a peacock's tail.",
        "true_reflection": "stepping out of a tall cracked mirror, his reflection reaching with him.",
        "unseen_host": "in a cloak of starless black where hidden eyes and blades show, a finger to his lips.",
        "night_veil": "his coat turned to a night sky that pours to the ground, a thin moon behind his head.",
        "grand_puppeteer": "with six long jointed wooden arms on his back all pulling silver strings.",
        "marionette": "his own limbs jointed like a white porcelain puppet, a cross of wood held over a stolen puppet.",
    },
    "hob": {
        "base": "one hand on a knobbly cudgel, the other weighing a coin purse.",
        "hoarder": "swinging a sack bursting with gold coins like a hammer.",
        "fence": "coat held open to show rows of stolen rings, knives and watches, a sly look.",
        "bounty_hunter": "with a crossbow, a wide patched hat and wanted papers pinned all over his coat.",
        "dragons_hoard": "sitting high on a pack grown to a heap of treasure, a small dragon's skull for a hat.",
        "golden_idol": "carrying a squat golden idol bigger than he is on his back, its eyes glowing.",
        "black_market": "in a tall folding stall worn like a cloak, black lanterns and strange relics hung on it.",
        "silver_tongue": "in a fine stolen velvet coat with a silver tongue-shaped medal, bowing with a flourish, coins mid-air.",
        "manhunter": "with a huge iron man-trap on his back, a heavy crossbow, a cold hard look and a skull token.",
        "price_on_their_heads": "nailing a burning wanted poster to the air with a dagger, dozens more fluttering round him.",
    },
}

BEASTS = {
    "heroes/grit/base": "a rough grey-brown hunting hound with a scarred muzzle, embers glowing in its ruff, a leather collar.",
    "heroes/viper/base": "a thick green-black cobra, its long legless body coiled in a heap on the ground and its front reared up high to strike, its hood spread wide, venom-green eyes. No legs.",
    "heroes/brindle/base": "a lean brindled wolf hound with a torn ear, running, a bone bead collar.",
    "heroes/nestling/base": "a small newly hatched green viper half out of a broken leathery egg.",
}

ENEMIES = {
    "rift_pup": ("CREATURE", 1, "a small ragged wolf pup monster with matted black fur, too-large jaws, hide split by thin glowing coral cracks, short bone spines on its back, low and round."),
    "rift_hound": ("CREATURE", 1, "a gaunt monstrous hound prowling low, black hide split open by glowing coral-red cracks, long bone spines along its back, no eyes."),
    "hound_alpha": ("CREATURE", 1, "a huge monstrous black hound with a heavy mane of bone spines like a crown, three glowing coral gashes down its chest, jaws open."),
    "hunt_hound": ("CREATURE", 1, "a lean long-legged black hound at full run, ash-grey muzzle, thin coral cracks along its ribs."),
    "ash_hound": ("CREATURE", 1, "a skeletal hound of charred black bones, a bare burnt skull with open jaws, grey ash crumbling off it in big flakes, embers glowing inside its rib cage. No fur, no spots."),
    "ashling": ("FIGURE", 1, "a small hunched imp made of black cinders and burnt twigs, its chest a live coal glowing ember orange, thin arms, smoke curling off its back."),
    "cinder_moth": ("CREATURE", 1, "a great ragged moth in flight with ash-grey wings burnt at the edges, a glowing ember body."),
    "hollow_archer": ("MONSTER", 1, "a tall empty hooded brown-black cloak standing by itself, only darkness and two coral points inside the hood, thin arms and fingers of bare white bone drawing a black bow."),
    "rift_worn_sentinel": ("MONSTER", 1, "a towering giant of worn grey castle stone and rusted iron bands, immensely broad shoulders like broken battlements, a tiny head sunk between them with one coral slit, thick uneven legs of piled blocks, one arm carrying a slab of a castle door as a shield, coral light in its cracks, moss."),
    "cairn_guardian": ("MONSTER", 1, "a hulking giant built only of stacked grey grave stones and bleached bones, boulders for shoulders and fists, a cairn of flat stones for a head, prayer rags tied round it, coral light glowing between the stones."),
    "bog_lurker": ("CREATURE", 1, "a wide squat swamp monster, half toad and half mud bank, dripping black mud and hanging roots, dead reeds growing on its back, a huge open mouth of peg teeth."),
    "gloam_witch": ("FIGURE", 1, "a bent crone in layered black rags with a tall crooked branch crown, long hands holding a violet flame, no eyes."),
    "gloam_totem": ("MONSTER", 1, "a tall standing totem of lashed black branches, animal skulls and rags, a violet flame burning in its middle."),
    "old_mother_ash": ("MONSTER", 1, "an enormous giantess of burnt wood, cracked charcoal all over with fire under it, a crown of dead burning trees for a head, long claws of burnt branches, a spreading gown of smoke and ash, small cinder imps clinging to its hem."),
    "mire_eel": ("CREATURE", 2, "a huge thick black eel monster rearing up in an S, a gaping mouth full of long needle teeth, ragged fins like torn sails down its back, cold green light along its side."),
    "reedline_slinger": ("MONSTER", 2, "a thin stooped marsh raider all bundled out of dry reeds and rushes, a big bleached fish skull for a mask, whirling a leather sling with a stone in it."),
    "tidecaller": ("MONSTER", 2, "a drowned priest's heavy waterlogged green robe standing by itself, water pouring out of its sleeves, only cold green light where a face would be under the hood, a tall staff of branching bone-white coral, strings of shells and weed hung on it."),
    "choir_tidecaller": ("MONSTER", 2, "a drowned singer's pale bone-white vestment standing by itself, water and weed streaming off it, a huge crown of spiral shells, its head thrown back and cold green light pouring up out of its open throat, arms spread."),
    "drowned_warden": ("MONSTER", 2, "a hulking suit of green bronze plate armor grown over with barnacles and mussels, black water and cold green light behind the visor and nobody inside, a great round shield crusted with shells, long weed hanging from it."),
    "drowned_bellringer": ("MONSTER", 2, "a hooded monk of dripping river weed and rotten cloth, bent double under an enormous green bronze church bell with its mouth downward, chained on its back, no face under the hood."),
    "drowned_thrall": ("MONSTER", 2, "a drowned corpse wading forward, swollen grey-green flesh gone to barnacles and river weed, a torn fishing net dragged over it, long dangling arms, two hollow black sockets and no other features."),
    "glass_shambler": ("MONSTER", 2, "a lumbering giant made only of huge jagged shards of dark green bottle glass standing on end, no head, shoulders like broken window panes, two heavy arms of long splinters, cold light shining through the edges."),
    "brood_shambler": ("MONSTER", 2, "a lumbering giant made only of thick cracked sheets of milky pale green glass, no head, its belly a hollow glass bowl with small glowing glass spiders inside."),
    "glass_shard": ("CRAWLER", 2, "a small spider made only of six long dark green glass splinters joined at one glowing point."),
    "jagged_shard": ("CRAWLER", 2, "a small crawling thing made only of black jagged glass blades, all edges, like a broken star walking."),
    "clouded_shard": ("CRAWLER", 2, "a small crab made only of a cluster of thick frosted white glass crystals on six short pointed glass legs, no head, pale fog glowing inside it."),
    "matron_shard": ("CRAWLER", 2, "a small crawling thing made only of pale bright glass splinters in a ring round a cold green light."),
    "glass_matron": ("MONSTER", 2, "a tall queen made all of cathedral window glass, green and bone panes in a black lead frame, a wide bell of broken shards for a skirt, a cracked glass mask."),
    "mournwater": ("MONSTER", 2, "an enormous weeping wave of black water rising out of a lake, wrapped in drowned robes, a pale mask with long tear streaks, many drowned hands held in its folds, cold green light within."),
    "cliffmite": ("CREATURE", 3, "a flat many-legged stone tick with a shell like broken slate, magenta light under the plates."),
    "cragram": ("CREATURE", 3, "a heavy mountain ram made of rough violet-grey stone, huge curled horns, head lowered to charge."),
    "herd_cragram": ("CREATURE", 3, "a stocky stone ram with cracked curled horns, dusty charcoal rock, standing firm."),
    "great_cragram": ("CREATURE", 3, "a giant ancient stone ram with colossal curled horns split by magenta light, small dead trees on its back."),
    "gulf_angler": ("CREATURE", 3, "a floating deep-sea angler monster in the air, a vast toothed mouth, ragged fins, a white-hot lure hanging before it."),
    "spire_chanter": ("MONSTER", 3, "a very tall thin violet-grey robe with a cluster of tall crystal spires where a head would be, crystal hands folded, magenta light humming inside."),
    "mirrorwight": ("MONSTER", 3, "a thin dead courtier in torn violet silk finery and a ruined lace collar, an empty oval silver mirror in place of its head, long white gloves, a thin rapier."),
    "unbinder": ("MONSTER", 3, "a tall hooded robe of burnt wine, empty but for two magenta points, wrapped in broken chains and wax seals coming undone, long iron hooks for hands."),
    "mirror_queen": ("MONSTER", 3, "a tall terrible queen of mirrors, a vast spreading gown made of long broken mirror shards that catch magenta light, a crown of tall silver blades, a blank silver mask split down the middle."),
    "heart_of_the_rift": ("MONSTER", 3, "a colossal beating heart of black stone and burning white light held in a cage of broken floating rock, magenta veins, long roots of light hanging under it."),
}


# How tall each one stands (a person: 390), where the figure it replaces doesn't
# say it right: beasts are long, bosses tower, and whoever crouches is low.
HEIGHTS = {
    "heroes/tamsin/base": 290, "heroes/maren/deadeye": 310, "heroes/maren/trapper": 300,
    "enemies/rift_pup": 130, "enemies/rift_hound": 180, "enemies/hunt_hound": 200, "enemies/ash_hound": 225, "enemies/hound_alpha": 330,
    "enemies/cinder_moth": 200, "enemies/bog_lurker": 260, "enemies/gloam_totem": 330, "enemies/gloam_witch": 400,
    "enemies/rift_worn_sentinel": 500, "enemies/cairn_guardian": 450, "enemies/old_mother_ash": 760,
    "enemies/mire_eel": 300, "enemies/drowned_thrall": 350, "enemies/drowned_warden": 480, "enemies/choir_tidecaller": 440,
    "enemies/glass_shambler": 420, "enemies/brood_shambler": 420, "enemies/glass_matron": 620, "enemies/mournwater": 760,
    "enemies/glass_shard": 120, "enemies/jagged_shard": 130, "enemies/clouded_shard": 110, "enemies/matron_shard": 130,
    "enemies/cliffmite": 130, "enemies/cragram": 260, "enemies/herd_cragram": 250, "enemies/great_cragram": 400,
    "enemies/gulf_angler": 190, "enemies/spire_chanter": 480, "enemies/unbinder": 460, "enemies/mirror_queen": 640,
    "enemies/heart_of_the_rift": 720,
}


def figures():
    """Every figure's key, its kind of picture, and its words."""
    out = {}
    for hero, forms in FORMS.items():
        body, _ = WHO[hero]
        for form, look in forms.items():
            words = "%s, %s" % (body, look)
            out["heroes/%s/%s" % (hero, form)] = ("FIGURE", words, 0)
    for key, look in BEASTS.items():
        out[key] = ("CREATURE", look, 0)
    for id_, (kind, act, look) in ENEMIES.items():
        out["enemies/" + id_] = (kind, look, act)
    return out


if __name__ == "__main__":
    import json
    import pathlib
    listed = json.loads((pathlib.Path(__file__).resolve().parents[3] / "art/packs/riftkit/figures/figures.json").read_text())
    mine = figures()
    print(len(mine), "missing:", sorted(set(listed) - set(mine)), "extra:", sorted(set(mine) - set(listed)))
