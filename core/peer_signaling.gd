
class_name P2PPeerSignaling
extends RefCounted

signal opened
signal message_received(message: Dictionary)
signal error_occurred(error: Variant)
signal closed

const PEERJS_URL := "wss://0.peerjs.com/peerjs"
const PEERJS_KEY := "peerjs"
const PEERJS_VERSION := "1.5.5"

const HEARTBEAT_INTERVAL := 5.0
const REGISTRATION_TIMEOUT := 15.0

var websocket: WebSocketPeer
var peer_id := ""

var is_connected := false
var is_connecting := false

var _heartbeat_timer := 0.0
var _registration_timer := 0.0

func connect_to_server(p_peer_id: String) -> Error:
	if websocket != null:
		return ERR_ALREADY_IN_USE

	peer_id = p_peer_id
	websocket = WebSocketPeer.new()

	var params := {
		"key": PEERJS_KEY,
		"id": peer_id,
		"token": P2PPeerID.new_token(),
		"version": PEERJS_VERSION
	}

	var query := ""
	for key in params:
		if not query.is_empty():
			query += "&"

		query += str(key).uri_encode()
		query += "="
		query += str(params[key]).uri_encode()

	var error := websocket.connect_to_url(
		PEERJS_URL + "?" + query
	)

	if error != OK:
		websocket = null
		error_occurred.emit(error)
		return error

	is_connecting = true
	is_connected = false
	_registration_timer = 0.0
	_heartbeat_timer = 0.0

	return OK


func poll(delta: float) -> void:
	if websocket == null:
		return

	websocket.poll()
	
	var state := websocket.get_ready_state()

	if state == WebSocketPeer.STATE_CLOSED:
		if is_connecting or is_connected:
			error_occurred.emit("PeerJS WebSocket closed")
			_finish_close()
		return

	if is_connecting:
		_registration_timer += delta

		if _registration_timer >= REGISTRATION_TIMEOUT:
			error_occurred.emit("PeerJS registration timeout")
			close()
			return

	if state != WebSocketPeer.STATE_OPEN:
		return

	while websocket.get_available_packet_count() > 0:
		var packet := websocket.get_packet().get_string_from_utf8()
		var message = JSON.parse_string(packet)

		if message is Dictionary:
			_handle_message(message)

	if is_connected:
		_heartbeat_timer += delta

		if _heartbeat_timer >= HEARTBEAT_INTERVAL:
			var error := send({"type": "HEARTBEAT"})

			if error != OK:
				error_occurred.emit(error)
				close()
				return

			_heartbeat_timer = 0.0


func _handle_message(message: Dictionary) -> void:
	
	var message_type: String = message.get("type", "")

	match message_type:
		"OPEN":
			if is_connected:
				return

			is_connecting = false
			is_connected = true
			_registration_timer = 0.0
			opened.emit()

		"ERROR", "ID-TAKEN", "INVALID-KEY":
			error_occurred.emit(message)
			close()

		_:
			if is_connected:
				message_received.emit(message)


func send(message: Dictionary) -> Error:
	if websocket == null:
		return ERR_UNCONFIGURED

	if not is_connected:
		return ERR_CONNECTION_ERROR

	return websocket.send_text(JSON.stringify(message))


func send_signal(
	message_type: String,
	destination: String,
	payload: Dictionary
) -> Error:
	return send({
		"type": message_type,
		"dst": destination,
		"payload": payload
	})


func close() -> void:
	if websocket != null:
		websocket.close()

	_finish_close()


func _finish_close() -> void:
	var was_active := is_connected or is_connecting

	websocket = null
	is_connected = false
	is_connecting = false

	_registration_timer = 0.0
	_heartbeat_timer = 0.0

	if was_active:
		closed.emit()
