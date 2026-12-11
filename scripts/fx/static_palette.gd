class_name StaticPalette
extends RefCounted
## The Static act's colours ("Static Between Stations", docs/art-style.md §3b):
## deep indigo voids, electric cyan, hot magenta, signal red and a sickly green
## for "clear" moments; muted purple fog, rust and scan-line grey. Locked for
## the act by its design doc; the darkest is an indigo, never pure black.

const VOID := Color("0a0b14")               # the deepest indigo-black
const NIGHT := Color("12142a")
const INDIGO := Color("1d2045")
const FOG := Color("3a2d5c")                # muted purple fog
const FOG_LIGHT := Color("5b4a85")
const CYAN := Color("00f0ff")               # electric cyan: signal, wires, lasers
const CYAN_DIM := Color("0a7f8c")
const CYAN_DEEP := Color("0b3a4a")
const MAGENTA := Color("ff2e9f")            # hot magenta: echoes, warnings
const MAGENTA_DIM := Color("7a1a52")
const RED := Color("ff3b3b")                # signal red: beams that hurt, over-wired
const GREEN := Color("39ff14")              # "clear" moments: a node done, the switch
const GREEN_DIM := Color("1f7a1a")
const RUST := Color("7a4a3a")               # desaturated rust on the towers
const RUST_DARK := Color("4a2e2a")
const SCAN := Color("8a93a6")               # pale scan-line grey
const SCAN_DARK := Color("4a5066")
const HOT := Color("e8fdff")                # the brightest: a wire being dragged
const WARM := Color("f2bc58")               # the van's warm light (the only warm colour)
