class_name StaticPalette
extends RefCounted
## The Static act's colours ("Static Between Stations", docs/art-style.md §3b).
## Taken from the user's overworld references (2026-12-11): ink-black petrol
## voids, teal water and fog, a soft glowing teal for the signal, coral and
## pink rock, moon green, a cream paper white; signal red and the van's warm
## amber as accents. The SpriteCook art (assets/static/) is drawn in these.
## The darkest is an ink with a green cast, never pure black.

const VOID := Color("141516")               # the deepest ink
const NIGHT := Color("1b1d1d")
const INDIGO := Color("1f3132")             # (the name stays) petrol: the void sea, deep shadow
const FOG := Color("2a4b49")                # teal fog
const FOG_LIGHT := Color("466a6b")
const CYAN := Color("7fe0cf")               # the signal's glow: wires, lasers, beacons
const CYAN_DIM := Color("2a6471")
const CYAN_DEEP := Color("223338")
const MAGENTA := Color("df5f79")            # coral-pink: echoes, warnings
const MAGENTA_DIM := Color("7c3346")
const RED := Color("ef3a1c")                # signal red: beams that hurt, over-wired
const GREEN := Color("86c48a")              # "clear" moments (the moon's green): a node done, the switch
const GREEN_DIM := Color("408155")
const RUST := Color("87433a")               # rust on the towers
const RUST_DARK := Color("352121")
const SCAN := Color("8ca6a5")               # pale mist / scan lines
const SCAN_DARK := Color("466a6b")
const HOT := Color("f2e9e2")                # the brightest: paper cream
const WARM := Color("f4ac4c")               # the van's warm light, sun and moon amber
const CORAL := Color("d35856")              # lit rock
const PINK := Color("cb4a63")
const PLUM := Color("96466d")
const SALMON := Color("e69a95")
const PAPER := Color("dbcfcb")
const MOON := Color("529867")
const DUSK := Color("e5401f")               # Sync Signal's red-orange skies
const EMBER := Color("f4842e")
const BLOOD := Color("4a0d0a")
