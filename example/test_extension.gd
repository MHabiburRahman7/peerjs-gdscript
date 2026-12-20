extends Node

func _ready() -> void:
	print("WebRTC available: ",
		ClassDB.class_exists("WebRTCPeerConnection"))

	print("Data channel available: ",
		ClassDB.class_exists("WebRTCDataChannel"))
