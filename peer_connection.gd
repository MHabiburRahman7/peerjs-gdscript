
class_name P2PPeerConnection
extends RefCounted

signal opened(peer_id: String)
signal closed(peer_id: String)
signal data_received(peer_id: String, data: Variant)

var peer_id: String
var data_channel: WebRTCDataChannel
var peer_connection: WebRTCPeerConnection
var metadata: Dictionary = {}

var is_open := false


func _init(
	p_peer_id: String,
	p_data_channel: WebRTCDataChannel = null,
	p_peer_connection: WebRTCPeerConnection = null,
	p_metadata: Dictionary = {}
) -> void:
	peer_id = p_peer_id
	data_channel = p_data_channel
	peer_connection = p_peer_connection
	metadata = p_metadata.duplicate()

	if data_channel != null:
		is_open = data_channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func poll() -> void:
	if data_channel == null:
		return

	data_channel.poll()

	match data_channel.get_ready_state():
		WebRTCDataChannel.STATE_OPEN:
			if not is_open:
				is_open = true
				opened.emit(peer_id)

			_read_packets()

		WebRTCDataChannel.STATE_CLOSED:
			if is_open:
				is_open = false
				closed.emit(peer_id)


func _read_packets() -> void:
	while data_channel.get_available_packet_count() > 0:
		var packet := data_channel.get_packet()

		var data: Variant = packet

		if not data_channel.was_string_packet():
			data_received.emit(peer_id, packet)
			continue

		var text := packet.get_string_from_utf8()
		var parsed = JSON.parse_string(text)

		if parsed != null:
			data = parsed
		else:
			data = text

		data_received.emit(peer_id, data)


func send(data: Variant) -> Error:
	if not is_open or data_channel == null:
		return ERR_CONNECTION_ERROR

	if data is PackedByteArray:
		data_channel.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
		return data_channel.put_packet(data)

	data_channel.write_mode = WebRTCDataChannel.WRITE_MODE_TEXT

	var text := data if data is String else JSON.stringify(data)

	return data_channel.put_packet(text.to_utf8_buffer())


func send_bytes(data: PackedByteArray) -> Error:
	if not is_open or data_channel == null:
		return ERR_CONNECTION_ERROR

	data_channel.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY

	return data_channel.put_packet(data)


func close() -> void:
	if data_channel != null:
		data_channel.close()

	if peer_connection != null:
		peer_connection.close()

	var was_open := is_open
	is_open = false

	if was_open:
		closed.emit(peer_id)


func get_peer_id() -> String:
	return peer_id
