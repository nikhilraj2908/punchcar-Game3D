extends Node
## Same-network (LAN) multiplayer manager using UDP room discovery and ENetMultiplayerPeer.

signal rooms_changed
signal room_state_changed
signal connection_failed_msg(msg: String)
signal host_disconnected
signal all_match_peers_ready
signal peer_left_match(peer_id: int)

enum Mode { OFFLINE, HOST, CLIENT }

const DISCOVERY_PORTS := [42731, 42733, 42734]
const DEFAULT_GAME_PORT := 42732
const MAX_PORT_TRIES := 6
const BEACON_INTERVAL := 0.85
const ROOM_EXPIRE_SEC := 4.2
const PROTO_ID := "punchcar_lan_v1"
const MATCH_SCENE_PATH := "res://scenes/Match3D.tscn"
const LOADER_PATH := "res://scenes/Loading3D.tscn"
const BOT_NAMES := [
	"CyberFang", "IronBrawler", "TurboViper", "NeonDrifter",
	"VoltCrusher", "PlasmaRex", "ApexKnight", "BlazeFist",
	"FrostBite", "TitanCore", "ShadowSpin"
]

var mode: int = Mode.OFFLINE
var room_name := ""
var max_players := 4
var host_port := DEFAULT_GAME_PORT
var connected_ip := ""
var status_text := ""
var in_match := false
var match_generation := 0
var match_seed := 0

var peers: Dictionary = {}
var discovered_rooms: Dictionary = {}
var pending_roster: Array[Dictionary] = []

var _instance_uid := ""
var _udp_rx: PacketPeerUDP = null
var _udp_tx: PacketPeerUDP = null
var _rx_bound_port := 0
var _discovery_active := false
var _beacon_timer := 0.0
var _expire_timer := 0.0
var _match_ready_peers: Dictionary = {}


func _ready() -> void:
	randomize()
	_instance_uid = "%d_%d" % [OS.get_process_id(), randi()]
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_online() -> bool:
	return mode != Mode.OFFLINE


func is_host() -> bool:
	return mode == Mode.HOST


func local_peer_id() -> int:
	if not is_online() or multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()


func get_local_ipv4() -> String:
	var best := ""
	for addr in IP.get_local_addresses():
		var ip := String(addr)
		if ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
		if best.is_empty():
			best = ip
	return best if not best.is_empty() else "127.0.0.1"


func _get_broadcast_targets() -> Array[String]:
	var targets: Array[String] = ["255.255.255.255", "127.0.0.1"]
	for addr in IP.get_local_addresses():
		var ip := String(addr)
		if ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		var parts := ip.split(".")
		if parts.size() == 4:
			var bcast := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not (bcast in targets):
				targets.append(bcast)
	return targets


func start_discovery() -> void:
	_discovery_active = true
	if _udp_rx == null:
		_udp_rx = PacketPeerUDP.new()
		_rx_bound_port = 0
		for p in DISCOVERY_PORTS:
			if _udp_rx.bind(int(p), "*") == OK:
				_rx_bound_port = int(p)
				break
		if _rx_bound_port == 0:
			_udp_rx = null


func stop_discovery() -> void:
	_discovery_active = false
	if _udp_rx != null:
		_udp_rx.close()
		_udp_rx = null
	_rx_bound_port = 0


func refresh_discovery() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var pruned := false
	for k in discovered_rooms.keys():
		var rm: Dictionary = discovered_rooms[k]
		if now - float(rm.get("last_seen", 0.0)) > 2.2:
			discovered_rooms.erase(k)
			pruned = true
	if pruned:
		rooms_changed.emit()
	if is_host() and not in_match:
		_broadcast_beacon()


func get_discovered_rooms() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k in discovered_rooms.keys():
		list.append(discovered_rooms[k])
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := float(a.get("last_seen", 0.0))
		var tb := float(b.get("last_seen", 0.0))
		if absf(ta - tb) > 1.5:
			return ta > tb
		return String(a.get("room", "")) < String(b.get("room", ""))
	)
	return list


func host_room(p_room_name: String, p_max_players: int = 4) -> String:
	var clean_name := p_room_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "%s's Arena" % GameConfig.player_name
	leave_room(false)
	var peer := ENetMultiplayerPeer.new()
	var err := ERR_CANT_CREATE
	var chosen_port := DEFAULT_GAME_PORT
	for offset in MAX_PORT_TRIES:
		var try_port := DEFAULT_GAME_PORT + offset
		err = peer.create_server(try_port, clampi(p_max_players, 2, 8))
		if err == OK:
			chosen_port = try_port
			break
	if err != OK:
		status_text = "Could not open LAN host port."
		room_state_changed.emit()
		return status_text
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOST
	room_name = clean_name
	max_players = clampi(p_max_players, 2, 8)
	host_port = chosen_port
	in_match = false
	connected_ip = get_local_ipv4()
	status_text = "Hosting on %s:%d" % [connected_ip, host_port]
	peers.clear()
	peers[1] = _build_local_profile(1, 0, true)
	_beacon_timer = 0.0
	_broadcast_beacon()
	room_state_changed.emit()
	return ""


