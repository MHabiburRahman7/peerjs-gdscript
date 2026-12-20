
class_name P2PClient
extends Node

var network: P2PPeerCommon
var events: P2PEventManager
var host_id: String = ""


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
	host_id = ""


func on(event_name: String, callback: Callable) -> void:
	events.on(event_name, callback)


func off(event_name: String, callback: Callable) -> void:
	events.off(event_name, callback)


func connect_to_peer(
	remote_id: String,
	metadata: Dictionary = {}
) -> Error:
	host_id = remote_id
	return network.connect_peer(remote_id, metadata)


func disconnect_from_peer() -> void:
	if not host_id.is_empty():
		network.close_peer(host_id)
		host_id = ""


func send(data: Variant) -> Error:
	if host_id.is_empty():
		return ERR_UNCONFIGURED

	return network.send_data(host_id, data)


func send_bytes(data: PackedByteArray) -> Error:
	if host_id.is_empty():
		return ERR_UNCONFIGURED

	return network.send_bytes(host_id, data)
