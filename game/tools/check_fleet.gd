extends SceneTree
const Economy = preload("res://scripts/economy.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _initialize() -> void:
	var e:=Economy.new()
	check(e.cash==500.0,"Le solde initial doit être de 500 €.")
	check(e.capacity()==1,"La concession offre une place gratuite.")
	check(not e.buy_vehicle(0),"Un achat sans solde suffisant doit échouer.")
	e.cash=2000000
	check(e.buy_vehicle(0),"Acheter le premier véhicule.")
	check(e.fleet_count()==1 and e.car_slots[0]==0,"Le premier achat réserve la place 0.")
	check(not e.buy_vehicle(1),"La place gratuite est occupée.")
	check(e.buy_garage(1),"Acheter le garage des Tilleuls.")
	check(e.capacity()==4,"Capacité après achat du garage des Tilleuls.")
	check(e.buy_vehicle(1) and e.buy_vehicle(2) and e.buy_vehicle(3),"Trois voitures doivent entrer dans le garage.")
	check(e.free_slot()==-1,"Les quatre places doivent être occupées.")
	check(not e.store_vehicle(0,1),"Un transfert vers un garage plein doit échouer.")
	check(e.buy_garage(2),"Acheter le garage du Canal.")
	check(e.store_vehicle(0,2),"Un transfert vers le Canal doit réussir.")
	check(Vehicles.garage_for_slot(e.car_slots[0])==2,"La voiture doit être rangée au Canal.")
	check(e.free_slot()==0,"Le transfert doit libérer la première place.")
	check(e.buy_vehicle(4),"Acheter un autre véhicule.")
	e.car=4
	e.fuel=44
	e.save_game()
	var restored:=Economy.new()
	restored.load_game()
	check(restored.fleet_count()==5 and restored.capacity()==8,"Restaurer la collection et la capacité.")
	check(is_equal_approx(restored.car_fuels[4],44.0),"Restaurer le carburant par véhicule.")
	check(restored.garage_used(2)==1,"Restaurer le rangement.")
	var balance:=restored.cash
	restored.sell_vehicle(4)
	check(not restored.owned_cars[4] and restored.cash>balance,"Revendre sans conserver le véhicule.")
	check(restored.free_slot()==0,"Revendre doit libérer une place.")
	for i in range(1,Vehicles.NAMES.size()):
		check(Vehicles.PRICES[i]>Vehicles.PRICES[i-1] and Vehicles.HORSEPOWER[i]>Vehicles.HORSEPOWER[i-1] and Vehicles.TOP_SPEED[i]>Vehicles.TOP_SPEED[i-1] and Vehicles.ACCELERATION[i]>Vehicles.ACCELERATION[i-1],"Ordre de progression des performances : %d." % i)
	if failures.is_empty():
		print("FLEET_TESTS_OK • progression, capacité, achat, transfert, sauvegarde et revente")
		quit(0)
	else:
		print("FLEET_TESTS_FAILED : ",failures)
		quit(1)