func join_room(ip: String, port: int = DEFAULT_GAME_PORT) -> String:
	var clean_ip := ip.strip_edges()
	if clean_ip.to_lower() == "localhost":
		clean_ip = "127.0.0.1"
	if clean_ip.is_empty():
		return "Enter the host's IP address on your network."
	leave_room(false)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_ip, port)
	if err != OK:
		status_text = "Could not connect to %s:%d" % [clean_ip, port]
		room_state_changed.emit()
		return status_text
	multiplayer.multiplayer_peer = peer
	mode = Mode.CLIENT
	connected_ip = clean_ip
	host_port = port
	in_match = false
	room_name = clean_ip
	status_text = "Connecting to %s:%d..." % [clean_ip, port]
	peers.clear()
	room_state_changed.emit()
	return ""


func leave_room(notify: bool = true) -> void:
	if _udp_tx != null:
		_udp_tx.close()
		_udp_tx = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	mode = Mode.OFFLINE
	in_match = false
	room_name = ""
	connected_ip = ""
	status_text = ""
	peers.clear()
	pending_roster.clear()
	_match_ready_peers.clear()
	if notify:
		room_state_changed.emit()


func get_sorted_peers() -> Array[Dictionary]:
	var keys := peers.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for pid in keys:
		out.append(peers[pid])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("slot", 99)) < int(b.get("slot", 99))
	)
	return out


func sync_local_profile() -> void:
	if not is_online():
		return
	var pid := local_peer_id()
	var existing_slot := int(peers.get(pid, {}).get("slot", 0))
	var existing_ready := bool(peers.get(pid, {}).get("ready", is_host()))
	var prof := _build_local_profile(pid, existing_slot, existing_ready)
	if is_host():
		peers[1] = prof
		_broadcast_room_snapshot()
		room_state_changed.emit()
	elif multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		peers[pid] = prof
		_rpc_update_profile.rpc_id(1, prof)


func sync_room_match_settings() -> void:
	if is_host():
		_broadcast_room_snapshot()
		_broadcast_beacon()
		room_state_changed.emit()


func toggle_ready() -> void:
	if not is_online() or is_host():
		return
	var pid := local_peer_id()
	var cur := bool(peers.get(pid, {}).get("ready", false))
	var nxt := not cur
	if peers.has(pid):
		var d: Dictionary = peers[pid]
		d["ready"] = nxt
		peers[pid] = d
	_rpc_set_ready.rpc_id(1, nxt)
	room_state_changed.emit()


func all_clients_ready() -> bool:
	for pid in peers.keys():
		if int(pid) == 1:
			continue
		if not bool(peers[pid].get("ready", false)):
			return false
	return true


func start_network_match() -> void:
	if not is_host():
		return
	var roster := _build_match_roster()
	match_generation += 1
	match_seed = randi()
	in_match = true
	_match_ready_peers.clear()
	_rpc_begin_match.rpc(roster, GameConfig.arena_index, GameConfig.mode_index, GameConfig.bot_count, match_seed, match_generation)


func refresh_match_roster() -> void:
	if is_host():
		pending_roster = _build_match_roster()


func notify_match_scene_loaded() -> void:
	if not is_online():
		return
	if is_host():
		_match_ready_peers[1] = true
		if has_all_match_peers_loaded():
			all_match_peers_ready.emit()
	else:
		_rpc_match_scene_loaded.rpc_id(1, match_generation)


func has_all_match_peers_loaded() -> bool:
	if not is_host():
		return true
	for pid in peers.keys():
		if not _match_ready_peers.has(int(pid)):
			return false
	return true


func get_local_roster_idx() -> int:
	var my_id := local_peer_id()
	for i in pending_roster.size():
		if int(pending_roster[i].get("peer_id", 0)) == my_id:
			return i
	return 0


func _process(delta: float) -> void:
	if _discovery_active and _udp_rx != null:
		_poll_discovery_packets()
		_expire_timer += delta
		if _expire_timer >= 0.75:
			_expire_timer = 0.0
			var now := Time.get_ticks_msec() / 1000.0
			var changed := false
			for k in discovered_rooms.keys():
				if now - float(discovered_rooms[k].get("last_seen", 0.0)) > ROOM_EXPIRE_SEC:
					discovered_rooms.erase(k)
					changed = true
			if changed:
				rooms_changed.emit()

	if is_host() and not in_match:
		_beacon_timer += delta
		if _beacon_timer >= BEACON_INTERVAL:
			_beacon_timer = 0.0
			_broadcast_beacon()


