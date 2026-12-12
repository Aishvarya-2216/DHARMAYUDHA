class_name ArenaDatabase
extends RefCounted
## 13 arena configurations (Section 11). Builder consumes these params;
## adding an arena = one row. Prioritised polish: Lanka Battlefield, Kishkindha, Ayodhya.
const ARENAS := {
	"Ayodhya": {"ground": Color(0.72, 0.58, 0.38), "trim": Color(0.9, 0.68, 0.25), "sky": Color(0.45, 0.35, 0.2), "pillars": 10, "trees": 0, "palace": 3, "mountains": 0, "water": false, "torches": 6, "fog": 0.012, "desc": "Golden palace courtyard of the Ikshvaku capital."},
	"Mithila": {"ground": Color(0.62, 0.55, 0.4), "trim": Color(0.85, 0.7, 0.4), "sky": Color(0.5, 0.45, 0.3), "pillars": 8, "trees": 4, "palace": 2, "mountains": 0, "water": false, "torches": 4, "fog": 0.01, "desc": "King Janaka's city; site of Sita's swayamvara."},
	"Dandaka Forest": {"ground": Color(0.3, 0.38, 0.2), "trim": Color(0.4, 0.5, 0.25), "sky": Color(0.3, 0.4, 0.3), "pillars": 0, "trees": 16, "palace": 0, "mountains": 2, "water": false, "torches": 0, "fog": 0.03, "desc": "Deep forest of exile; hermitages and rakshasa haunts."},
	"Panchavati": {"ground": Color(0.42, 0.5, 0.28), "trim": Color(0.55, 0.6, 0.35), "sky": Color(0.45, 0.52, 0.35), "pillars": 0, "trees": 14, "palace": 0, "mountains": 1, "water": true, "torches": 2, "fog": 0.02, "desc": "Godavari riverside hermitage where Sita was taken."},
	"Kishkindha": {"ground": Color(0.62, 0.48, 0.3), "trim": Color(0.7, 0.45, 0.2), "sky": Color(0.55, 0.4, 0.25), "pillars": 4, "trees": 10, "palace": 1, "mountains": 4, "water": false, "torches": 4, "fog": 0.014, "desc": "Vanara capital among rocky hills. [Polished]" },
	"Rishyamukha": {"ground": Color(0.55, 0.45, 0.3), "trim": Color(0.6, 0.5, 0.3), "sky": Color(0.5, 0.42, 0.28), "pillars": 2, "trees": 8, "palace": 0, "mountains": 5, "water": false, "torches": 2, "fog": 0.016, "desc": "Mountain where Sugriva hid from Baali."},
	"Ashoka Vatika": {"ground": Color(0.35, 0.5, 0.22), "trim": Color(0.5, 0.6, 0.3), "sky": Color(0.4, 0.5, 0.3), "pillars": 0, "trees": 18, "palace": 0, "mountains": 0, "water": false, "torches": 2, "fog": 0.018, "desc": "Lanka's ashoka grove where Sita was held; Hanuman's leap set it ablaze."},
	"Golden Lanka": {"ground": Color(0.7, 0.55, 0.3), "trim": Color(1.0, 0.78, 0.3), "sky": Color(0.5, 0.38, 0.25), "pillars": 12, "trees": 2, "palace": 4, "mountains": 0, "water": false, "torches": 8, "fog": 0.01, "desc": "Ravana's golden city, built by Vishvakarman."},
	"Rama Setu": {"ground": Color(0.6, 0.52, 0.36), "trim": Color(0.7, 0.6, 0.4), "sky": Color(0.4, 0.5, 0.6), "pillars": 0, "trees": 0, "palace": 0, "mountains": 0, "water": true, "torches": 0, "fog": 0.008, "desc": "The bridge of stones across the ocean to Lanka."},
	"Nikumbhila": {"ground": Color(0.35, 0.3, 0.3), "trim": Color(0.55, 0.35, 0.2), "sky": Color(0.28, 0.22, 0.3), "pillars": 6, "trees": 4, "palace": 1, "mountains": 2, "water": false, "torches": 6, "fog": 0.028, "desc": "Sacred grove of Nikumbhila, Meghnad's invincible rite."},
	"Himalayan Mountains": {"ground": Color(0.75, 0.78, 0.82), "trim": Color(0.85, 0.88, 0.92), "sky": Color(0.5, 0.6, 0.8), "pillars": 0, "trees": 2, "palace": 0, "mountains": 8, "water": false, "torches": 0, "fog": 0.006, "desc": "Snow peaks where Hanuman fetched the Sanjeevani herb."},
	"Lanka Battlefield": {"ground": Color(0.55, 0.45, 0.32), "trim": Color(0.85, 0.6, 0.25), "sky": Color(0.5, 0.35, 0.22), "pillars": 6, "trees": 6, "palace": 3, "mountains": 3, "water": false, "torches": 8, "fog": 0.015, "desc": "War-torn shore before Lanka's walls. [Polished hero arena]"},
	"Ravana's Royal Courtyard": {"ground": Color(0.45, 0.3, 0.25), "trim": Color(0.9, 0.7, 0.3), "sky": Color(0.35, 0.25, 0.3), "pillars": 14, "trees": 0, "palace": 2, "mountains": 0, "water": false, "torches": 10, "fog": 0.02, "desc": "Throne hall court of the ten-headed king; final duel ground."},
}

static func ids() -> Array:
	return ARENAS.keys()

static func get_arena(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS["Lanka Battlefield"])
