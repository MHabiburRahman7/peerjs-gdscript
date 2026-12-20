
class_name P2PPeerCommon
extends RefCounted

var peer_id: String
var connections: Dictionary:
	get:
		return registry.connections

var events: P2PEventManager

var signaling: P2PPeerSignaling
var webrtc: P2PPeerWebRTC
var registry: P2PPeerRegistry

var is_started := false


func _init(p_peer_id: String = "") -> void:
	peer_id = p_peer_id if not p_peer_id.is_empty() else P2PPeerID.new_peer_id()

	events = P2PEventManager.new()

	registry = P2PPeerRegistry.new()
	signaling = P2PPeerSignaling.new()
	webrtc = P2PPeerWebRTC.new(registry)

	_connect_modules()


func _new_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


func _connect_modules() -> void:
	signaling.opened.connect(_on_signaling_opened)
	signaling.message_received.connect(_on_signaling_message)
	signaling.error_occurred.connect(_on_error)
	signaling.closed.connect(_on_signaling_closed)

	webrtc.signal_outgoing.connect(_on_outgoing_signal)
	webrtc.error_occurred.connect(_on_error)

	registry.peer_connected.connect(
		func(remote_id):
			events.emit("peer_connected", [remote_id])
	)

	registry.peer_disconnected.connect(
		func(remote_id):
			events.emit("peer_disconnected", [remote_id])
	)

	registry.data_received.connect(
		func(remote_id, data):
			events.emit("data", [remote_id, data])
	)


func start() -> Error:
	if is_started:
		return ERR_ALREADY_IN_USE

	return signaling.connect_to_server(peer_id)


func poll(delta: float) -> void:
	signaling.poll(delta)
	registry.poll()


func stop() -> void:
	is_started = false
	registry.clear()
	signaling.close()


func connect_peer(
	remote_id: String,
	metadata: Dictionary = {}
) -> Error:
	print(
		"[P2P] Connect request: ",
		peer_id,
		" -> ",
		remote_id,
		" | Started: ",
		is_started
	)

	if not is_started:
		return ERR_UNCONFIGURED

	if registry.get_connection(remote_id) != null:
		return ERR_ALREADY_IN_USE

	var connection_id := "dc_" + P2PPeerID.new_token().substr(0, 16)

	return webrtc.create_outgoing(
		remote_id,
		connection_id,
		metadata
	)

func close_peer(remote_id: String) -> void:
	webrtc.close_peer(remote_id)
	registry.remove(remote_id)


func send_data(remote_id: String, data: Variant) -> Error:
	return registry.send(remote_id, data)


func send_bytes(remote_id: String, data: PackedByteArray) -> Error:
	return registry.send_bytes(remote_id, data)


func broadcast(data: Variant) -> Error:
	return registry.broadcast(data)


func get_connection(remote_id: String) -> P2PPeerConnection:
	return registry.get_connection(remote_id)


func _on_signaling_opened() -> void:
	is_started = true

	print("[P2P] Registered successfully: ", peer_id)

	events.emit("open", [peer_id])


func _on_signaling_closed() -> void:
	is_started = false
	registry.clear()
	events.emit("closed", [])


func _on_error(error: Variant) -> void:
	events.emit("error", [error])


func _on_outgoing_signal(
	message_type: String,
	remote_id: String,
	payload: Dictionary
) -> void:
	var error := signaling.send_signal(message_type, remote_id, payload)

	if error != OK:
		events.emit("error", [error])


func _on_signaling_message(message: Dictionary) -> void:
	
	var message_type: String = message.get("type", "")
	var remote_id: String = message.get("src", "")
	var payload: Dictionary = message.get("payload", {})

	match message_type:
		"OFFER":
			var error := webrtc.handle_offer(remote_id, payload)
			if error != OK:
				events.emit("error", [error])

		"ANSWER":
			var error := webrtc.handle_answer(remote_id, payload)
			if error != OK:
				events.emit("error", [error])

		"CANDIDATE":
			var error := webrtc.handle_candidate(remote_id, payload)
			if error != OK:
				events.emit("error", [error])

		"LEAVE", "CLOSE":
			close_peer(remote_id)

		"EXPIRE":
			events.emit("error", ["Connection offer expired"])
