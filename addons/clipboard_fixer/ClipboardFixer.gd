@tool
class_name ClipboardFixer
extends Node

## clipboard retry count
@export var clipboard_retry: int = 15

# 이 노드가 씬 트리에 추가될 때 호출되는 초기화 함수임.
func _ready() -> void:
    var parent = get_parent()
    # 부모가 'Control' 타입이 아니면 에러 출력 후 종료함.
    if not parent is Control:
        # 에디터에서 실행 중일 때만 에러를 표시함.
        if Engine.is_editor_hint():
            push_error("ClipboardFixer는 반드시 Control 노드의 자식이어야 함.")
        return
    
    # 'gui_input' 시그널에 처리 함수를 중복 없이 연결함.
    # 플랫폼과 무관하게 일단 연결하고, 실제 처리는 이벤트 핸들러에서 결정함.
    if not parent.is_connected("gui_input", _on_parent_gui_input):
        parent.connect("gui_input", _on_parent_gui_input)

# 부모 컨트롤에서 GUI 입력 이벤트 발생 시 호출됨.
func _on_parent_gui_input(event: InputEvent) -> void:
    # '붙여넣기' 액션이 아니면 무시함.
    if not event.is_action_pressed("ui_paste"):
        return

    # 중요: Godot의 기본 붙여넣기 동작을 막기 위해 이벤트를 즉시 '처리됨'으로 표시함.
    get_parent().accept_event()

    # 실제 클립보드 처리는 비동기 문제를 해결하기 위해 별도 함수에서 지연 수행함.
    _paste_with_delay()


# 웹 브라우저의 비동기 클립보드 API 타이밍 문제를 해결하기 위한 함수임.
func _paste_with_delay() -> void:
    # 웹 플랫폼에서만 필요한 기능이므로, 다른 환경에서는 즉시 종료함.
    if not OS.has_feature("web"):
        return

    # --- 비동기 클립보드 폴링(Polling) 로직 ---
    # 첫 붙여넣기 시 브라우저의 데이터 준비 시간을 벌기 위해, 클립보드에 내용이 생길 때까지 반복 확인.
    var has_clipboard = false
    var attempts = clipboard_retry # 최대 시도 횟수 (무한 루프 방지)
    while not has_clipboard and attempts > 0:
        has_clipboard = DisplayServer.clipboard_has()
        if not has_clipboard:
            attempts -= 1
            # 한 프레임만 대기 후 다시 시도함.
            await get_tree().process_frame
    
    # 시간 내에 클립보드를 가져오지 못했다면 실행 중단.
    if not has_clipboard:
        return

    var parent = get_parent()
    var clipboard_text: String = DisplayServer.clipboard_get()
    
    # --- 인코딩 변환 로직 ---
    # 깨진 문자열(Latin-1)을 원래의 바이트로 되돌림.
    var bytes = PackedByteArray()
    for i in range(clipboard_text.length()):
        # 각 문자의 유니코드 숫자 값이 원래 바이트 값과 동일함.
        bytes.append(clipboard_text.unicode_at(i))
    
    # 바이트 배열을 올바른 UTF-8 문자열로 재해석함.
    var corrected_text: String = bytes.get_string_from_utf8()

    # 변환 결과가 비어있다면(예: 영문 텍스트), 원본을 그대로 사용함.
    if corrected_text.is_empty() and not clipboard_text.is_empty():
        corrected_text = clipboard_text
    
    # --- 컨트롤 타입별 텍스트 삽입 로직 ---
    if parent is LineEdit:
        var line_edit: LineEdit = parent
        
        # 웹에서 LineEdit 내장 함수의 불안정성 때문에, text 프로퍼티를 직접 조작하는 방식을 사용함.
        var current_text: String = line_edit.text
        var caret_pos: int = line_edit.caret_column

        # 선택 영역이 있다면 먼저 삭제함.
        if line_edit.has_selection():
            var selection_start = line_edit.get_selection_from_column()
            var selection_end = line_edit.get_selection_to_column()
            current_text = current_text.erase(selection_start, selection_end - selection_start)
            caret_pos = selection_start # 캐럿 위치 재설정

        # 캐럿 위치에 텍스트를 수동으로 삽입함.
        var new_text = current_text.insert(caret_pos, corrected_text)
        line_edit.text = new_text
        
        # 캐럿 위치를 삽입된 텍스트 끝으로 이동시킴.
        line_edit.caret_column = caret_pos + corrected_text.length()

    elif parent is TextEdit:
        var text_edit: TextEdit = parent
        # TextEdit의 내장 함수는 비교적 안정적이므로 그대로 사용함.
        if text_edit.has_selection():
            text_edit.delete_selection()
        text_edit.insert_text_at_caret(corrected_text)
