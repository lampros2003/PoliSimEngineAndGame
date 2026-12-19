extends RefCounted
## Stage S45: the Licences sheet, from Menu → Credits. It shows THIRD-PARTY-NOTICES.md (shipped
## beside the game, or inside the web build) and Godot's own notices, as Godot gives them:
## its licence, the copyright of each of its parts, and the text of each licence they use.
## docs/LICENCES.md says why each is needed.

const NOTICES := "THIRD-PARTY-NOTICES.md"


## The sheet's text in parts (one RichTextLabel each, so no one label lays out the whole of it):
## the notices file, then Godot's licence, its parts and their licence texts.
static func parts(notices_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if FileAccess.file_exists(notices_path):
		out.append_array(_sections(FileAccess.get_file_as_string(notices_path)))
	else:
		out.append("[b]Third-party notices[/b]\n%s is missing from this build." % NOTICES)
	out.append("[b]Godot Engine[/b]\n" + _plain(Engine.get_license_text()))
	var lines := PackedStringArray(["[b]Godot Engine: its parts[/b]"])
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("")
		lines.append("[b]%s[/b]" % _plain(str(component.get("name", ""))))
		for part: Dictionary in component.get("parts", []):
			for holder in part.get("copyright", []):
				lines.append("© " + _plain(str(holder)))
			lines.append("Licence: " + _plain(str(part.get("license", ""))))
	out.append("\n".join(lines))
	var texts := Engine.get_license_info()
	for name in texts:
		out.append("[b]%s[/b]\n%s" % [_plain(str(name)), _plain(str(texts[name]))])
	return out


## Markdown as the sheet shows it: a heading in bold, code fences and backticks dropped, the
## lines of a paragraph joined (the label wraps them), and a part for each heading of the second
## level. The lines of a licence text in a code fence are kept as they are.
static func _sections(markdown: String) -> PackedStringArray:
	var out := PackedStringArray()
	var lines := PackedStringArray()
	var fenced := false
	var joining := false  # the last line was prose that the next may continue
	for line in markdown.split("\n"):
		if line.begins_with("```"):
			fenced = not fenced
			joining = false
			continue
		if line.begins_with("## ") and not lines.is_empty():
			out.append("\n".join(lines).strip_edges())
			lines = PackedStringArray()
		var prose := not fenced and line.strip_edges() != "" and not line.begins_with("#") and not line.begins_with("|")
		if line.begins_with("#"):
			lines.append("[b]%s[/b]" % _plain(line.lstrip("# ")))
		elif joining and prose and not line.begins_with("- "):
			lines[lines.size() - 1] += " " + _plain(line.strip_edges().replace("`", ""))
		else:
			lines.append(_plain(line.replace("`", "")))
		joining = prose
	if not lines.is_empty():
		out.append("\n".join(lines).strip_edges())
	return out


## Text with its square brackets kept as text (bbcode would read them as tags).
static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")
