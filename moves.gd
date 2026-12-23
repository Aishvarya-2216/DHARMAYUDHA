extends RefCounted
# Each row is a separately addressable move. The supplied animation library is
# shared by related techniques; clip sections and pose accents are explicit.
const RAMA = [
	["Lotus Jab", "jab", "Lead Jab", "LeftHand", 9, 5, 13, 6, "high", 0, 0.04],
	["Solar Cross", "cross", "Cross Punch", "RightHand", 12, 5, 16, 10, "mid", 0, 0.10],
	["Gale Kick", "kick", "Mma Kick", "RightFoot", 16, 6, 18, 12, "mid", 0, 0.17],
	["Crescent Heel", "round", "Roundhouse Kick", "LeftFoot", 19, 7, 22, 15, "high", 0, 0.12],
	["Palm of Ayodhya", "f+jab", "Hook", "LeftHand", 14, 6, 16, 10, "mid", 0, 0.16],
	["Rising Dharma", "f+cross", "Surprise Uppercut", "RightHand", 16, 7, 22, 12, "mid", 1, 0.18],
	["Tiger Advance", "f+kick", "Mma Kick", "RightFoot", 18, 7, 19, 15, "mid", 0, 0.34],
	["Wheel of Dawn", "f+round", "Meia Lua De Frente", "LeftFoot", 22, 8, 23, 18, "mid", 2, 0.30],
	["Lotus Retreat", "b+jab", "Lead Jab", "LeftHand", 12, 5, 14, 8, "high", 0, -0.14],
	["Sage Counter", "b+cross", "Cross Punch", "RightHand", 13, 5, 19, 15, "mid", 0, -0.08],
	["Receding Moon", "b+kick", "Mma Kick", "RightFoot", 17, 7, 20, 13, "mid", 0, -0.18],
	["Golden Reversal", "b+round", "Martelo 2", "LeftFoot", 21, 8, 22, 18, "high", 2, -0.10],
	["Low Lotus", "d+jab", "Lead Jab", "LeftHand", 11, 5, 13, 6, "low", 0, 0.03],
	["River Palm", "d+cross", "Cross Punch", "RightHand", 15, 6, 16, 10, "low", 0, 0.08],
	["Reed Sweep", "d+kick", "Leg Sweep", "RightFoot", 18, 9, 24, 13, "low", 2, 0.08],
	["Forest Scythe", "d+round", "Leg Sweep", "LeftFoot", 22, 9, 26, 17, "low", 2, 0.18],
	["Sky Palm", "air+jab", "Hook", "LeftHand", 10, 6, 19, 9, "high", 0, 0.15],
	["Falling Sun", "air+cross", "Cross Punch", "RightHand", 13, 6, 22, 15, "mid", 2, 0.22],
	["Garuda Talon", "air+kick", "Mma Kick", "RightFoot", 14, 8, 23, 17, "mid", 0, 0.26],
	["Heaven Wheel", "air+round", "Roundhouse Kick", "LeftFoot", 17, 9, 25, 21, "high", 2, 0.20],
	["Lotus Turn", "ss+jab", "Hook", "LeftHand", 12, 6, 17, 9, "mid", 0, 0.12],
	["Flanking Ray", "ss+cross", "Cross Punch", "RightHand", 15, 6, 19, 13, "mid", 0, 0.18],
	["Wind Step", "ss+kick", "Meia Lua De Frente", "LeftFoot", 18, 8, 22, 16, "mid", 0, 0.22],
	["Whirling Dharma", "ss+round", "Martelo 2", "LeftFoot", 23, 9, 25, 20, "high", 2, 0.26],
	["Rising Lotus", "ws+jab", "Surprise Uppercut", "LeftHand", 13, 6, 19, 11, "mid", 0, 0.10],
	["Dawn Ascent", "ws+cross", "Surprise Uppercut", "RightHand", 18, 7, 24, 15, "mid", 1, 0.14],
	["Wakeful Reed", "ws+kick", "Leg Sweep", "RightFoot", 19, 8, 25, 14, "low", 2, 0.08],
	["Returning Wheel", "ws+round", "Roundhouse Kick", "LeftFoot", 22, 8, 25, 18, "mid", 0, 0.12],
	["Sage Binding", "throw", "Hook", "LeftHand", 12, 6, 28, 18, "grab", 2, 0.12],
	["Agneyastra", "special", "Standing Draw Arrow", "arrow", 29, 1, 23, 14, "mid", 0, 0],
	["Varunastra", "d+special", "Standing Draw Arrow", "arrow", 34, 1, 26, 11, "low", 0, 0],
	["Brahmastra", "ultimate", "Standing Draw Arrow", "arrow", 55, 1, 33, 38, "mid", 2, 0]
]
const RAVANA = [
	["Iron Knuckle", "jab", "Lead Jab", "LeftHand", 11, 5, 16, 8, "high", 0, 0.08],
	["King's Fist", "cross", "Cross Punch", "RightHand", 15, 6, 20, 13, "mid", 0, 0.15],
	["Siege Kick", "kick", "Mma Kick", "RightFoot", 19, 7, 22, 16, "mid", 0, 0.23],
	["Tenfold Heel", "round", "Roundhouse Kick", "LeftFoot", 23, 8, 25, 20, "high", 2, 0.18],
	["Gatebreaker", "f+jab", "Hook", "LeftHand", 17, 6, 21, 15, "mid", 0, 0.26],
	["Asura Rising", "f+cross", "Surprise Uppercut", "RightHand", 20, 8, 26, 17, "mid", 1, 0.24],
	["Lanka March", "f+kick", "Mma Kick", "RightFoot", 22, 7, 23, 19, "mid", 0, 0.36],
	["Siege Wheel", "f+round", "Meia Lua De Frente", "LeftFoot", 25, 9, 28, 23, "mid", 2, 0.30],
	["Royal Check", "b+jab", "Hook", "LeftHand", 15, 6, 18, 11, "high", 0, -0.10],
	[
		"Chandrahasa Guard",
		"b+cross",
		"Great Sword Casting",
		"sword",
		20,
		10,
		29,
		21,
		"mid",
		0,
		-0.06
	],
	["Iron Retreat", "b+kick", "Mma Kick", "RightFoot", 21, 7, 24, 17, "mid", 0, -0.12],
	["Crown Reversal", "b+round", "Martelo 2", "LeftFoot", 26, 9, 28, 24, "high", 2, -0.08],
	["Ankle Breaker", "d+jab", "Lead Jab", "LeftHand", 14, 6, 18, 9, "low", 0, 0.06],
	["Underworld Palm", "d+cross", "Cross Punch", "RightHand", 18, 6, 22, 13, "low", 0, 0.13],
	["Iron Harvest", "d+kick", "Leg Sweep", "RightFoot", 22, 10, 28, 18, "low", 2, 0.12],
	["Ruin Scythe", "d+round", "Leg Sweep", "LeftFoot", 26, 11, 30, 22, "low", 2, 0.20],
	["Falling Crown", "air+jab", "Hook", "LeftHand", 13, 7, 22, 13, "high", 0, 0.14],
	["Demon Hammer", "air+cross", "Cross Punch", "RightHand", 17, 8, 26, 20, "mid", 2, 0.24],
	["Skybreaker", "air+kick", "Mma Kick", "RightFoot", 19, 9, 28, 21, "mid", 0, 0.25],
	["Eclipse Wheel", "air+round", "Roundhouse Kick", "LeftFoot", 23, 10, 30, 25, "high", 2, 0.24],
	["Asura Turn", "ss+jab", "Hook", "LeftHand", 15, 7, 21, 13, "mid", 0, 0.18],
	["Royal Flank", "ss+cross", "Great Sword Casting", "sword", 23, 11, 29, 23, "mid", 0, 0.21],
	["Black Wind", "ss+kick", "Meia Lua De Frente", "LeftFoot", 23, 9, 26, 20, "mid", 0, 0.23],
	["Tenfold Storm", "ss+round", "Martelo 2", "LeftFoot", 28, 10, 30, 26, "high", 2, 0.24],
	["Iron Awakening", "ws+jab", "Surprise Uppercut", "LeftHand", 17, 7, 23, 14, "mid", 0, 0.14],
	["Demon Ascent", "ws+cross", "Surprise Uppercut", "RightHand", 23, 8, 28, 19, "mid", 1, 0.17],
	["Grave Sweep", "ws+kick", "Leg Sweep", "RightFoot", 24, 10, 29, 20, "low", 2, 0.10],
	["Returning Crown", "ws+round", "Roundhouse Kick", "LeftFoot", 27, 9, 29, 23, "mid", 0, 0.15],
	["King's Judgment", "throw", "Hook", "RightHand", 16, 7, 33, 24, "grab", 2, 0.19],
	["Chandrahasa", "special", "Great Sword Casting", "sword", 27, 13, 29, 24, "mid", 0, 0.22],
	["Quake", "d+special", "Great Sword Casting", "sword", 32, 13, 32, 21, "low", 2, 0.20],
	["Nightfall", "ultimate", "Great Sword Casting", "sword", 56, 16, 37, 44, "mid", 2, 0.32]
]


static func build(id):
	var result = {}
	for row in [RAMA, RAVANA][id]:
		result[row[1]] = {
			"name": row[0],
			"command": row[1],
			"clip": row[2],
			"limb": row[3],
			"startup": row[4],
			"active": row[5],
			"recovery": row[6],
			"damage": row[7],
			"height": row[8],
			"knock": row[9],
			"travel": row[10],
			"radius": 0.075 if row[3] == "sword" else (0.105 if "Hand" in row[3] else 0.12),
			"kind": "arrow" if row[3] == "arrow" else ("sword" if row[3] == "sword" else "limb"),
			"stun": 20 + row[7] / 2,
			"blockstun": 10 + row[7] / 4,
			"cancel": row[1] in ["jab", "cross", "f+cross", "f+jab", "ws+cross"],
			"accent": row[1].hash() % 5
		}
	preload("res://motion_profiles.gd").apply(id, result)
	return result
