
extends Node

var host: P2PHost
var clients: Array[P2PClient] = []

var registered_peers: Dictionary = {}
var connected_clients: Dictionary = {}
var received_reconnect_message := false


func _ready() -> void:
	print("\n========== DISCONNECT / RECONNECT TEST ==========")

	# HOST
	host = P2PHost.new("test-host")
	add_child(host)

	host.on("open", _on_peer_open)
	host.on("peer_connected", _on_host_peer_connected)
	host.on("peer_disconnected", _on_host_peer_disconnected)
	host.on("data", _on_host_data)

	print("[TEST] Starting host...")
	print("[HOST] Start: ", host.start())

	# CLIENTS
	for i in range(3):
		var client := P2PClient.new("client-%d" % (i + 1))
		add_child(client)

		client.on("open", _on_peer_open)
		client.on("peer_connected", _on_client_peer_connected)
		client.on("data", _on_client_data)

		clients.append(client)

		print("[TEST] Starting client ", i + 1, "...")
		print("[CLIENT] Start: ", client.start())

	# Wait for registration.
	if not await wait_until(
		func(): return registered_peers.size() == 4,
		20.0
	):
		print("[TEST] Registration timeout!")
		return

	print("\n[TEST] All peers registered!")

	# Connect all clients.
	for client in clients:
		print("[TEST] Connecting ", client.host_id)
		print("[TEST] Result: ", client.connect_to_peer("test-host"))

	# Wait for three connections.
	if not await wait_until(
		func(): return connected_clients.size() == 3,
		20.0
	):
		print("[TEST] Initial connection timeout!")
		return

	print("\n[TEST] All three clients connected!")

	# DISCONNECT CLIENT 2.
	print("\n========== DISCONNECT CLIENT 2 ==========")

	print("[TEST] Disconnecting client-2...")

	clients[1].disconnect_from_peer()

	if not await wait_until(
		func(): return not connected_clients.has("client-2"),
		10.0
	):
		print("[TEST] Host did not detect disconnection!")
		return

	print("[TEST] Remaining clients: ", host.get_clients())

	if host.get_clients().size() != 2:
		print("[TEST] Registry cleanup failed!")
		return

	print("[TEST] Disconnect verified!")

	# RECONNECT CLIENT 2.
	print("\n========== RECONNECT CLIENT 2 ==========")

	# Clear old connection tracking.
	connected_clients.erase("client-2")

	print("[TEST] Reconnecting client-2...")
	print("[TEST] Connect result: ",
		clients[1].connect_to_peer("test-host"))

	if not await wait_until(
		func(): return connected_clients.has("client-2"),
		20.0
	):
		print("[TEST] Reconnection timeout!")
		return

	print("[TEST] Client-2 reconnected!")

	# TEST MESSAGE AFTER RECONNECT.
	print("\n========== RECONNECT MESSAGE TEST ==========")

	var message := {
		"type": "reconnect_test",
		"message": "Hello again from client-2!"
	}

	print("[CLIENT 2] Send result: ", clients[1].send(message))

	if not await wait_until(
		func(): return received_reconnect_message,
		10.0
	):
		print("[TEST] Message delivery failed!")
		return

	print("[TEST] Reconnected messaging works!")

	# SUMMARY
	print("\n========== TEST SUMMARY ==========")
	print("[PASS] Initial multi-peer connections")
	print("[PASS] Client disconnection")
	print("[PASS] Host connection count updated")
	print("[PASS] Client reconnection")
	print("[PASS] Messaging after reconnection")
	print("[TEST] DISCONNECT / RECONNECT PASSED!")


func wait_until(condition: Callable, timeout: float) -> bool:
	var elapsed := 0.0

	while elapsed < timeout:
		if condition.call():
			return true

		await get_tree().create_timer(0.1).timeout
		elapsed += 0.1

	return condition.call()


func _on_peer_open(peer_id: String) -> void:
	registered_peers[peer_id] = true
	print("[REGISTERED] ", peer_id)


func _on_host_peer_connected(peer_id: String) -> void:
	connected_clients[peer_id] = true
	print("[HOST] Connected: ", peer_id)


func _on_host_peer_disconnected(peer_id: String) -> void:
	connected_clients.erase(peer_id)
	print("[HOST] Disconnected: ", peer_id)


func _on_client_peer_connected(peer_id: String) -> void:
	print("[CLIENT] Connected to: ", peer_id)


func _on_host_data(peer_id: String, data: Variant) -> void:
	print("[HOST] Received from ", peer_id, ": ", data)

	if data is Dictionary:
		if data.get("type") == "reconnect_test":
			if peer_id == "client-2":
				received_reconnect_message = true


func _on_client_data(peer_id: String, data: Variant) -> void:
	print("[CLIENT] Received from ", peer_id, ": ", data)
