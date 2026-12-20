class_name P2PPeerID
extends RefCounted


static func new_uuid() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)

	# UUID version 4
	bytes[6] = (bytes[6] & 0x0f) | 0x40

	# RFC 4122 variant
	bytes[8] = (bytes[8] & 0x3f) | 0x80

	var hex := bytes.hex_encode()

	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8),
		hex.substr(8, 4),
		hex.substr(12, 4),
		hex.substr(16, 4),
		hex.substr(20, 12)
	]


static func new_peer_id(prefix: String = "gd-") -> String:
	return prefix + new_uuid().replace("-", "").substr(0, 12)


static func new_token() -> String:
	return new_uuid().replace("-", "")