func _poll_discovery_packets() -> void:
	var changed := false
	while _udp_rx.get_available_packet_count() > 0:
		var raw := _udp_rx.get_packet()
		var sender_ip := _udp_rx.get_packet_ip()
		if raw.is_empty():
			continue
		var txt := raw.get_string_from_utf8()
		var parsed: Variant = JSON.parse_string(txt)
		if not (parsed is Dictionary):
			continue
		var data: Dictionary = parsed
		if String(data.get("proto", "")) != PROTO_ID:
			continue
		if String(data.get("uid", "")) == _instance_uid:
			continue
		if sender_ip.is_empty():
			continue
		var r_port := int(data.get("port", DEFAULT_GAME_PORT))
		var key := "%s:%d" % [sender_ip, r_port]
		var now := Time.get_ticks_msec() / 1000.0
		var entry := {
			"key": key,
			"ip": sender_ip,
			"port": r_port,
			"room": String(data.get("room", "LAN Room")),
			"host": String(data.get("host", "Host")),
			"players": int(data.get("players", 1)),
			"max_players": int(data.get("max_players", 4)),
			"arena": int(data.get("arena", 0)),
			"mode": int(data.get("mode", 0)),
			"last_seen": now,
		}
		var prev: Dictionary = discovered_rooms.get(key, {})
		if prev.is_empty() or int(prev.get("players", -1)) != int(entry["players"]) or String(prev.get("room", "")) != String(entry["room"]) or int(prev.get("arena", -1)) != int(entry["arena"]):
			changed = true
		discovered_rooms[key] = entry
	if changed:
		rooms_changed.emit()


func _broadcast_beacon() -> void:
	if _udp_tx == null:
		_udp_tx = PacketPeerUDP.new()
		_udp_tx.set_broadcast_enabled(true)
	var payload := JSON.stringify({
		"proto": PROTO_ID,
		"uid": _instance_uid,
		"room": room_name,
		"host": GameConfig.player_name,
		"port": host_port,
		"players": peers.size(),
		"max_players": max_players,
		"arena": GameConfig.arena_index,
		"mode": GameConfig.mode_index,
	}).to_utf8_buffer()
	var targets := _get_broadcast_targets()
	for target_ip in targets:
		for p in DISCOVERY_PORTS:
			if _udp_tx.set_dest_address(target_ip, int(p)) == OK:
				_udp_tx.put_packet(payload)


func _build_local_profile(pid: int, slot: int, ready: bool) -> Dictionary:
	return {
		"peer_id": pid,
		"slot": slot,
		"name": GameConfig.player_name,
		"level": GameConfig.player_level,
		"body": GameConfig.body_index,
		"paint": GameConfig.paint_index,
		"wheel": GameConfig.wheel_index,
		"glove": GameConfig.glove_index,
		"trail": GameConfig.trail_index,
		"celebration": GameConfig.celebration_index,
		"upg_speed": GameConfig.upg_speed,
		"upg_punch": GameConfig.upg_punch,
		"upg_turn": GameConfig.upg_turn,
		"max_hp": GameConfig.get_player_max_hp(),
		"power_bonus": GameConfig.get_player_power_duration(0.0),
		"boost_spd": GameConfig.get_boost_speed_bonus(),
		"boost_dur": GameConfig.get_boost_duration_mult(),
		"ready": ready,
	}


func _next_free_slot() -> int:
	var used: Dictionary = {}
	for pid in peers.keys():
		used[int(peers[pid].get("slot", -1))] = true
	var slot := 0
	while used.has(slot):
		slot += 1
	return slot


func _build_match_roster() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var humans := get_sorted_peers()
	for i in humans.size():
		var h: Dictionary = humans[i].duplicate()
		h["slot"] = i
		h["is_bot"] = false
		out.append(h)
	var remaining := maxi(0, mini(GameConfig.bot_count, 12 - out.size()))
	for b in remaining:
		var slot := out.size()
		out.append({
			"peer_id": 0,
			"slot": slot,
			"is_bot": true,
			"name": BOT_NAMES[b % BOT_NAMES.size()],
			"body": slot % 4,
			"paint": (slot + 2) % GameConfig.PAINTS.size(),
			"wheel": slot % 4,
			"glove": slot % 4,
			"trail": slot % 3,
			"upg_speed": 1,
			"upg_punch": 0,
			"upg_turn": 1,
		})
	return out


