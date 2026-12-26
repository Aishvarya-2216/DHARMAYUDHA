import unreal
import os

screenshot_dir = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Screenshots/VisualUpgrade"
os.makedirs(screenshot_dir, exist_ok=True)

# Open the Lanka map
level_subsystem = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
level_subsystem.load_level("/Game/Lanka/Lanka")
print("Level loaded")

# Set camera to view the arena
camera_location = unreal.Vector(0, -500, 200)
camera_rotation = unreal.Rotator(0, 90, 0)
unreal.EditorLevelLibrary.set_level_viewport_camera_info(camera_location, camera_rotation)
print("Camera set to arena view")

# Wait a moment for render
import time
time.sleep(2)

print("Ready for screenshot")