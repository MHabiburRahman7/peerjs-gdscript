
# PeerJS GDScript

A simple Peer-to-Peer (P2P) networking SDK for Godot, using WebRTC and the public PeerJS signaling server.

The goal is to make P2P networking easier to integrate into Godot projects without having to build and maintain your own signaling server.

## Features

- **Peer Discovery** – Register peers using the PeerJS signaling server.
- **WebRTC Connections** – Establish direct P2P connections between peers.
- **Host / Client Architecture** – Create a host and connect multiple clients.
- **Multi-Peer Support** – Handle multiple simultaneous client connections.
- **Data Messaging** – Send dictionaries, variants, and raw bytes.
- **Broadcasting** – Send messages to all connected clients.
- **Connection Events** – Track peer connections and disconnections.
- **Reconnection** – Allow clients to reconnect after disconnecting.

## How It Works

This SDK uses:

- **PeerJS Signaling Server** for peer registration and connection negotiation.
- **WebRTC** for direct peer-to-peer communication.
- **Godot GDScript** for the networking implementation.

The signaling server is only used to establish connections. Actual data communication happens directly between peers whenever network conditions allow.

## Getting Started

Clone or download this repository and add it to your Godot project.

### Creating a Host

```gdscript
extends Node

var host: P2PHost

func _ready() -> void:
    host = P2PHost.new("my-host")
    add_child(host)

    host.on("open", _on_open)
    host.on("peer_connected", _on_peer_connected)
    host.on("peer_disconnected", _on_peer_disconnected)
    host.on("data", _on_data)

    host.start()


func _on_open(peer_id: String) -> void:
    print("Host registered: ", peer_id)


func _on_peer_connected(peer_id: String) -> void:
    print("Client connected: ", peer_id)


func _on_peer_disconnected(peer_id: String) -> void:
    print("Client disconnected: ", peer_id)


func _on_data(peer_id: String, data: Variant) -> void:
    print("Received from ", peer_id, ": ", data)
```

### Creating a Client

```gdscript
extends Node

var client: P2PClient

func _ready() -> void:
    client = P2PClient.new("my-client")
    add_child(client)

    client.on("open", _on_open)
    client.on("peer_connected", _on_peer_connected)
    client.on("data", _on_data)

    client.start()


func _on_open(peer_id: String) -> void:
    print("Client registered: ", peer_id)

    client.connect_to_peer("my-host")


func _on_peer_connected(peer_id: String) -> void:
    print("Connected to: ", peer_id)

    client.send({
        "type": "hello",
        "message": "Hello from client!"
    })


func _on_data(peer_id: String, data: Variant) -> void:
    print("Received from ", peer_id, ": ", data)
```

### Sending and Broadcasting

From the host:

```gdscript
# Send to a specific client
host.send_to("my-client", {
    "type": "message",
    "message": "Hello client!"
})

# Send to all connected clients
host.broadcast({
    "type": "broadcast",
    "message": "Hello everyone!"
})
```

From the client:

```gdscript
client.send({
    "type": "message",
    "message": "Hello host!"
})
```

## Events

Both host and client expose an event-based API.

| Event | Description |
|---|---|
| `open` | Successfully registered with the signaling server |
| `peer_connected` | A WebRTC peer connection is established |
| `peer_disconnected` | A peer connection is closed |
| `data` | Data received from a peer |
| `error` | An error occurred |
| `closed` | Signaling connection closed |

## Project Status

**Experimental / Work in Progress**

Currently tested:

- Peer registration.
- Single-peer connections.
- Multiple clients connecting to one host.
- Client-to-host messaging.
- Host-to-client messaging.
- Host broadcasting.
- Client disconnection detection.
- Client reconnection.
- Messaging after reconnection.

The SDK is still evolving. APIs and internal architecture may change.

## Limitations

- Requires an internet connection for PeerJS signaling.
- Uses the public PeerJS signaling server.
- WebRTC connectivity depends on network conditions.
- Currently uses a STUN server; TURN relay support is not yet implemented.
- Not intended to be a complete multiplayer networking framework.

## License

This project is licensed under the [MIT License](LICENSE).

## Contributions

Issues, suggestions, and contributions are welcome!

If you find a bug or have an idea for improvement, feel free to open an issue or submit a pull request.
