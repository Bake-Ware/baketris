extends SceneTree
## Makes the browser build's packs (web/packs.gd): each theme's ten sounds, and each song in each
## style (its four stems), each its own .pck named by what is in it; and the index the core carries
## (res://web/packs.json), with the patterns the core's export leaves out.
##   godot --headless --path . -s tools/make_packs.gd -- OUTDIR
## The core keeps the first theme's sounds and the first song in its style: a first game needs
## nothing more.

const CORE_THEME := 0
const CORE_SONG := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("make_packs: OUTDIR wanted")
		quit(2)
		return
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var packs := {}
	var excludes := []
	var bad := 0
	for t in Themes.COUNT:
		if t == CORE_THEME:
			continue
		var files := []
		for n: String in AudioDirector.SFX:
			files.append(AudioDirector.sfx_path(t, n))
		excludes.append("assets/sfx/t%d_*" % t)
		bad += _pack(out, Packs.theme_pack(t), files, packs)
	for st in Songs.STYLES.size():
		for s in Songs.count():
			if st == CORE_THEME and s == CORE_SONG:
				continue
			var files := []
			for k in Songs.STEMS.size():
				files.append(Songs.path(s, st, k))
			excludes.append("assets/music/%s/%s_*" % [Songs.STYLES[st], Songs.file(s)])
			bad += _pack(out, Packs.music_pack(s, st), files, packs)
	var f := FileAccess.open("res://web/packs.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"packs": packs}, "\t"))
	f.close()
	f = FileAccess.open(out.path_join("excludes.txt"), FileAccess.WRITE)
	f.store_string(",".join(excludes))
	f.close()
	var total := 0
	for n: String in packs:
		total += int(packs[n].size)
	print("make_packs: %d packs, %.1f MB, %d missing files" % [packs.size(), total / 1048576.0, bad])
	quit(1 if bad else 0)


## A pack of these resources: each one's .import (where it is remapped to) and the imported file.
func _pack(out: String, name: String, files: Array, packs: Dictionary) -> int:
	var tmp := out.path_join(name + ".tmp")
	var p := PCKPacker.new()
	p.pck_start(tmp)
	var bad := 0
	for res: String in files:
		var imp := res + ".import"
		var cfg := ConfigFile.new()
		if cfg.load(imp) != OK or not cfg.has_section_key("remap", "path"):
			printerr("make_packs: no import for ", res)
			bad += 1
			continue
		var dest: String = cfg.get_value("remap", "path")
		p.add_file(imp, ProjectSettings.globalize_path(imp))
		p.add_file(dest, ProjectSettings.globalize_path(dest))
	p.flush()
	var h := FileAccess.get_sha256(tmp).substr(0, 10)
	var file := "%s.%s.pck" % [name, h]
	DirAccess.rename_absolute(tmp, out.path_join(file))
	packs[name] = {"file": file, "size": FileAccess.get_file_as_bytes(out.path_join(file)).size()}
	return bad
