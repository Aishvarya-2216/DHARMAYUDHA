class_name CharacterDatabase
extends RefCounted
## All 43 fighters (Section 3). Row format:
## [id, name, faction, archetype, weapon, height, bulk, crown, tail, bio]
## Stats derive from archetype base (below) with per-character variation;
## the 8 priority heroes have explicit differentiated movesets in Fighter.

const ARCHETYPE_STATS := {
	"archer": {"hp": 950.0, "stam": 110.0, "speed": 6.4, "dmg": 11.0, "def": 0.10, "range": 3.4, "resist": 0.0, "ai": "archer"},
	"swordsman": {"hp": 1000.0, "stam": 100.0, "speed": 6.0, "dmg": 12.0, "def": 0.15, "range": 2.8, "resist": 0.1, "ai": "balanced"},
	"gada": {"hp": 1150.0, "stam": 100.0, "speed": 5.2, "dmg": 16.0, "def": 0.18, "range": 2.5, "resist": 0.35, "ai": "heavy"},
	"grappler": {"hp": 1100.0, "stam": 120.0, "speed": 5.8, "dmg": 13.0, "def": 0.12, "range": 2.2, "resist": 0.25, "ai": "grappler"},
	"illusion": {"hp": 900.0, "stam": 130.0, "speed": 6.8, "dmg": 10.0, "def": 0.08, "range": 3.0, "resist": 0.0, "ai": "illusion"},
	"heavy": {"hp": 1350.0, "stam": 90.0, "speed": 4.4, "dmg": 18.0, "def": 0.22, "range": 2.7, "resist": 0.55, "ai": "heavy"},
	"agile": {"hp": 950.0, "stam": 125.0, "speed": 7.0, "dmg": 10.0, "def": 0.10, "range": 2.4, "resist": 0.05, "ai": "agile"},
	"spear": {"hp": 1020.0, "stam": 105.0, "speed": 5.8, "dmg": 13.0, "def": 0.14, "range": 3.6, "resist": 0.15, "ai": "balanced"},
}

