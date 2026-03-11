# Sample Blender addon script - use for testing bpy autocomplete.
# Run inside Blender: Scripting workspace > Run Script, or install as addon.
# Blender executable: /Applications/Blender.app

bl_info = {
    "name": "Sample Dev Addon",
    "author": "Dev",
    "version": (1, 0),
    "blender": (5, 2, 0),
    "location": "View3D > Sidebar",
    "description": "Sample addon for testing bpy autocomplete",
    "category": "Development",
}

import bpy
from bpy.types import Operator, Panel
from bpy.props import FloatProperty


class SAMPLE_OT_hello(Operator):
    bl_idname = "sample.hello"
    bl_label = "Say Hello"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        self.report({"INFO"}, "Hello from DevBlender")
        return {"FINISHED"}


class SAMPLE_PT_panel(Panel):
    bl_label = "Dev Sample"
    bl_idname = "SAMPLE_PT_panel"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "Dev"

    def draw(self, context):
        layout = self.layout
        layout.operator("sample.hello", text="Hello")


classes = (SAMPLE_OT_hello, SAMPLE_PT_panel)


def register():
    for c in classes:
        bpy.utils.register_class(c)


def unregister():
    for c in reversed(classes):
        bpy.utils.unregister_class(c)


if __name__ == "__main__":
    register()
