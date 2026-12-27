"""Where the pictures are: every screen's scene, the arena's backdrops, and the small
things, in their own words (recipe.py has the ones they share). Words sit on
most of these, so each says which part stays dark and quiet."""

# The words go down the left, so what there is to see is on the right.
LOW = "It stands in the right third of the picture, close and large, lit by the tear. The left two thirds fall away into deep brown-black shadow: broken black cliffs and dim streaked rust clouds, barely seen, with nothing standing in them."
MID = LOW
# A shop's: the keeper stands at the left, before it, and the wares go down the right.
LEFT = "It stands in the left third of the picture, close and large. The right two thirds fall away into deep brown-black shadow: broken black cliffs and dim streaked rust clouds, barely seen, with nothing standing in them."
# A backdrop's: the stage is painted over it (stage.py).
HOLLOW = "The middle of the picture is dark, quiet and empty."

# path under ui/: (kind, act, words)
SCENES = {
    "backgrounds/title": (1, "A vast jagged tear of molten ivory and coral light splits a black storm sky from top to bottom, right of center. Three small cloaked travelers seen from behind stand on a dark broken ridge looking up at it, one in red, one in bone white, one in moss green, rim-lit by the tear. The left third of the picture is empty dark sky, quiet and low in contrast."),
    "backgrounds/draft": (1, "In the left third a single flat ledge of pale rock juts out low in the foreground, empty, lit from behind by a tall ember-coral rift in the sky. The right two thirds are one huge quiet near-black rock wall in a few broad dark slabs, almost empty."),
    "backgrounds/loadout": (1, "The inside of a great overhang of black broken rock at night. A wide empty flat floor of ash-brown stone slabs fills the lower third of the picture from edge to edge. The back wall is deep brown-black broken cliff, dim and quiet, and a low ember fire just out of sight at the right edge rakes warm coral light along the floor and the lowest rocks. Nobody, nothing standing."),
    "backgrounds/practice": (1, "An old walled training yard cut into the rock at dusk, straw dummies and broken spears standing in it, a thin coral line of light in the clouds. " + MID),
    "backgrounds/codex": (1, "A cave archive, leaning towers of old books and loose pages stacked against the rock, one small lamp burning on them. " + MID),
    "backgrounds/route_act1": (1, "A wide valley of black broken cliffs and dead fields under a storm sky, a far jagged tear of ivory and coral light on the horizon. " + MID),
    "backgrounds/route_act2": (2, "A wide drowned lake between black reed banks, half-sunken bell towers in fog, a far milky green tear of light reflected in still water. " + MID),
    "backgrounds/route_act3": (3, "Broken islands of violet-black rock hanging over an endless pit, narrow stone bridges, a white-hot tear crowned with magenta above. " + MID),
    "backgrounds/camp_waystone": (1, "A lonely tall carved waystone on a hill at night with a small campfire at its foot, blankets and packs round it. " + LOW),
    "backgrounds/camp_chapel": (1, "A small roofless ruined chapel at night, a campfire on its floor, one standing arch, a pale broken statue. " + LOW),
    "backgrounds/camp_hunters_blind": (1, "A hunter's hide of branches in a black forest at night, hanging furs and a low hidden fire. " + LOW),
    "backgrounds/camp_rift_scar": (1, "A camp beside a long glowing crack in the ground, coral light from below, bent black trees. " + LOW),
    "backgrounds/event_ashes_of_a_band": (1, "The cold remains of another band's camp: three empty bedrolls, broken shields, ash drifting over a dead fire. " + LOW),
    "backgrounds/event_bleeding_tear": (1, "A small tear in the air low over a field, dripping thick red light onto the grass like blood. " + LOW),
    "backgrounds/event_carrion_birds": (1, "A huge dead beast on a hill covered in black carrion birds taking off into a rust sky. " + LOW),
    "backgrounds/event_kneeling_knight": (1, "A lone knight in ruined armor kneeling in the rain before a sword stuck in the earth, face hidden. " + LOW),
    "backgrounds/event_mirror_pool": (1, "A perfectly still black pool in a ring of stones that reflects a different, brighter sky. " + LOW),
    "backgrounds/event_old_well": (1, "An old stone well in a dead orchard at night, a faint coral light rising out of it. " + LOW),
    "backgrounds/event_rift_merchant": (1, "A tall hooded merchant with too many arms behind a small table of glowing jars under a crooked black tree. " + LOW),
    "backgrounds/event_whispering_stones": (1, "A circle of tall leaning stones in fog with faint faces worn in them, a path leading in. " + LOW),
    "backgrounds/rift_tear": (1, "Standing at the very edge of a towering open tear of molten ivory and coral light, black rocks lifting off the ground towards it. " + LOW),
    "backgrounds/oath": (1, "A black stone altar standing alone on a rock ledge in the open at night, a single tall candle burning on it and a blood-red cloth hung over it, a broken sword laid across. " + LOW),
    "backgrounds/won": (1, "The same land at daybreak, changed: the storm has opened, the whole sky glows warm ivory and pale gold, and where the tear was there is only a thin closed scar of light. Three small cloaked travelers seen from behind stand on the rock at the right, the sunrise full on them. The left two thirds are quiet open sky and dark cliffs with long soft light on their edges."),
    "backgrounds/lost": (1, "Three swords stuck in a dark hill under falling ash, a wide red tear open above, nobody left. " + LOW),
    "map/act_map": (1, "A vast dark gorge seen from high up: a broken road of seven flat pale rock shelves, like huge stepping stones, winds in an S from the lower left foreground, to the right, back to the left, and away to a blazing ember-coral tear in the storm sky at the upper right. The near shelves are large, the far ones small. Black depths between them, rust mist, dark cliffs on both sides."),
    "shops/pedlar_scene": (1, "An old wooden pedlar's cart piled high with bundles, sacks and copper pots, hung with small lanterns, stopped under a black broken cliff at night, warm lamplight on the wet rock round it. " + LEFT),
    "shops/magpie_scene": (1, "A huge dead black tree growing out of broken rock at night, a crooked stall of planks between its roots, hung all over with stolen silver, keys, broken mirrors and feathers that catch cold pale light. " + LEFT),
    "arena/backdrop": (1, "Wide view of black broken floating cliffs around an empty dark hollow in the middle, a storm sky of rust and ash, far off at the upper right a jagged tear of molten ivory and coral light in the sky. " + HOLLOW),
    "arena/backdrop_act2": (2, "Wide view of a black drowned lake ringed by reeds, sunken arches and leaning bell towers in pale fog, a cold milky green tear of light low at the upper right. " + HOLLOW),
    "arena/backdrop_act3": (3, "Wide view of shattered violet-black islands floating over an endless pit, a white-hot tear with a rim of magenta at the upper right throwing hard light. " + HOLLOW),
}

KEEPERS = {
    "shops/pedlar": "a weathered old pedlar bent under a mountain of bundles, pots and lanterns, a wide floppy hat, a long grey beard, leaning on a stick.",
    "shops/magpie": "a tall bird-headed dealer with a long black beak and a cloak of black and white feathers, rings on every claw, holding up a small cold lantern.",
}

PROPS = {
    "broken_column": "broken stub of a thick stone column",
    "fallen_capital": "fallen carved stone capital lying on its side",
    "headless_statue": "headless broken stone statue of a robed figure on a plinth",
    "rift_altar": "low black stone altar with glowing cracks",
    "rift_crystal": "cluster of rough glowing crystals growing out of a rock",
}

STONES = {1: "Warm grey bone stone, coral light in the cracks.", 2: "Wet green-black stone with weed, milky green light in the cracks.", 3: "Violet-black slate, magenta light in the cracks."}
