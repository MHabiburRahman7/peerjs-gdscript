extends Node

var host: P2PHost
var client: P2PClient

var host_ready := false
var client_ready := false
var connected := false


func _ready() -> void:
	print("\n========== P2P TEST ==========")

	host = P2PSDK.create_host("test-host")
	client = P2PSDK.create_client("test-client")

	add_child(host)
	add_child(client)

	host.on("open", _on_host_open)
	host.on("peer_connected", _on_host_peer_connected)
	host.on("data", _on_host_data)
	host.on("error", _on_error)

	client.on("open", _on_client_open)
	client.on("peer_connected", _on_client_peer_connected)
	client.on("data", _on_client_data)
	client.on("error", _on_error)

	print("Starting host...")
	print("Host start:", host.start())

	print("Starting client...")
	print("Client start:", client.start())


func _on_host_open(peer_id: String) -> void:
	host_ready = true
	print("[HOST] Registered: ", peer_id)
	_try_connect()


func _on_client_open(peer_id: String) -> void:
	client_ready = true
	print("[CLIENT] Registered: ", peer_id)
	_try_connect()


func _try_connect() -> void:
	if not host_ready or not client_ready:
		return

	if connected:
		return

	connected = true

	print("[TEST] Connecting client to host...")

	var error := client.connect_to_peer("test-host")

	print("[TEST] Connect result: ", error)


func _on_host_peer_connected(peer_id: String) -> void:
	print("[HOST] Peer connected: ", peer_id)


func _on_client_peer_connected(peer_id: String) -> void:
	print("[CLIENT] Peer connected: ", peer_id)

	print("[CLIENT] Sending test message...")

	var error := client.send({
		"type": "test",
		"message": "Hello from client!"
	})

	print("[CLIENT] Send result: ", error)


func _on_host_data(peer_id: String, packet: Variant) -> void:
	print("[HOST] Received from ", peer_id, ": ", packet)

	host.send_to(peer_id, {
		"type": "reply",
		"message": "Hello back from host!"
	})


func _on_client_data(peer_id: String, packet: Variant) -> void:
	print("[CLIENT] Received from ", peer_id, ": ", packet)


func _on_error(error: Variant) -> void:
	print("[ERROR] ", error)


func _exit_tree() -> void:
	if is_instance_valid(client):
		client.stop()

	if is_instance_valid(host):
		host.stop()
