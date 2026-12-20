class_name P2PEventManager
extends RefCounted

var listeners: Dictionary = {}


func on(event_name: String, callback: Callable) -> void:
	if not listeners.has(event_name):
		listeners[event_name] = []

	listeners[event_name].append(callback)


func emit(event_name: String, args: Array = []) -> void:
	var callbacks: Array = listeners.get(event_name, []).duplicate()

	for callback in callbacks:
		if callback.is_valid():
			callback.callv(args)


func off(event_name: String, callback: Callable) -> void:
	if not listeners.has(event_name):
		return

	var callbacks: Array = listeners[event_name]

	callbacks.erase(callback)

	if callbacks.is_empty():
		listeners.erase(event_name)


func clear() -> void:
	listeners.clear()
