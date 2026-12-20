class_name P2PSDK
extends RefCounted


static func create_client(peer_id: String = "") -> P2PClient:
	return P2PClient.new(peer_id)


static func create_host(peer_id: String = "") -> P2PHost:
	return P2PHost.new(peer_id)
