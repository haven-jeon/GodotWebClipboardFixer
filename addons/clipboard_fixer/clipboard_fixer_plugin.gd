@tool
extends EditorPlugin

# [수정] .tscn 대신 .gd 스크립트 파일을 미리 불러옵니다.
const CUSTOM_NODE_SCRIPT = preload("res://addons/clipboard_fixer/ClipboardFixer.gd")
const CUSTOM_NODE_ICON = preload("res://icon.svg") # 기본 Godot 아이콘 사용

func _enter_tree():
    # 세 번째 인자로 스크립트를 전달하여 커스텀 노드를 등록합니다.
    add_custom_type("ClipboardFixer", "Node", CUSTOM_NODE_SCRIPT, CUSTOM_NODE_ICON)

func _exit_tree():
    # 플러그인이 비활성화될 때 등록된 커스텀 노드를 제거합니다.
    remove_custom_type("ClipboardFixer")