# id, name, faction, archetype, weapon, height, bulk, crown(0-4), tail, biography
const ROWS := [
	["rama", "Rama", "Dharma", "archer", "Divine Bow (Kodanda)", 1.0, 1.0, 1, false, "Prince of Ayodhya, maryada-purushottama. Fictional game kit: charged & rapid arrows, Brahmastra-inspired ultimate."],
	["lakshmana", "Lakshmana", "Dharma", "archer", "Bow & Sword", 0.99, 0.95, 2, false, "Rama's devoted brother. Rapid precision archery, counters and celestial-weapon specials (fictional mechanics)."],
	["hanuman", "Hanuman", "Dharma", "gada", "Gada (Mace)", 1.08, 1.25, 2, true, "Son of Vayu, embodiment of strength and devotion. Gada strikes, leaps, aerial slams (fictional kit)."],
	["sugriva", "Sugriva", "Dharma", "grappler", "Claws & Fists", 1.0, 1.1, 1, true, "Vanara king of Kishkindha. Blinding melee chains, grapples, relentless aggression."],
	["angada", "Angada", "Dharma", "grappler", "Fists & Gada", 1.02, 1.15, 2, true, "Crown prince of Kishkindha; his embassy to Lanka preceded the war."],
	["jambavan", "Jambavan", "Dharma", "heavy", "Fists", 0.95, 1.4, 0, false, "Elder bear-king, witness of ages, who reminded Hanuman of his strength."],
	["nala", "Nala", "Dharma", "agile", "Hammer", 0.98, 1.05, 0, true, "Vanara engineer, architect (with Neela) of Rama Setu."],
	["neela", "Neela", "Dharma", "agile", "Hammer & Stones", 0.98, 1.0, 0, true, "Vanara commander and bridge-builder of Rama Setu."],
	["vibhishana", "Vibhishana", "Dharma", "illusion", "Sword & Maya", 1.03, 1.0, 1, false, "Rakshasa prince who chose dharma; crowned king of Lanka after the war."],
	["bharata", "Bharata", "Dharma", "archer", "Bow", 1.0, 1.0, 1, false, "Rama's brother who ruled Ayodhya with Rama's sandals on the throne."],
	["shatrughna", "Shatrughna", "Dharma", "swordsman", "Sword & Bow", 0.99, 0.98, 2, false, "Youngest brother of Rama; slayer of Lavanasura in later tradition."],
	["jatayu", "Jatayu", "Dharma", "agile", "Talons", 1.05, 1.1, 0, false, "King of vultures who fought Ravana trying to rescue Sita."],
	["sushena", "Sushena", "Dharma", "swordsman", "Sword", 0.96, 1.0, 0, true, "Vanara elder and healer; identified the Sanjeevani herb."],
	["gavaksha", "Gavaksha", "Dharma", "agile", "Fists", 0.97, 1.05, 0, true, "Vanara warrior of Sugriva's host."],
	["gandhamadana", "Gandhamadana", "Dharma", "agile", "Fists", 0.97, 1.05, 0, true, "Vanara warrior of Sugriva's host."],
	["mainda", "Mainda", "Dharma", "grappler", "Fists", 1.0, 1.15, 0, true, "Vanara twin warrior, son of the Ashvins in tradition."],
	["dvivida", "Dvivida", "Dharma", "grappler", "Fists & Gada", 1.0, 1.15, 0, true, "Vanara twin warrior, son of the Ashvins in tradition."],
	["kesari", "Kesari", "Dharma", "gada", "Gada", 1.04, 1.2, 0, true, "Vanara chief, father of Hanuman."],
	["ravana", "Ravana", "Adharma", "swordsman", "Chandrahara Sword & Astra", 1.06, 1.12, 3, false, "Ten-headed king of Lanka, master of Vedas and mantra. Sword, magic projectiles, ten-headed cinematic ultimate (fictional kit)."],
	["meghnad", "Meghnad", "Adharma", "illusion", "Illusion Bow & Nagapasha", 1.0, 0.98, 1, false, "Indrajit, conqueror of Indra. Illusions, concealment, magical arrows, Nagapasha-inspired bonds (fictional mechanics)."],
	["kumbhakarna", "Kumbhakarna", "Adharma", "heavy", "Fists & Clubs", 1.3, 1.55, 2, false, "Giant brother of Ravana, cursed to long sleep; shockwaves, grabs, huge knockback resistance."],
	["atikaya", "Atikaya", "Adharma", "heavy", "Spear & Bow", 1.12, 1.25, 1, false, "Son of Ravana, nearly invulnerable by boon; felled by Lakshmana with Brahmastra."],
	["akshayakumara", "Akshayakumara", "Adharma", "archer", "Bow", 0.98, 0.95, 2, false, "Youngest son of Ravana, killed by Hanuman in Ashoka Vatika."],
	["narantaka", "Narantaka", "Adharma", "swordsman", "Sword", 1.0, 1.05, 2, false, "Rakshasa commander of Lanka's host."],
	["devantaka", "Devantaka", "Adharma", "gada", "Gada", 1.05, 1.2, 2, false, "Rakshasa commander, brother of Narantaka."],
	["trishira", "Trishira", "Adharma", "archer", "Bow & Sword", 1.02, 1.1, 2, false, "Three-headed rakshasa warrior."],
	["prahasta", "Prahasta", "Adharma", "swordsman", "Sword", 1.04, 1.15, 1, false, "General of Lanka, veteran of the Deva-Asura war."],
	["akampana", "Akampana", "Adharma", "swordsman", "Sword", 1.0, 1.05, 2, false, "Rakshasa commander sent against Hanuman."],
	["dhumraksha", "Dhumraksha", "Adharma", "archer", "Bow", 1.0, 1.0, 2, false, "Rakshasa commander killed by Hanuman."],
	["mahodara", "Mahodara", "Adharma", "gada", "Gada", 1.06, 1.25, 2, false, "Rakshasa general of Lanka."],
	["mahaparshva", "Mahaparshva", "Adharma", "spear", "Spear", 1.05, 1.2, 2, false, "Rakshasa general, son of Kumbhakarna in tradition."],
	["vajradamshtra", "Vajradamshtra", "Adharma", "swordsman", "Sword", 1.03, 1.15, 2, false, "Rakshasa commander of the night assault."],
	["virupaksha", "Virupaksha", "Adharma", "archer", "Bow", 1.02, 1.05, 2, false, "Rakshasa commander killed by Lakshmana."],
	["kumbha", "Kumbha", "Adharma", "heavy", "Club", 1.14, 1.35, 2, false, "Son of Kumbhakarna, giant of Lanka's host."],
	["nikumbha", "Nikumbha", "Adharma", "gada", "Gada", 1.1, 1.3, 2, false, "Son of Kumbhakarna, guardian of Nikumbhila in tradition."],
	["makaraksha", "Makaraksha", "Adharma", "spear", "Spear", 1.04, 1.15, 2, false, "Rakshasa warrior who challenged Rama at the shore."],
	["maricha", "Maricha", "Adharma", "illusion", "Maya & Bow", 0.99, 0.95, 0, false, "Shape-shifting rakshasa; the golden deer at Panchavati."],
	["subahu", "Subahu", "Adharma", "swordsman", "Sword", 1.0, 1.0, 0, false, "Rakshasa harassing Vishwamitra's sacrifice; slain by Rama."],
	["khara", "Khara", "Adharma", "swordsman", "Sword", 1.03, 1.15, 2, false, "Rakshasa chieftain of Janasthana, slain by Rama at Panchavati."],
	["dushana", "Dushana", "Adharma", "gada", "Gada", 1.05, 1.2, 2, false, "Rakshasa commander serving Khara."],
	["tataka", "Tataka", "Adharma", "illusion", "Maya & Claws", 1.02, 1.05, 0, false, "Rakshasi of the forest; first great foe Rama faced under Vishwamitra."],
	["baali", "Baali", "Independent", "grappler", "Golden Fists", 1.06, 1.3, 1, true, "Monkey king of Kishkindha, unmatched in strength. Wrestling, counters, grabs (fictional kit)."],
	["parashurama", "Parashurama", "Independent", "spear", "Parashu (Axe)", 1.02, 1.08, 4, false, "Bhargava Rama, axe-bearer avatar; broke Rama's bow in Mithila tradition."],
]

