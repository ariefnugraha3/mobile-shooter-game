@tool
extends EditorPlugin

var _export_plugin: OneBoxxNotifyExportPlugin


func _enter_tree() -> void:
	_export_plugin = OneBoxxNotifyExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class OneBoxxNotifyExportPlugin extends EditorExportPlugin:
	const PLUGIN_NAME := "OneBoxxNotify"

	func _get_name() -> String:
		return PLUGIN_NAME

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["oneboxx_notify/bin/OneBoxxNotify.aar"])
