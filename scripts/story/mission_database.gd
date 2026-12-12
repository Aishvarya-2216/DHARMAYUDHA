class_name MissionDatabase
extends RefCounted
## 10-chapter campaign (Section 8). Primary source: Valmiki Ramayana
## (Ayodhyā→Araṇya→Kiṣkindhā→Sundara→Yuddha kāṇḍas). Sequence below follows
## the epic; chapter boundaries are a game framework, not definitive
## chronology. Post-epic traditions flagged. Fictional mechanics flagged "F".
## Each chapter: ≥1 playable mission (objectives → encounters → checkpoint).

const CHAPTERS := [
	{"n": 1, "title": "The Rise of Rama", "arena": "Mithila", "playable": ["rama", "lakshmana"],
	 "intro": "Ayodhya's princes, trained by Vasishtha, journey with Vishwamitra. The forest rakshasa Tataka threatens the sacrifice; in Mithila, Rama breaks Shiva's bow at Sita's swayamvara.",
	 "objectives": ["Reach Tataka's clearing (WASD, Shift sprint)", "Defeat Tataka", "Travel to Mithila & face Subahu's ambush", "Defeat Subahu — win the bow"],
	 "enemies": [["tataka"], ["subahu"]],
	 "dialogue": [["Vishvamitra", "Rama, this forest is terrorised by Tataka. Protect the sacrifice."], ["Rama", "Your command, sage. I shall not turn back."], ["Janaka", "He who strings this great bow shall wed Sita."]],
	 "note": "Bala Kanda. Swayamvara bow-breaking is Valmiki tradition."},
	{"n": 2, "title": "The Exile", "arena": "Panchavati", "playable": ["rama", "lakshmana"],
	 "intro": "Fourteen years in Dandaka. At Panchavati, Khara's rakshasas fall; Maricha lures Rama as the golden deer, Ravana abducts Sita, and Jatayu dies fighting to save her.",
	 "objectives": ["Cross Dandaka to Panchavati", "Defeat Khara & Dushana", "Hunt the golden deer (Maricha)", "Jatayu's last stand — witness & honour him"],
	 "enemies": [["khara", "dushana"], ["maricha"], ["ravana"]],
	 "dialogue": [["Sita", "Rama… look at that deer! Catch it for me."], ["Lakshmana", "A deer of gold? It smells of rakshasa maya, brother."], ["Jatayu", "Ravana! Release her — or face me!"]],
	 "note": "Aranya Kanda. Ravana 'duel' is a scripted honour encounter (F: playable duel)."},
	{"n": 3, "title": "Kishkindha", "arena": "Kishkindha", "playable": ["rama", "lakshmana", "sugriva", "hanuman"],
	 "intro": "On Rishyamukha, Hanuman befriends the exiled Sugriva. Alliance sworn before Agni; Sugriva vs Baali — and Rama's decisive intervention.",
	 "objectives": ["Meet Hanuman at the lake", "Ally with Sugriva", "Sugriva vs Baali — intervene as Rama", "Baali falls; Sugriva crowned"],
	 "enemies": [["baali"]],
	 "dialogue": [["Hanuman", "Who are you, noble ones, bearing bows in this forest?"], ["Sugriva", "Baali kicked me from my throne. Help me reclaim it."], ["Baali", "Coward! You bring an archer to fight your duel?"]],
	 "note": "Kishkindha Kanda."},
	{"n": 4, "title": "Hanuman in Lanka", "arena": "Ashoka Vatika", "playable": ["hanuman"],
	 "intro": "Hanuman leaps the ocean — past Surasa and Simhika — finds Sita in Ashoka Vatika, slays Akshayakumara, and burns Lanka at Ravana's order before returning.",
	 "objectives": ["Leap the ocean (reach Lanka shore)", "Find Sita in Ashoka Vatika", "Defeat Akshayakumara & captains", "Fire Lanka — escape"],
	 "enemies": [["akshayakumara", "dhumraksha"], ["akampana"]],
	 "dialogue": [["Sita", "Who are you…? No rakshasa speaks so gently."], ["Hanuman", "I am Rama's messenger, Mother. This ring is his sign."], ["Ravana", "Seize him! Let him see Lanka's power."]],
	 "note": "Sundara Kanda."},
	{"n": 5, "title": "The March to Lanka", "arena": "Rama Setu", "playable": ["rama", "lakshmana", "hanuman", "angada", "vibhishana"],
	 "intro": "Vibhishana defects to Rama's camp. Nala and Neela raise Rama Setu across the sea; Angada's embassy fails, and the vanara host crosses to Lanka's shore.",
	 "objectives": ["Vibhishana seeks refuge — accept him", "Guard the Setu builders", "Angada's embassy — repel the ambush (Makaraksha)", "Cross to Lanka"],
	 "enemies": [["makaraksha"], ["virupaksha"]],
	 "dialogue": [["Vibhishana", "My brother chooses pride over dharma. I seek refuge in you, Rama."], ["Rama", "One who seeks refuge is never turned away."]],
	 "note": "Yuddha Kanda, war beginning."},
	{"n": 6, "title": "The Great War", "arena": "Lanka Battlefield", "playable": ["rama", "lakshmana", "hanuman", "sugriva", "angada"],
	 "intro": "Lanka burns at its gates: Kumbhakarna awakened, Atikaya's boon, and clash after clash of the great captains. Switch freely between warriors (Tab).",
	 "objectives": ["Hold the shore breached by the host", "Defeat Kumbhakarna (Hanuman/Rama)", "Defeat Atikaya (Lakshmana)", "Break to Lanka's inner walls"],
	 "enemies": [["kumbhakarna"], ["atikaya"]],
	 "dialogue": [["Kumbhakarna", "Lanka fed me for ages… now I repay her with war."], ["Lakshmana", "Even boons of Brahma bend before dharma."]],
	 "note": "Yuddha Kanda. Switching demo battlefield."},
	{"n": 7, "title": "The Fall of Meghnad", "arena": "Nikumbhila", "playable": ["lakshmana", "hanuman", "rama"],
	 "intro": "Meghnad, Indrajit, performs his invincible rite at Nikumbhila. Vibhishana guides Lakshmana to break it; brother faces brother in illusion and fire.",
	 "objectives": ["Reach Nikumbhila grove", "Break the rite — defeat the guardians (Kumbha, Nikumbha)", "Lakshmana vs Meghnad"],
	 "enemies": [["kumbha", "nikumbha"], ["meghnad"]],
	 "dialogue": [["Vibhishana", "If his rite completes, even gods cannot kill him, Lakshmana."], ["Meghnad", "You killed my illusion once. You cannot kill me twice."]],
	 "note": "Yuddha Kanda."},
	{"n": 8, "title": "Sanjeevani", "arena": "Himalayan Mountains", "playable": ["hanuman"],
	 "intro": "Lakshmana lies dying. Sushena names the herb: Sanjeevani, growing on a Himalayan peak before sunrise. Hanuman tears up the whole mountain and flies it back.",
	 "objectives": ["Race to the Himalaya before dawn", "Defeat the peak guardians (Mahodara)", "Carry the mountain back — save Lakshmana"],
	 "enemies": [["mahodara", "mahaparshva"]],
	 "dialogue": [["Sushena", "Before sunrise, or all is lost. The herb glows on that peak."], ["Hanuman", "Then I shall bring the peak itself."]],
	 "note": "Yuddha Kanda (after Meghnad's fall in most recensions — placed here per brief & narrative flow)."},
	{"n": 9, "title": "The Final Battle", "arena": "Ravana's Royal Courtyard", "playable": ["rama", "lakshmana", "hanuman"],
	 "intro": "Ten days of war distilled to one duel: Rama vs Ravana, phase upon phase — sword, astra, and the fall of the ten-headed king.",
	 "objectives": ["Phase I — Shatter Ravana's sword-guard", "Phase II — Withstand the astra storm", "Phase III — The Brahmastra falls (R)"], 
	 "enemies": [["ravana"]],
	 "dialogue": [["Ravana", "I have conquered gods, Rama. What are you?"], ["Rama", "I am dharma's arrow. This ends now."]],
	 "note": "Yuddha Kanda climax. Phases = duel escalation (F)."},
	{"n": 10, "title": "Return to Ayodhya", "arena": "Ayodhya", "playable": ["rama", "sita_placeholder", "lakshmana", "hanuman"],
	 "intro": "From Lanka to Ayodhya in the Pushpaka vimana; Bharat's vigil ends, the city lamplit, and Rama crowned in righteousness.",
	 "objectives": ["Return by vimana (reach Ayodhya gate)", "Reunion with Bharata", "Coronation at Ayodhya"],
	 "enemies": [[]],
	 "dialogue": [["Bharata", "Fourteen years… my brother, the throne was yours all along."], ["Rama", "Ayodhya shines again because dharma endured."]],
	 "note": "Yuddha Kanda epilogue. NOTE: 'sita_placeholder' replaced by Rama in playable list at runtime (no fighter def for Sita by design — no disrespectful combat portrayal)."},
]

static func get_chapter(n: int) -> Dictionary:
	for c in CHAPTERS:
		if int(c["n"]) == n:
			return c
	return CHAPTERS[0]

static func playable_ids(n: int) -> Array:
	var out: Array = []
	for id in get_chapter(n)["playable"]:
		var s := String(id)
		if s == "sita_placeholder":
			continue
		if CharacterDatabase.get_def(s) != null:
			out.append(s)
	return out

static func count() -> int:
	return CHAPTERS.size()