const SPECIALS := {
	"rama": ["Rapid Arrows x3", "Charged Arrow", "Divine Bow Stance", "BRAHMASTRA"],
	"lakshmana": ["Precision Volley", "Counter Stance", "Celestial Blades", "INDRASTRA"],
	"hanuman": ["Gada Slam", "Giant Leap", "Vayu Rush", "MAHAGADA · LANKA DAHANA"],
	"sugriva": ["Frenzy Flurry", "Wrestle Throw", "Vanara Rush", "KISHKINDHA TYPHOON"],
	"baali": ["Titan Grip", "Counter Wrestle", "Ground Rend", "BAALI'S WRATH"],
	"ravana": ["Astra Bolts", "Maya Barrage", "Celestial Swordfall", "DASHANAN · TEN-HEADED WRATH"],
	"meghnad": ["Illusion Decoy", "Nagapasha Bind", "Vanish Arrows", "INDRAJIT · NAGAPASHA"],
	"kumbhakarna": ["Shockwave Pound", "Crushing Grab", "Mountain Swing", "KUMBHAKARNA AWAKENS"],
}

static var _cache: Dictionary = {}

static func get_all_ids() -> Array:
	var out: Array = []
	for r in ROWS:
		out.append(String(r[0]))
	return out

static func get_def(id: String) -> CharacterDef:
	if _cache.has(id):
		return _cache[id]
	for r in ROWS:
		if String(r[0]) == id:
			var d := _make(r)
			_cache[id] = d
			return d
	return null

static func get_all() -> Array:
	var out: Array = []
	for r in ROWS:
		out.append(get_def(String(r[0])))
	return out

static func by_faction(f: String) -> Array:
	var out: Array = []
	for r in ROWS:
		if String(r[2]) == f:
			out.append(get_def(String(r[0])))
	return out

