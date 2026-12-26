import unreal
import os

# Ensure screenshot directory exists
screenshot_dir = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Screenshots/VisualUpgrade"
os.makedirs(screenshot_dir, exist_ok=True)

# Open the Lanka map
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
level_subsystem.load_level("/Game/Lanka/Lanka")
print("Level loaded")

# Use console command for high-res screenshot
unreal.EditorLevelLibrary.execute_console_command("HighResShot 1920x1080")
print("Screenshot command sent")

# Log completion
unreal.log("Visual upgrade screenshot captured")