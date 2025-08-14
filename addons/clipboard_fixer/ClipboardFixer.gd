@tool
class_name ClipboardFixer
extends Node

## 클립보드 재시도 횟수
@export var clipboard_retry: int = 15

# 이 노드가 씬 트리에 추가될 때 호출되는 초기화 함수임.
func _ready() -> void:
    var parent = get_parent()
    # 부모가 'Control' 타입이 아니면 에러 출력 후 종료함.
    if not parent is Control:
        # [수정] 에디터에서 실행 중이고, '동시에' 웹 빌드가 아닐 때만 에러를 표시함.
        if Engine.is_editor_hint() and not OS.has_feature("web"):
            push_error("ClipboardFixer는 반드시 Control 노드의 자식이어야 함.")
        return
    
    # 'gui_input' 시그널에 처리 함수를 중복 없이 연결함.
    if not parent.is_connected("gui_input", _on_parent_gui_input):
        parent.connect("gui_input", _on_parent_gui_input)

    # [수정] 부모 컨트롤이 포커스를 얻었을 때 클립보드를 미리 읽어오도록 시그널을 연결함.
    # 이렇게 하면 사용자가 이 입력 필드를 클릭하는 순간, Godot의 내부 클립보드 버퍼가 갱신됨.
    if not parent.is_connected("focus_entered", _on_parent_focus_in):
        parent.connect("focus_entered", _on_parent_focus_in)

# [수정] 부모 컨트롤 포커스 핸들러
func _on_parent_focus_in() -> void:
    # 웹에서만 동작함.
    if not OS.has_feature("web"):
        return
    # 클립보드를 한 번 읽어주는 것만으로도, 브라우저가 OS 클립보드를 가져와
    # Godot의 내부 버퍼를 갱신하도록 유도할 수 있음.
    var _dummy = DisplayServer.clipboard_get()


# 부모 컨트롤에서 GUI 입력 이벤트 발생 시 호출됨.
func _on_parent_gui_input(event: InputEvent) -> void:
    # [수정] 이 플러그인의 모든 기능은 웹 플랫폼에서만 동작해야 함.
    # 웹이 아니라면, 아무것도 하지 않고 즉시 종료하여 Godot의 기본 동작을 방해하지 않도록 함.
    if not OS.has_feature("web"):
        return

    # --- 웹 플랫폼 전용 로직 시작 ---

    # 복사(ui_copy) 이벤트 처리
    if event.is_action_pressed("ui_copy"):
        var parent = get_parent()
        var selected_text = ""
        if parent is LineEdit:
            selected_text = parent.get_selected_text()
        elif parent is TextEdit:
            selected_text = parent.get_selected_text()

        if not selected_text.is_empty():
            DisplayServer.clipboard_set(selected_text)
            get_parent().accept_event()
        return

    # 붙여넣기(ui_paste) 이벤트 처리
    if event.is_action_pressed("ui_paste"):
        get_parent().accept_event()
        _paste_with_delay()


# 웹 브라우저의 비동기 클립보드 API로 인해 발생하는 타이밍 문제를 해결하기 위한 함수임.
func _paste_with_delay() -> void:
    # 이 기능은 웹 플랫폼에서만 필요하므로, 다른 환경에서는 즉시 종료함.
    if not OS.has_feature("web"):
        return

    # [수정] 고정된 시간 지연은 _on_window_focus_in 핸들러가 역할을 대체하므로 제거함.

    # 클립보드에 '비어있지 않은' 내용이 채워질 때까지 최대 15프레임 동안 반복 확인.
    var clipboard_text = ""
    var attempts = clipboard_retry 
    while clipboard_text.is_empty() and attempts > 0:
        if DisplayServer.clipboard_has():
            clipboard_text = DisplayServer.clipboard_get()
        
        if clipboard_text.is_empty():
            attempts -= 1
            await get_tree().process_frame
    
    if clipboard_text.is_empty():
        return

    var parent = get_parent()
    
    # --- 인코딩 변환 필요 여부 판단 로직 ---
    var corrected_text: String
    var needs_correction = false
    
    if not clipboard_text.is_empty():
        var multi_byte_chars = 0
        for i in range(clipboard_text.length()):
            if clipboard_text.unicode_at(i) > 255:
                multi_byte_chars += 1
        
        if multi_byte_chars < clipboard_text.length() / 2:
            needs_correction = true

    if needs_correction:
        var bytes = PackedByteArray()
        for i in range(clipboard_text.length()):
            bytes.append(clipboard_text.unicode_at(i))
        
        corrected_text = bytes.get_string_from_utf8()
    else:
        corrected_text = clipboard_text
    
    # --- 컨트롤 타입별 텍스트 삽입 로직 ---
    if parent is LineEdit:
        var line_edit: LineEdit = parent
        var current_text: String = line_edit.text
        var caret_pos: int = line_edit.caret_column

        if line_edit.has_selection():
            var selection_start = line_edit.get_selection_from_column()
            var selection_end = line_edit.get_selection_to_column()
            current_text = current_text.erase(selection_start, selection_end - selection_start)
            caret_pos = selection_start

        var new_text = current_text.insert(caret_pos, corrected_text)
        line_edit.text = new_text
        line_edit.caret_column = caret_pos + corrected_text.length()

    elif parent is TextEdit:
        var text_edit: TextEdit = parent
        if text_edit.has_selection():
            text_edit.delete_selection()
        text_edit.insert_text_at_caret(corrected_text)
