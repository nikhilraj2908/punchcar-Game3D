@tool
extends EditorScript
## Open in Godot's Script editor, then File > Run (Ctrl+Shift+X).
func _run() -> void:
	var files := {}
	for base in ["game_config","lobby_3d","arena_3d","match_3d"]:
		var path: String = "res://scripts/"+base+".gd"
		var s := FileAccess.get_file_as_string(path).replace("\r\n","\n")
		if s.contains("# Skate Park integration"):
			print("Already installed in ",path)
			continue
		var original := s
		match base:
			"game_config":
				s = _append(s,"ARENAS",'	{"id":"skatepark","name":"Skate Park","sky_top":Color("#2889ed"),"sky_hor":Color("#cdefff"),"floor":Color("#bbbfc4"),"accent":Color("#13d4ff"),"pit":Color("#ff7628")},')
			"lobby_3d":
				for key in ["ARENA_IMAGES","ARENA_CARDS"]:
					s = _append(s,key,'	preload("res://assets/skate/preview.png"),')
			"arena_3d":
				s=s.replace("func _ready() -> void:", "var skate_entry = null\n\nfunc _ready() -> void:")
				s=s.replace("	_build_environment()\n","""	_build_environment()
	if GameConfig.ARENAS[GameConfig.arena_index]["id"] == "skatepark":
		skate_entry = preload("res://addons/skate_entry/park.gd").new()
		add_child(skate_entry)
		skate_entry.build(self)
		_build_mystery_boxes()
		_build_survival_ring()
		return
""")
				s=s.replace("	var m_mat := StandardMaterial3D.new()", "	if skate_entry != null:\n		spawns = skate_entry.pickups()\n	var m_mat := StandardMaterial3D.new()")
				s=s.replace("func reset_round() -> void:", "func reset_round() -> void:\n	if skate_entry != null: skate_entry.reset()")
				if not s.contains("skate_entry.build") or not s.contains("skate_entry.pickups") or not s.contains("skate_entry.reset"): s=""
			"match_3d":
				s=s.replace("	alive_karts.append(k)","	alive_karts.append(k)\n	if arena.skate_entry != null:\n		arena.skate_entry.enter(k,gate_idx,countdown_timer>0.0)")
		if s.is_empty() or original==s or (base=="lobby_3d" and s.count("res://assets/skate/preview.png")!=2):
			push_error("Unrecognized layout in "+path+". No files changed.")
			return
		files[path]=s+"\n# Skate Park integration\n"
	var backup := "user://skate_backup_"+str(int(Time.get_unix_time_from_system()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(backup))
	for path in files:
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(backup+"/"+path.get_file()))!=OK:
			push_error("Backup failed. No files changed.")
			return
	for path in files:
		var out := FileAccess.open(path,FileAccess.WRITE)
		if not out:
			push_error("Cannot write "+path+" Backup: "+backup)
			return
		out.store_string(files[path])
		out.close()
	print("Skate Park installed. Reload project. Backups: ",ProjectSettings.globalize_path(backup))

func _append(s: String, key: String, entry: String) -> String:
	var pos := s.find("const "+key+" ")
	if pos<0: return ""
	var end := s.find("\n]",pos)
	if end<0: return ""
	var left := s.left(end).strip_edges(false,true)
	return left+("" if left.ends_with(",") else ",")+"\n"+entry+s.substr(end)
