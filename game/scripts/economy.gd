extends RefCounted

const Vehicles = preload("res://scripts/vehicles.gd")

const SAVE_PATH = "user://life_money_v1.cfg"
const COMPANIES = ["Solaria (énergie)", "Novatech (technologie)", "Terra (industrie)"]
const IDENTITIES = ["Rivage • studio", "Les Jardins • appartement", "Belvédère • maison", "Résidence Horizon • immeuble", "Centre-Ville • commerce", "Tour Atlas • bureaux"]
const PRICES = [6500, 18000, 45000, 95000, 190000, 350000]
const RENTS = [180, 420, 1050, 2200, 4600, 8400]

var loot:Array[int]=[0,0,0,0,0,0]
var alarm_level:=0
var tip_day:=-1
var tip_id:=-1
var visits:Array[int]=[0,0,0,0]
var deal_day:=0
var deals_used:=0
var cash: float = 500.0
var day: int = 1
var reputation: int = 0
var jobs: int = 0
var car: int = -1
var owned_cars: Array[bool] = []
var car_fuels: Array[float] = []
var car_slots: Array[int] = []
var car_positions: Array[Vector3] = []
var car_angles: Array[float] = []
var car_at_slot: Array[bool] = []
var garages: Array[bool] = [true,false,false,false]
var fuel: float:
	get:
		return car_fuels[car] if car>=0 and car<car_fuels.size() else 100.0
	set(value):
		if car>=0 and car<car_fuels.size():
			car_fuels[car]=clampf(value,0.0,100.0)
var prices: Array[float] = [25.0, 40.0, 60.0]
var shares: Array[int] = [0,0,0]
var trend: Array[float] = [0.002,0.005,0.001]
var homes: Array[bool] = [false,false,false,false,false,false]
var renovated: Array[bool] = [false,false,false,false,false,false]
var property_market: float = 1.0
var market_news := "Les marchés ouvrent sans tendance nette."
var last_day_report := ""
var quality: int = 2
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()
	for i in range(Vehicles.NAMES.size()):
		owned_cars.append(false)
		car_fuels.append(100.0)
		car_slots.append(-1)
		car_positions.append(Vector3.ZERO)
		car_angles.append(0.0)
		car_at_slot.append(true)

func net_worth() -> float:
	var result := cash
	for i in range(owned_cars.size()):
		if owned_cars[i]:
			result += float(Vehicles.PRICES[i]) * 0.70
	for i in range(1,garages.size()):
		if garages[i]:
			result += float(Vehicles.GARAGE_PRICES[i])*0.85
	for i in range(3):
		result += float(shares[i]) * prices[i]
	for i in range(homes.size()):
		if homes[i]:
			result += property_value(i)
	return result

func property_value(i: int) -> float:
	return roundf(float(PRICES[i]) * property_market * (1.17 if renovated[i] else 1.0))

func rent(i: int) -> float:
	return float(RENTS[i]) * (1.25 if renovated[i] else 1.0)

func earned(amount: float) -> void:
	cash += amount
	reputation += 1
	jobs += 1

func pay(amount: float) -> bool:
	if cash < amount or amount < 0:
		return false
	cash -= amount
	return true

func market_tick() -> void:
	for i in range(3):
		var volatility := 0.035 if i == 1 else 0.017
		prices[i] = maxf(2.0, snappedf(prices[i] * (1.0 + trend[i] + rng.randf_range(-volatility, volatility)),0.01))

func next_day() -> void:
	day += 1
	var income := 0.0
	var cost := 22.0
	for i in range(owned_cars.size()):
		if owned_cars[i]:
			cost+=Vehicles.daily_cost(i)
	for i in range(1,garages.size()):
		if garages[i]:
			cost+=float(Vehicles.GARAGE_CAPACITIES[i])*6.0
	var incidents := 0
	for i in range(homes.size()):
		if homes[i]:
			if rng.randf() < (0.07 if renovated[i] else 0.17):
				incidents += 1
				cost += rent(i) * 0.55
			else:
				income += rent(i)
				cost += rent(i) * 0.12
	cash = maxf(0.0, cash + income - cost)
	property_market = clampf(property_market * (1.0 + rng.randf_range(-0.035,0.04)),0.60,1.9)
	var focus := rng.randi_range(0,2)
	var good := rng.randf() > 0.48
	trend[focus] = rng.randf_range(0.007,0.016) if good else rng.randf_range(-0.020,-0.009)
	for i in range(3):
		if i != focus:
			trend[i] *= 0.8
	market_news = COMPANIES[focus] + (" : résultats encourageants, hausse possible." if good else " : résultats décevants, risque de baisse.")
	last_day_report = "Jour %d • loyers +%.0f € • frais -%.0f € • incidents %d" % [day,income,cost,incidents]
	save_game()

