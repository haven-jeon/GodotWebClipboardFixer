# Godot Web Clipboard Fixer

This plugin fixes an issue where non-ASCII text (e.g., Korean, Japanese, Chinese, Cyrillic) becomes garbled when pasted into `LineEdit` or `TextEdit` nodes in Godot 4.x projects exported for the Web (HTML5).

## The Problem

When you paste text like "안녕하세요" (Hello) into an input field in a Godot app running in a web browser, it might appear as garbled characters.

### Demonstration

You can see a live demonstration of this issue in the following video:

[![Godot Web Clipboard Issue](https://img.youtube.com/vi/ZKrE80tt8hY/0.jpg)](https://www.youtube.com/watch?v=ZKrE80tt8hY)

The garbled text looks something like this:
```
ìëíì¸ì
```

## The Cause

This issue stems from a combination of two technical challenges:

1.  **Character Encoding Mismatch**: The core problem is that UTF-8 encoded text from the clipboard is misinterpreted as Latin-1 (ISO-8859-1) by the Godot engine when running on the web platform.
2.  **Asynchronous API Timing**: Modern web browsers handle clipboard access asynchronously for security reasons. This can create a race condition where Godot requests clipboard data before the browser has finished preparing it, causing the first paste attempt to fail or return an empty string.

## Key Features

This plugin addresses the issues above with the following features:

*   **Automatic Encoding Correction**: Automatically converts the garbled Latin-1 string back to the correct UTF-8 text.
*   **Asynchronous Paste Handling**: Implements a polling mechanism that waits for the clipboard data to be ready, preventing the first-paste-fails issue.
*   **Broad Compatibility**: Supports both `LineEdit` and `TextEdit` nodes.
*   **Platform-Specific**: The fix is designed to run only on the web platform (`OS.has_feature("web")`), so it has no impact on desktop or mobile builds.

## Installation

1.  Copy the entire `addons/clipboard_fixer` folder from this repository into the `addons` folder of your Godot project.
2.  In the Godot editor, navigate to **Project → Project Settings → Plugins**.
3.  Find `Web Clipboard Fixer` in the list and check the **Enable** box on the right.

## How to Use

Once the plugin is enabled, a new custom node named `ClipboardFixer` will be available.

1.  In your scene, select the `LineEdit` or `TextEdit` node where you want to fix the paste issue.
2.  Add a `ClipboardFixer` node as a child to it. (You can find it by searching for `ClipboardFixer` in the "Add Node" dialog).

That's it! When you run your project on the web, the paste functionality in that input field will now work correctly.

## License

This plugin is distributed under the [MIT License](LICENSE). Feel free to use, modify, and distribute it as you like.
