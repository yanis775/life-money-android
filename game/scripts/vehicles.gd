extends RefCounted

# All brands are fictional. All values are balanced for the small arcade world.
const NAMES = ["Rivage 1.0", "Azalée 1.4", "Silex 1.8", "Orion GT", "Nordik SUV", "Mistral V6", "Atlas RS", "Aurore Turbo", "Nébula GT", "Éclipse V12", "Horizon X", "Apex R"]
const PRICES = [1600,3600,6400,10500,16000,22000,35000,55000,85000,125000,190000,290000]
const HORSEPOWER = [60,85,110,145,185,235,300,390,490,620,790,1000]
# Speeds of the actual game (m/s). Acceleration rates also rise with price.
const TOP_SPEED = [12.0,13.8,15.8,17.8,20.0,22.0,24.3,26.8,29.3,32.0,35.0,38.0]
const ACCELERATION = [8.0,9.5,11.0,12.5,14.0,16.0,18.3,20.8,23.5,26.5,30.0,34.0]
const FUEL_RATE = [0.010,0.011,0.012,0.013,0.014,0.015,0.016,0.018,0.020,0.022,0.024,0.026]
const TYPES = ["Citadine","Citadine","Berline","Coupé","SUV","Berline sportive","Coupé sportif","Sportive","GT","Supercar","Hypercar","Hypercar"]
const PAINTS = [Color(0.20,0.52,0.67),Color(0.93,0.72,0.24),Color(0.76,0.80,0.82),Color(0.13,0.58,0.45),Color(0.32,0.34,0.41),Color(0.81,0.22,0.18),Color(0.28,0.45,0.88),Color(0.94,0.45,0.12),Color(0.46,0.28,0.65),Color(0.12,0.15,0.19),Color(0.16,0.82,0.69),Color(0.92,0.86,0.61)]
const GARAGE_NAMES = ["Place du concessionnaire", "Garage des Tilleuls", "Garage du Canal", "Showroom Prestige"]
const GARAGE_PRICES = [0,5500,19000,65000]
const GARAGE_CAPACITIES = [1,3,4,6]
const GARAGE_CENTERS = [Vector3(12,0,9),Vector3(-29,0,-10),Vector3(29,0,-10),Vector3(60,0,26)]
# Each car reserves a unique slot even when it is on the road.
const SLOT_POSITIONS = [Vector3(12,0,14),
	Vector3(-33,0,-10),Vector3(-29,0,-10),Vector3(-25,0,-10),
	Vector3(23,0,-10),Vector3(27,0,-10),Vector3(31,0,-10),Vector3(35,0,-10),
	Vector3(50,0,26),Vector3(54,0,26),Vector3(58,0,26),Vector3(62,0,26),Vector3(66,0,26),Vector3(70,0,26)]

static func garage_for_slot(slot: int) -> int:
	if slot < 0 or slot >= SLOT_POSITIONS.size():
		return -1
	var offset := 0
	for i in range(GARAGE_CAPACITIES.size()):
		offset += int(GARAGE_CAPACITIES[i])
		if slot < offset:
			return i
	return -1

static func actual_kmh(i: int) -> int:
	return roundi(float(TOP_SPEED[i]) * 3.6)

static func fuel_cost(i: int, level: float) -> float:
	return roundf((100.0 - clampf(level,0.0,100.0)) * (0.65 + float(i)*0.07))

static func daily_cost(i: int) -> float:
	return roundf(6.0 + float(PRICES[i]) * 0.0007)
