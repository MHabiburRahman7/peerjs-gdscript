
class_name P2PHost
extends Node

var network: P2PPeerCommon
var events: P2PEventManager


func _init(peer_id: String = "") -> void:
	network = P2PPeerCommon.new(peer_id)
	events = network.events


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if network != null:
		network.poll(delta)


func start() -> Error:
	return network.start()


func stop() -> void:
	network.stop()


func on(event_name: String, callback: Callable) -> void:
	events.on(event_name, callback)


func off(event_name: String, callback: Callable) -> void:
	events.off(event_name, callback)


func send_to(peer_id: String, data: Variant) -> Error:
	return network.send_data(peer_id, data)


func send_bytes_to(peer_id: String, data: PackedByteArray) -> Error:
	return network.send_bytes(peer_id, data)


func broadcast(data: Variant) -> Error:
	return network.broadcast(data)


func get_clients() -> Array[String]:
	return network.registry.get_clients()


func get_connection(peer_id: String) -> P2PPeerConnection:
	return network.get_connection(peer_id)


func kick(peer_id: String) -> void:
	network.close_peer(peer_id)
