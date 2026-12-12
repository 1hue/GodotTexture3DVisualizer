# SPDX-FileCopyrightText: 2026 1hue
# SPDX-License-Identifier: MIT

@tool
## Parse engine class reference XMLs in [code]res://demo/docs[/code]
class_name ClassDocs

const DOCS_PATH := "res://demo/docs/%s.xml"

static var descriptions_by_class: Dictionary[String, Dictionary] = {}
static var reference_regex := RegEx.create_from_string(
	"\\[(?:member|constant|method|enum|param|signal) ([^\\]]+)\\]"
)
static var class_regex := RegEx.create_from_string("\\[([A-Z]\\w*)\\]")


## Get member description as RichTextLabel BBCode, empty if undocumented
static func describe(doc_class: String, member: String) -> String:
	if not descriptions_by_class.has(doc_class):
		descriptions_by_class[doc_class] = load_descriptions(DOCS_PATH % doc_class)

	return descriptions_by_class[doc_class].get(member, "")


static func load_descriptions(path: String) -> Dictionary[String, String]:
	var descriptions: Dictionary[String, String] = {}
	var parser := XMLParser.new()
	var error: Error = parser.open(path)
	if error != OK:
		push_warning("Can't open %s: %s" % [path, error_string(error)])
		return descriptions

	while parser.read() == OK:
		if parser.get_node_type() != XMLParser.NODE_ELEMENT or parser.get_node_name() != "member":
			continue
		var member: String = parser.get_named_attribute_value("name")
		if parser.read() != OK or parser.get_node_type() != XMLParser.NODE_TEXT:
			continue
		var description: String = to_bbcode(parser.get_node_data())
		if description:
			descriptions[member] = description

	return descriptions


static func to_bbcode(description: String) -> String:
	var lines: PackedStringArray = []
	for line in description.strip_edges().split("\n"):
		lines.append(line.strip_edges())

	var text: String = "\n".join(lines).replace("[codeblock]", "[code]").replace("[/codeblock]", "[/code]")
	text = reference_regex.sub(text, "[code]$1[/code]", true)
	return class_regex.sub(text, "$1", true)
