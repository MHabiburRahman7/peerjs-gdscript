
class_name P2PPeerRegistry
extends RefCounted

signal peer_connected(peer_id: String)
signal peer_disconnected(peer_id: String)
signal data_received(peer_id: String, data: Variant)

var connections: Dictionary = {}


func add(
	peer_id: String,
	pc: WebRTCPeerConnection,
	channel: WebRTCDataChannel = null,
	metadata: Dictionary = {}
) -> P2PPeerConnection:
	if connections.has(peer_id):
		remove(peer_id)

	var connection := P2PPeerConnection.new(
		peer_id,
		channel,
		pc,
		metadata
	)

	connections[peer_id] = connection

	connection.opened.connect(_on_opened)
	connection.closed.connect(_on_closed)
	connection.data_received.connect(_on_data_received)

	return connection


func get_connection(peer_id: String) -> P2PPeerConnection:
	return connections.get(peer_id)


func get_open_connection(peer_id: String) -> P2PPeerConnection:
	var connection: P2PPeerConnection = connections.get(peer_id)

	if connection == null or not connection.is_open:
		return null

	return connection


func get_clients() -> Array[String]:
	var result: Array[String] = []

	for peer_id in connections:
		var connection: P2PPeerConnection = connections[peer_id]

		if connection.is_open:
			result.append(peer_id)

	return result


func send(peer_id: String, data: Variant) -> Error:
	var connection := get_open_connection(peer_id)

	if connection == null:
		return ERR_UNCONFIGURED

	return connection.send(data)


func send_bytes(peer_id: String, data: PackedByteArray) -> Error:
	var connection := get_open_connection(peer_id)

	if connection == null:
		return ERR_UNCONFIGURED

	return connection.send_bytes(data)


func broadcast(data: Variant) -> Error:
	var first_error := OK

	for peer_id in connections.keys():
		var connection: P2PPeerConnection = connections.get(peer_id)

		if connection != null and connection.is_open:
			var error := connection.send(data)

			if error != OK and first_error == OK:
				first_error = error

	return first_error


func remove(peer_id: String) -> void:
	var connection: P2PPeerConnection = connections.get(peer_id)

	if connection == null:
		return

	connections.erase(peer_id)

	var was_open := connection.is_open

	connection.close()

	if was_open:
		peer_disconnected.emit(peer_id)


func clear() -> void:
	for peer_id in connections.keys():
		remove(peer_id)

func poll() -> void:
	for peer_id in connections.keys():
		var connection: P2PPeerConnection = connections.get(peer_id)

		if connection == null:
			continue

		if connection.peer_connection != null:
			connection.peer_connection.poll()

			var state := connection.peer_connection.get_connection_state()

			if (state == WebRTCPeerConnection.STATE_FAILED 
				|| state == WebRTCPeerConnection.STATE_CLOSED):
				remove(peer_id)
				continue

		connection.poll()

func _on_opened(peer_id: String) -> void:
	if connections.has(peer_id):
		peer_connected.emit(peer_id)


func _on_closed(peer_id: String) -> void:
	if connections.has(peer_id):
		remove(peer_id)


func _on_data_received(peer_id: String, data: Variant) -> void:
	if connections.has(peer_id):
		data_received.emit(peer_id, data)