func save_game() -> void:
	var c := ConfigFile.new()
	c.set_value("game","cash",cash)
	c.set_value("game","day",day)
	c.set_value("game","reputation",reputation)
	c.set_value("game","jobs",jobs)
	c.set_value("game","car",car)
	c.set_value("game","fuel",fuel)
	c.set_value("fleet","owned",owned_cars)
	c.set_value("fleet","fuels",car_fuels)
	c.set_value("fleet","slots",car_slots)
	c.set_value("fleet","positions",car_positions)
	c.set_value("fleet","angles",car_angles)
	c.set_value("fleet","at_slot",car_at_slot)
	c.set_value("fleet","garages",garages)
	c.set_value("game","prices",prices)
	c.set_value("game","shares",shares)
	c.set_value("game","trend",trend)
	c.set_value("game","homes",homes)
	c.set_value("game","renovated",renovated)
	c.set_value("game","property_market",property_market)
	c.set_value("game","market_news",market_news)
	c.set_value("game","quality",quality)
	for i in range(loot.size()):c.set_value("underground","loot"+str(i),loot[i])
	c.set_value("underground","alarm_level",alarm_level)
	c.set_value("underground","tip_day",tip_day)
	c.set_value("underground","tip_id",tip_id)
	c.set_value("underground","count",visits.size())
	for i in range(visits.size()):c.set_value("underground","visit"+str(i),visits[i])
	c.set_value("underground","deal_day",deal_day)
	c.set_value("underground","deals_used",deals_used)
	c.save(SAVE_PATH)

func load_game() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) != OK:
		return
	for i in range(loot.size()):loot[i]=maxi(0,int(c.get_value("underground","loot"+str(i),0)))
	alarm_level=clampi(int(c.get_value("underground","alarm_level",0)),0,5)
	tip_day=int(c.get_value("underground","tip_day",-1))
	tip_id=int(c.get_value("underground","tip_id",-1))
	visits.resize(clampi(int(c.get_value("underground","count",4)),4,1024))
	for i in range(visits.size()):visits[i]=int(c.get_value("underground","visit"+str(i),0))
	deal_day=int(c.get_value("underground","deal_day",0))
	deals_used=clampi(int(c.get_value("underground","deals_used",1)),0,6)
	cash = float(c.get_value("game","cash",500.0))
	day = int(c.get_value("game","day",1))
	reputation = int(c.get_value("game","reputation",0))
	jobs = int(c.get_value("game","jobs",0))
	var previous_car := int(c.get_value("game","car",-1))
	if c.has_section("fleet"):
		owned_cars.assign(c.get_value("fleet","owned",owned_cars))
		car_fuels.assign(c.get_value("fleet","fuels",car_fuels))
		car_slots.assign(c.get_value("fleet","slots",car_slots))
		car_positions.assign(c.get_value("fleet","positions",car_positions))
		car_angles.assign(c.get_value("fleet","angles",car_angles))
		car_at_slot.assign(c.get_value("fleet","at_slot",car_at_slot))
		garages.assign(c.get_value("fleet","garages",garages))
		car=clampi(previous_car,-1,Vehicles.NAMES.size()-1)
	else:
		# Migrate the three original models from v1 without charging the player.
		if previous_car>=0 and previous_car<3:
			car=int([0,2,5][previous_car])
			owned_cars[car]=true
			car_slots[car]=0
			fuel=float(c.get_value("game","fuel",100.0))
	prices.assign(c.get_value("game","prices",prices))
	shares.assign(c.get_value("game","shares",shares))
	trend.assign(c.get_value("game","trend",trend))
	homes.assign(c.get_value("game","homes",homes))
	renovated.assign(c.get_value("game","renovated",renovated))
	property_market = float(c.get_value("game","property_market",1.0))
	market_news = str(c.get_value("game","market_news",market_news))
	quality = clampi(int(c.get_value("game","quality",2)),0,2)

func fleet_count() -> int:
	var n:=0
	for owned in owned_cars:
		if owned:
			n+=1
	return n

func capacity() -> int:
	var n:=0
	for i in range(garages.size()):
		if garages[i]:
			n+=int(Vehicles.GARAGE_CAPACITIES[i])
	return n

func garage_used(garage_id: int) -> int:
	var count:=0
	for i in range(owned_cars.size()):
		if owned_cars[i] and Vehicles.garage_for_slot(car_slots[i])==garage_id:
			count+=1
	return count

func free_slot(garage_id: int=-1, ignore_car: int=-1) -> int:
	for slot in range(Vehicles.SLOT_POSITIONS.size()):
		var g:=Vehicles.garage_for_slot(slot)
		if not garages[g] or (garage_id>=0 and g!=garage_id):
			continue
		var used:=false
		for i in range(owned_cars.size()):
			if owned_cars[i] and car_slots[i]==slot and i!=ignore_car:
				used=true
				break
		if not used:
			return slot
	return -1

func buy_vehicle(i: int) -> bool:
	var slot:=free_slot()
	if owned_cars[i] or slot<0 or not pay(float(Vehicles.PRICES[i])):
		return false
	owned_cars[i]=true
	car_slots[i]=slot
	car_fuels[i]=100
	car_at_slot[i]=true
	car_angles[i]=0
	car=i
	save_game()
	return true

func buy_garage(i: int) -> bool:
	if garages[i] or not pay(float(Vehicles.GARAGE_PRICES[i])):
		return false
	garages[i]=true
	save_game()
	return true

func store_vehicle(i: int, garage_id: int) -> bool:
	if not owned_cars[i] or not garages[garage_id]:
		return false
	var slot:=free_slot(garage_id,i)
	if slot<0:
		return false
	car_slots[i]=slot
	car_at_slot[i]=true
	car_angles[i]=0
	save_game()
	return true

func sell_vehicle(i: int) -> void:
	if not owned_cars[i]:
		return
	cash+=roundf(float(Vehicles.PRICES[i])*0.70)
	owned_cars[i]=false
	car_slots[i]=-1
	car_fuels[i]=100.0
	car_at_slot[i]=true
	if car==i:
		car=-1
		for k in range(owned_cars.size()):
			if owned_cars[k]:
				car=k
				break
	save_game()