func _broadcast_room_snapshot() -> void:
	if not is_host() or multiplayer.multiplayer_peer == null:
		return
	var peer_list := get_sorted_peers()
	_rpc_room_snapshot.rpc(room_name, max_players, host_port, GameConfig.arena_index, GameConfig.mode_index, GameConfig.bot_count, peer_list)


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	if not is_host():
		return
	peers.erase(id)
	_match_ready_peers.erase(id)
	if in_match:
		peer_left_match.emit(id)
		if has_all_match_peers_loaded():
			all_match_peers_ready.emit()
	else:
		_broadcast_room_snapshot()
	room_state_changed.emit()


func _on_connected_to_server() -> void:
	var pid := multiplayer.get_unique_id()
	status_text = "Joined room! Waiting for host..."
	_rpc_register_player.rpc_id(1, _build_local_profile(pid, -1, false))
	room_state_changed.emit()


func _on_connection_failed() -> void:
	var msg := "Connection failed (%s:%d). Check IP & Wi-Fi." % [connected_ip, host_port]
	leave_room(false)
	status_text = msg
	connection_failed_msg.emit(msg)
	room_state_changed.emit()


func _on_server_disconnected() -> void:
	var was_in_match := in_match
	leave_room(false)
	status_text = "Host closed the room."
	host_disconnected.emit()
	room_state_changed.emit()
	if was_in_match:
		var tree := get_tree()
		if tree != null:
			tree.change_scene_to_file("res://scenes/Lobby3D.tscn")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_register_player(profile: Dictionary) -> void:
	if not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	var clean := profile.duplicate()
	clean["peer_id"] = sender
	clean["slot"] = int(peers[sender]["slot"]) if peers.has(sender) else _next_free_slot()
	clean["ready"] = false
	clean["name"] = String(clean.get("name", "Player")).substr(0, 18)
	peers[sender] = clean
	_broadcast_room_snapshot()
	room_state_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_update_profile(profile: Dictionary) -> void:
	if not is_host() or not peers.has(multiplayer.get_remote_sender_id()):
		return
	var sender := multiplayer.get_remote_sender_id()
	var clean := profile.duplicate()
	clean["peer_id"] = sender
	clean["slot"] = int(peers[sender].get("slot", 0))
	clean["ready"] = bool(peers[sender].get("ready", false))
	clean["name"] = String(clean.get("name", "Player")).substr(0, 18)
	peers[sender] = clean
	_broadcast_room_snapshot()
	room_state_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_ready(is_ready: bool) -> void:
	if not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	if peers.has(sender):
		var d: Dictionary = peers[sender]
		d["ready"] = is_ready
		peers[sender] = d
		_broadcast_room_snapshot()
		room_state_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_room_snapshot(p_room: String, p_max: int, p_port: int, p_arena: int, p_mode: int, p_bots: int, peer_list: Array) -> void:
	if is_host():
		return
	room_name = p_room
	max_players = p_max
	host_port = p_port
	in_match = false
	GameConfig.arena_index = clampi(p_arena, 0, GameConfig.ARENAS.size() - 1)
	GameConfig.mode_index = clampi(p_mode, 0, GameConfig.MODES.size() - 1)
	GameConfig.bot_count = p_bots
	peers.clear()
	for entry in peer_list:
		if entry is Dictionary:
			var d: Dictionary = entry
			peers[int(d.get("peer_id", 0))] = d
	status_text = "In room: %s (%d/%d)" % [room_name, peers.size(), max_players]
	room_state_changed.emit()


@rpc("authority", "call_local", "reliable")
func _rpc_begin_match(roster: Array, p_arena: int, p_mode: int, p_bots: int, p_seed: int, gen: int) -> void:
	pending_roster.clear()
	for item in roster:
		if item is Dictionary:
			pending_roster.append(item)
	match_generation = gen
	match_seed = p_seed
	in_match = true
	_match_ready_peers.clear()
	GameConfig.arena_index = clampi(p_arena, 0, GameConfig.ARENAS.size() - 1)
	GameConfig.mode_index = clampi(p_mode, 0, GameConfig.MODES.size() - 1)
	GameConfig.bot_count = p_bots
	GameConfig.loading_target = MATCH_SCENE_PATH
	get_tree().change_scene_to_file(LOADER_PATH)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_match_scene_loaded(gen: int) -> void:
	if not is_host() or gen != match_generation:
		return
	var sender := multiplayer.get_remote_sender_id()
	_match_ready_peers[sender] = true
	if has_all_match_peers_loaded():
		all_match_peers_ready.emit()
