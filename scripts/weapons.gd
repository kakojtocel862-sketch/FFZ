extends RefCounted
class_name WeaponDefs

const LIST := [
	{
		"id": "pistol", "name": "M1911", "auto": false,
		"damage": 30.0, "headshot": 2.2, "rpm": 320.0,
		"mag": 12, "reserve": 96, "reload": 1.3,
		"spread": 1.4, "ads_spread": 0.35, "pellets": 1,
		"range": 120.0, "recoil": 0.9, "zoom": 58.0,
		"cost": 0, "start_owned": true,
		"color": Color(0.16, 0.16, 0.18), "len": 0.34, "thick": 0.09,
	},
	{
		"id": "smg", "name": "VECTOR", "auto": true,
		"damage": 16.0, "headshot": 1.8, "rpm": 950.0,
		"mag": 32, "reserve": 256, "reload": 1.6,
		"spread": 2.2, "ads_spread": 0.7, "pellets": 1,
		"range": 90.0, "recoil": 0.55, "zoom": 62.0,
		"cost": 0, "start_owned": true,
		"color": Color(0.12, 0.13, 0.16), "len": 0.42, "thick": 0.1,
	},
	{
		"id": "shotgun", "name": "R870", "auto": false,
		"damage": 11.0, "headshot": 1.6, "rpm": 85.0,
		"mag": 7, "reserve": 56, "reload": 2.4,
		"spread": 5.5, "ads_spread": 3.8, "pellets": 9,
		"range": 45.0, "recoil": 3.2, "zoom": 68.0,
		"cost": 150, "start_owned": false,
		"color": Color(0.2, 0.14, 0.1), "len": 0.55, "thick": 0.12,
	},
	{
		"id": "rifle", "name": "AK-47", "auto": true,
		"damage": 34.0, "headshot": 2.0, "rpm": 620.0,
		"mag": 30, "reserve": 240, "reload": 2.0,
		"spread": 2.6, "ads_spread": 0.5, "pellets": 1,
		"range": 160.0, "recoil": 1.5, "zoom": 55.0,
		"cost": 220, "start_owned": false,
		"color": Color(0.22, 0.16, 0.1), "len": 0.5, "thick": 0.11,
	},
	{
		"id": "sniper", "name": "AWM", "auto": false,
		"damage": 150.0, "headshot": 2.5, "rpm": 48.0,
		"mag": 5, "reserve": 40, "reload": 2.8,
		"spread": 0.6, "ads_spread": 0.05, "pellets": 1,
		"range": 400.0, "recoil": 4.0, "zoom": 28.0,
		"cost": 320, "start_owned": false,
		"color": Color(0.1, 0.12, 0.1), "len": 0.7, "thick": 0.1,
	},
]

static func get_def(id: String) -> Dictionary:
	for w in LIST:
		if w.id == id:
			return w
	return LIST[0]
