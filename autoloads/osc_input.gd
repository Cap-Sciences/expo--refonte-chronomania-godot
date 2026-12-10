extends Node
## Reçoit des messages OSC en UDP et les convertit en actions d'input Godot.
## Activation, port et correspondances adresse → action : res://config/app_config.tres.
## Le reste du projet n'a donc pas à savoir si un appui vient d'un clavier ou du réseau.

## Émis pour chaque message reçu, qu'il corresponde à une action ou non.
signal message_received(address: String, arguments: Array)

var _peer: PacketPeerUDP


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if App.config.osc_enabled:
		listen(App.config.osc_port)
	else:
		set_process(false)


func _process(_delta: float) -> void:
	while _peer.get_available_packet_count() > 0:
		handle_packet(_peer.get_packet())


func _exit_tree() -> void:
	stop()


func listen(port: int) -> Error:
	stop()
	_peer = PacketPeerUDP.new()
	var error := _peer.bind(port)
	if error != OK:
		push_error("OscInput: impossible d'écouter le port %d (%s)" % [port, error_string(error)])
		_peer = null
		return error
	set_process(true)
	print("OscInput: écoute sur le port %d" % port)
	return OK


func stop() -> void:
	if _peer:
		_peer.close()
		_peer = null
	set_process(false)


func is_listening() -> bool:
	return _peer != null and _peer.is_bound()


## Décode un paquet OSC (message ou bundle) et déclenche les actions correspondantes.
func handle_packet(packet: PackedByteArray) -> void:
	var reader := OscReader.new(packet)
	if reader.read_string() == "#bundle":
		reader.position += 8  # Timetag ignoré : les messages sont traités immédiatement.
		while reader.can_read(4):
			var size := reader.read_int()
			handle_packet(packet.slice(reader.position, reader.position + size))
			reader.position += size
		return

	reader.position = 0
	var address := reader.read_string()
	var type_tags := reader.read_string()
	var arguments := []
	for tag: String in type_tags.trim_prefix(","):
		match tag:
			"i":
				arguments.append(reader.read_int())
			"f":
				arguments.append(reader.read_float())
			"s":
				arguments.append(reader.read_string())
			"T":
				arguments.append(true)
			"F":
				arguments.append(false)
			_:
				break  # Type non géré : on garde les arguments déjà lus.
	_dispatch(address, arguments)


func _dispatch(address: String, arguments: Array) -> void:
	message_received.emit(address, arguments)
	var action: StringName = App.config.osc_mappings.get(address, &"")
	if action.is_empty():
		return
	if not InputMap.has_action(action):
		push_warning("OscInput: action inconnue « %s » pour %s" % [action, address])
		return
	if arguments.is_empty():
		_send_action(action, true)
		await get_tree().process_frame
		_send_action(action, false)
	else:
		_send_action(action, _is_truthy(arguments[0]))


static func _send_action(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


static func _is_truthy(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return value != 0
	return true


## Lecture séquentielle d'un paquet OSC (big-endian, chaînes alignées sur 4 octets).
class OscReader:
	var data: PackedByteArray
	var position := 0

	func _init(bytes: PackedByteArray) -> void:
		data = bytes

	func can_read(size: int) -> bool:
		return position + size <= data.size()

	func read_int() -> int:
		if not can_read(4):
			return 0
		var value := (
			(data[position] << 24)
			| (data[position + 1] << 16)
			| (data[position + 2] << 8)
			| data[position + 3]
		)
		position += 4
		return value - 0x100000000 if value >= 0x80000000 else value

	func read_float() -> float:
		if not can_read(4):
			return 0.0
		var bytes := data.slice(position, position + 4)
		bytes.reverse()
		position += 4
		return bytes.decode_float(0)

	func read_string() -> String:
		var end := data.find(0, position)
		if end == -1:
			end = data.size()
		var text := data.slice(position, end).get_string_from_utf8()
		position = (end + 4) & ~3  # Saute le zéro final et le bourrage.
		return text
