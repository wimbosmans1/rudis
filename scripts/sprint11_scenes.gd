class_name Sprint11Scenes
extends RefCounted
## Sprint 11: approved Option 3 plates and fitted normalized hotspots [x, y, width, height].

const SCENES := {
	"entry_forum": {
		"path": "res://assets/art/scenes/entry_forum.png",
		"hotspots": {
			"career": {"en": "Career", "la": "Cursus", "caption": Vector2(132, 238), "rects": [Rect2(0.183333, 0.466667, 0.183333, 0.481481)]},
			"free_play": {"en": "Free Play", "la": "Ludus liber", "caption": Vector2(247, 101), "rects": [Rect2(0.383333, 0.318519, 0.2625, 0.251852)]},
			"load_career": {"en": "Load Career", "la": "Cursus servatus", "caption": Vector2(359, 238), "rects": [Rect2(0.654167, 0.496296, 0.1875, 0.459259), Rect2(0.589583, 0.703704, 0.064583, 0.177778)]},
			"options": {"en": "Options", "la": "Optiones", "caption": Vector2(445, 211), "rects": [Rect2(0.875, 0.47037, 0.125, 0.362963)]},
			"about": {"en": "About", "la": "De ludo", "caption": Vector2(39, 211), "rects": [Rect2(0.0, 0.47037, 0.158333, 0.362963)]},
		},
	},
	"slave_cella": {
		"path": "res://assets/art/scenes/slave_cella.png",
		"hotspots": {
			"cella_rest": {"en": "Rest", "la": "Cella", "caption": Vector2(122, 246), "rects": [Rect2(0.00625, 0.614815, 0.495833, 0.362963)]},
			"palus_training": {"en": "Training", "la": "Palus", "caption": Vector2(342, 215), "rects": [Rect2(0.56875, 0.066667, 0.2875, 0.807407)]},
			"edictum_bout": {"en": "Next bout", "la": "Edictum", "caption": Vector2(446, 158), "rects": [Rect2(0.875, 0.192593, 0.1125, 0.325926)]},
			"career_info": {"en": "Career", "la": "Acta", "caption": Vector2(225, 87), "rects": [Rect2(0.404167, 0.2, 0.129167, 0.244444)]},
		},
	},
	"free_house": {
		"path": "res://assets/art/scenes/free_house.png",
		"hotspots": {
			"housing_desk": {"en": "Housing", "la": "Domus", "caption": Vector2(76, 247), "rects": [Rect2(0.00625, 0.577778, 0.304167, 0.411111)]},
			"ludus_commute": {"en": "Ludus", "la": "Ludus", "caption": Vector2(424, 190), "rects": [Rect2(0.791667, 0.1, 0.183333, 0.681481)]},
			"armoury_gear": {"en": "Equipment", "la": "Armamenta", "caption": Vector2(337, 228), "rects": [Rect2(0.679167, 0.488889, 0.110417, 0.314815), Rect2(0.577083, 0.566667, 0.102083, 0.181481)]},
			"edictum_bout": {"en": "Bout contract", "la": "Auctoramentum", "caption": Vector2(318, 70), "rects": [Rect2(0.560417, 0.144444, 0.204167, 0.233333)]},
			"world_travel": {"en": "Travel", "la": "Iter", "caption": Vector2(75, 138), "rects": [Rect2(0.020833, 0.02963, 0.270833, 0.548148)]},
		},
	},
	"ludus_courtyard": {
		"path": "res://assets/art/scenes/ludus_courtyard.png",
		"hotspots": {
			"palus_training": {"en": "Training", "la": "Palus", "caption": Vector2(287, 218), "rects": [Rect2(0.529167, 0.414815, 0.075, 0.014815), Rect2(0.529167, 0.42963, 0.1, 0.2), Rect2(0.529167, 0.62963, 0.135417, 0.222222)]},
			"cella_door": {"en": "Barracks cell", "la": "Cella", "caption": Vector2(46, 205), "rects": [Rect2(0.033333, 0.292593, 0.083333, 0.422222), Rect2(0.116667, 0.359259, 0.039583, 0.081481)]},
			"valetudinarium_door": {"en": "Infirmary", "la": "Valetudinarium", "caption": Vector2(181, 174), "rects": [Rect2(0.275, 0.3, 0.075, 0.311111), Rect2(0.358333, 0.459259, 0.033333, 0.159259), Rect2(0.41875, 0.348148, 0.0375, 0.111111), Rect2(0.416667, 0.514815, 0.06875, 0.088889)]},
			"armoury_door": {"en": "Armoury", "la": "Armamentarium", "caption": Vector2(427, 188), "rects": [Rect2(0.814583, 0.292593, 0.097917, 0.344444), Rect2(0.9125, 0.344444, 0.05625, 0.118519), Rect2(0.9125, 0.474074, 0.054167, 0.177778)]},
			"edictum_board": {"en": "Games announcement", "la": "Edictum", "caption": Vector2(112, 141), "rects": [Rect2(0.197917, 0.425926, 0.072917, 0.196296)]},
			"arena_gate": {"en": "Arena gate", "la": "Porta", "caption": Vector2(318, 91), "rects": [Rect2(0.589583, 0.225926, 0.125, 0.188889), Rect2(0.63125, 0.414815, 0.083333, 0.177778)]},
		},
	},
	"lanista_yard": {
		"path": "res://assets/art/scenes/lanista_yard.png",
		"hotspots": {
			"lanista_desk": {"en": "Lanista's desk", "la": "Rationes", "caption": Vector2(125, 218), "rects": [Rect2(0.29375, 0.477778, 0.083333, 0.040741), Rect2(0.19375, 0.518519, 0.245833, 0.037037), Rect2(0.125, 0.555556, 0.3375, 0.025926), Rect2(0.075, 0.581481, 0.3875, 0.062963), Rect2(0.075, 0.644444, 0.285417, 0.355556), Rect2(0.360417, 0.644444, 0.141667, 0.311111)]},
			"private_quarters": {"en": "Private quarters", "la": "Cubiculum", "caption": Vector2(43, 120), "rects": [Rect2(0.0125, 0.107407, 0.154167, 0.448148), Rect2(0.0125, 0.555556, 0.1125, 0.025926)]},
			"ludus_yard": {"en": "Ludus courtyard", "la": "Ludus", "caption": Vector2(370, 125), "rects": [Rect2(0.683333, 0.277778, 0.058333, 0.12963), Rect2(0.625, 0.407407, 0.260417, 0.122222), Rect2(0.658333, 0.52963, 0.258333, 0.051852), Rect2(0.708333, 0.581481, 0.135417, 0.048148)]},
			"stair_down": {"en": "Stairs down", "la": "Scalae", "caption": Vector2(407, 226), "rects": [Rect2(0.847917, 0.596296, 0.077083, 0.055556), Rect2(0.827083, 0.651852, 0.1125, 0.07037), Rect2(0.791667, 0.722222, 0.164583, 0.092593), Rect2(0.745833, 0.814815, 0.229167, 0.092593), Rect2(0.702083, 0.907407, 0.297917, 0.092593)]},
			"edictum_scrolls": {"en": "Edict scrolls", "la": "Edicta", "caption": Vector2(125, 71), "rects": [Rect2(0.1875, 0.196296, 0.145833, 0.137037)]},
		},
	},
	"valetudinarium": {
		"path": "res://assets/art/scenes/valetudinarium.png",
		"hotspots": {
			"treatment_table": {"en": "Treatment table", "la": "Mensa", "caption": Vector2(300, 155), "rects": [Rect2(0.395833, 0.492593, 0.389583, 0.188889), Rect2(0.458333, 0.681481, 0.327083, 0.085185), Rect2(0.554167, 0.766667, 0.23125, 0.12963), Rect2(0.785417, 0.766667, 0.085417, 0.177778), Rect2(0.785417, 0.681481, 0.010417, 0.085185)]},
			"recovery_cot": {"en": "Recovery cot", "la": "Lectus", "caption": Vector2(145, 235), "rects": [Rect2(0.229167, 0.7, 0.145833, 0.040741), Rect2(0.133333, 0.740741, 0.283333, 0.025926), Rect2(0.133333, 0.766667, 0.325, 0.040741), Rect2(0.133333, 0.807407, 0.3875, 0.051852), Rect2(0.133333, 0.859259, 0.420833, 0.140741)]},
			"exit_door": {"en": "Exit to courtyard", "la": "Exitus", "caption": Vector2(141, 100), "rects": [Rect2(0.204167, 0.092593, 0.18125, 0.585185)]},
		},
	},
	"curia_pulvinar": {
		"path": "res://assets/art/scenes/curia_pulvinar.png",
		"hotspots": {
			"edicts": {"en": "Edicts", "la": "Edicta", "caption": Vector2(104, 180), "rects": [Rect2(0.179167, 0.362963, 0.077083, 0.140741), Rect2(0.166667, 0.503704, 0.089583, 0.011111), Rect2(0.166667, 0.514815, 0.104167, 0.292593)]},
			"games_sponsor": {"en": "Sponsor games", "la": "Munera", "caption": Vector2(196, 172), "rects": [Rect2(0.327083, 0.548148, 0.160417, 0.185185)]},
			"senate_politics": {"en": "Senate politics", "la": "Senatus", "caption": Vector2(374, 220), "rects": [Rect2(0.65625, 0.644444, 0.245833, 0.355556)]},
			"world_map": {"en": "Empire map", "la": "Orbis", "caption": Vector2(250, 225), "rects": [Rect2(0.416667, 0.733333, 0.208333, 0.196296), Rect2(0.4875, 0.7, 0.1375, 0.033333)]},
			"exit": {"en": "Private exit", "la": "Exitus", "caption": Vector2(146, 76), "rects": [Rect2(0.25625, 0.207407, 0.09375, 0.307407)]},
		},
	},
}
