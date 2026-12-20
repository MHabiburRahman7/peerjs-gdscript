
class_name P2PPeerWebRTC
extends RefCounted

signal signal_outgoing(
	message_type: String,
	peer_id: String,
	payload: Dictionary
)
signal error_occurred(error: Variant)

const ICE_SERVERS := [
	{"urls": ["stun:stun.l.google.com:19302"]}
]

var registry: P2PPeerRegistry

var _pending_candidates: Dictionary = {}
var _remote_description_set: Dictionary = {}


func _init(p_registry: P2PPeerRegistry) -> void:
	registry = p_registry


func _create_peer() -> WebRTCPeerConnection:
	var pc := WebRTCPeerConnection.new()

	var error := pc.initialize({
		"iceServers": ICE_SERVERS
	})

	if error != OK:
		print("[WEBRTC] Peer initialization failed: ", error)
		error_occurred.emit(error)
		return null

	return pc


func create_outgoing(
	peer_id: String,
	connection_id: String,
	metadata: Dictionary = {}
) -> Error:
	var pc := _create_peer()

	if pc == null:
		return ERR_CANT_CREATE

	var channel := pc.create_data_channel("data", {
		"ordered": true
	})

	if channel == null:
		print("[WEBRTC] Data channel creation failed")
		pc.close()
		return ERR_CANT_CREATE

	var connection := registry.add(
		peer_id,
		pc,
		channel,
		metadata
	)

	_bind_peer(pc, connection, "offer", connection_id, metadata)

	var error := pc.create_offer()

	print("[WEBRTC] Create offer result: ", error)

	if error != OK:
		registry.remove(peer_id)

	return error


func handle_offer(
	peer_id: String,
	payload: Dictionary
) -> Error:
	var sdp: Dictionary = payload.get("sdp", {})
	var connection_id: String = payload.get("connectionId", "")

	if connection_id.is_empty() or sdp.is_empty():
		return ERR_INVALID_DATA

	if registry.get_connection(peer_id) != null:
		registry.remove(peer_id)

	var pc := _create_peer()

	if pc == null:
		return ERR_CANT_CREATE

	var metadata: Dictionary = payload.get("metadata", {})

	var connection := registry.add(
		peer_id,
		pc,
		null,
		metadata
	)

	_bind_peer(pc, connection, "answer", connection_id, {})

	var error := pc.set_remote_description(
		sdp.get("type", ""),
		sdp.get("sdp", "")
	)

	if error == OK:
		_remote_description_set[peer_id] = true
		_flush_candidates(peer_id)

	return error


func handle_answer(
	peer_id: String,
	payload: Dictionary
) -> Error:
	var connection := registry.get_connection(peer_id)

	if connection == null:
		return ERR_DOES_NOT_EXIST

	var sdp: Dictionary = payload.get("sdp", {})

	if sdp.is_empty():
		return ERR_INVALID_DATA

	var error := connection.peer_connection.set_remote_description(
		sdp.get("type", ""),
		sdp.get("sdp", "")
	)

	if error == OK:
		_remote_description_set[peer_id] = true
		_flush_candidates(peer_id)

	return error


func handle_candidate(
	peer_id: String,
	payload: Dictionary
) -> Error:
	if payload.get("type", "data") != "data":
		return ERR_INVALID_DATA

	var candidate: Dictionary = payload.get("candidate", {})

	if candidate.is_empty():
		return ERR_INVALID_DATA

	if not _remote_description_set.get(peer_id, false):
		if not _pending_candidates.has(peer_id):
			_pending_candidates[peer_id] = []

		_pending_candidates[peer_id].append(candidate)
		return OK

	var connection := registry.get_connection(peer_id)

	if connection == null:
		return ERR_DOES_NOT_EXIST

	return _add_candidate(connection.peer_connection, candidate)


func _add_candidate(
	pc: WebRTCPeerConnection,
	candidate: Dictionary
) -> Error:
	return pc.add_ice_candidate(
		str(candidate.get("sdpMid", "")),
		int(candidate.get("sdpMLineIndex", 0)),
		str(candidate.get("candidate", ""))
	)


func _flush_candidates(peer_id: String) -> void:
	if not _pending_candidates.has(peer_id):
		return

	var connection := registry.get_connection(peer_id)

	if connection == null:
		return

	var candidates: Array = _pending_candidates[peer_id]
	_pending_candidates.erase(peer_id)

	for candidate in candidates:
		var error := _add_candidate(
			connection.peer_connection,
			candidate
		)

		if error != OK:
			error_occurred.emit(error)


func _bind_peer(
	pc: WebRTCPeerConnection,
	connection: P2PPeerConnection,
	role: String,
	connection_id: String,
	metadata: Dictionary
) -> void:
	pc.session_description_created.connect(
		_on_session_description_created.bind(
			connection.peer_id,
			role,
			connection_id,
			metadata
		)
	)

	pc.ice_candidate_created.connect(
		_on_ice_candidate_created.bind(
			connection.peer_id,
			connection_id
		)
	)

	pc.data_channel_received.connect(
		_on_data_channel_received.bind(connection)
	)


func _on_session_description_created(
	type: String,
	sdp: String,
	peer_id: String,
	role: String,
	connection_id: String,
	metadata: Dictionary
) -> void:	
	var connection := registry.get_connection(peer_id)

	if connection == null:
		return

	var pc: WebRTCPeerConnection = connection.peer_connection

	var error := pc.set_local_description(type, sdp)

	if error != OK:
		error_occurred.emit(error)
		return

	var payload := {
		"type": "data",
		"sdp": {
			"type": type,
			"sdp": sdp
		},
		"connectionId": connection_id
	}

	if role == "offer":
		payload["label"] = "data"
		payload["reliable"] = true
		payload["serialization"] = "raw"
		payload["metadata"] = metadata

		signal_outgoing.emit("OFFER", peer_id, payload)

	elif role == "answer":
		signal_outgoing.emit("ANSWER", peer_id, payload)


func _on_ice_candidate_created(
	media: String,
	index: int,
	candidate: String,
	peer_id: String,
	connection_id: String
) -> void:
	if candidate.is_empty():
		return
		
	signal_outgoing.emit("CANDIDATE", peer_id, {
		"type": "data",
		"connectionId": connection_id,
		"candidate": {
			"candidate": candidate,
			"sdpMid": media,
			"sdpMLineIndex": index
		}
	})


func _on_data_channel_received(
	channel: WebRTCDataChannel,
	connection: P2PPeerConnection
) -> void:
	
	connection.data_channel = channel


func close_peer(peer_id: String) -> void:
	_pending_candidates.erase(peer_id)
	_remote_description_set.erase(peer_id)