static func _make(r: Array) -> CharacterDef:
	var d := CharacterDef.new()
	d.char_id = StringName(String(r[0]))
	d.display_name = String(r[1])
	d.faction = String(r[2])
	d.archetype = String(r[3])
	d.weapon = String(r[4])
	d.height_scale = float(r[5])
	d.bulk = float(r[6])
	d.crown_style = int(r[7])
	d.has_tail = bool(r[8])
	d.biography = String(r[9])
	var base: Dictionary = ARCHETYPE_STATS.get(d.archetype, ARCHETYPE_STATS["swordsman"])
	var seedv := float(abs(hash(d.display_name)) % 100) / 100.0 ## deterministic variation 0..1
	d.max_health = float(base["hp"]) * (0.92 + 0.16 * seedv)
	d.max_stamina = float(base["stam"])
	d.move_speed = float(base["speed"]) * (0.95 + 0.1 * seedv)
	d.attack_damage = float(base["dmg"]) * (0.92 + 0.16 * seedv)
	d.defence = float(base["def"])
	d.attack_range = float(base["range"])
	d.knockback_resist = float(base["resist"])
	d.ai_style = String(base["ai"])
	_apply_colors(d, seedv)
	var sp: Array = SPECIALS.get(d.char_id, [])
	if sp.size() == 4:
		d.special_1 = sp[0]; d.special_2 = sp[1]; d.special_3 = sp[2]; d.ultimate_name = sp[3]
	else:
		var names := {"archer": ["Volley Arrows", "Charged Shot", "Arrow Rain", "ASTRA BARRAGE"],
			"swordsman": ["Sword Cyclone", "Lunging Slash", "Counter Stance", "CELESTIAL BLADEFALL"],
			"gada": ["Gada Smash", "Leap Slam", "Shockwave", "MOUNTAIN BREAKER"],
			"grappler": ["Flurry Punches", "Grab & Throw", "Rush Combo", "TITANBANE"],
			"illusion": ["Maya Decoy", "Vanish Strike", "Illusion Volley", "MAYA SHROUD"],
			"heavy": ["Shockwave Pound", "Crushing Grab", "Mountain Swing", "EARTHRENDING WRATH"],
			"agile": ["Swift Flurry", "Aerial Dive", "Sidestep Counter", "TEMPEST CUT"],
			"spear": ["Spear Lunge", "Whirlwind Spear", "Sky Pierce", "HEAVENPIERCER"]}
		var arr: Array = names.get(d.archetype, names["swordsman"])
		d.special_1 = arr[0]; d.special_2 = arr[1]; d.special_3 = arr[2]; d.ultimate_name = arr[3]
	d.combos = [
		{"name": "1-2-3 Chain", "inputs": "Light, Light, Light", "damage": "3 hits"},
		{"name": "Launcher", "inputs": "Back+Heavy", "damage": "High · juggle"},
		{"name": "Sweep", "inputs": "Back+Light", "damage": "Low · knockdown"},
		{"name": "Grapple", "inputs": "Heavy at close range", "damage": "Throw"},
	]
	return d

static func _apply_colors(d: CharacterDef, seedv: float) -> void:
	# Faction-driven palettes + per-character hue variation.
	var skins := [Color(0.72, 0.5, 0.34), Color(0.62, 0.42, 0.28), Color(0.8, 0.58, 0.4), Color(0.55, 0.38, 0.26)]
	d.skin_tone = skins[abs(hash(d.display_name)) % skins.size()]
	match d.faction:
		"Dharma":
			d.primary_color = Color(0.95, 0.55, 0.12).lerp(Color(0.95, 0.75, 0.25), seedv)
			d.cloth_color = Color(0.85, 0.35, 0.08)
		"Adharma":
			d.primary_color = Color(0.55, 0.08, 0.14).lerp(Color(0.35, 0.1, 0.3), seedv)
			d.cloth_color = Color(0.25, 0.08, 0.2)
			if d.archetype in ["archer", "illusion", "swordsman"]:
				d.primary_color = d.primary_color.lerp(Color(0.15, 0.25, 0.2), 0.3)
		_:
			d.primary_color = Color(0.9, 0.65, 0.2)
			d.cloth_color = Color(0.6, 0.45, 0.15)
	d.secondary_color = Color(0.85, 0.68, 0.25) ## antique gold trim for all
	if d.char_id == &"rama":
		d.primary_color = Color(0.98, 0.6, 0.14); d.cloth_color = Color(0.9, 0.45, 0.1)
	if d.char_id == &"ravana":
		d.primary_color = Color(0.5, 0.07, 0.16); d.cloth_color = Color(0.3, 0.06, 0.22)
	if d.char_id == &"hanuman":
		d.primary_color = Color(0.9, 0.5, 0.18); d.cloth_color = Color(0.8, 0.3, 0.08)
	if d.char_id == &"kumbhakarna":
		d.primary_color = Color(0.4, 0.18, 0.1); d.skin_tone = Color(0.6, 0.42, 0.3)
