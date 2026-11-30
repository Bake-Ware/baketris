#!/bin/sh
# One material file for each shader: Godot's shader baker compiles the shaders it finds in
# materials, and the game makes its own materials in code.
cd "$(dirname "$0")/.." || exit 1
rm -f view/baked/*.tres
for f in view/shaders/*.gdshader; do
    n=$(basename "$f" .gdshader)
    case $n in art_*) continue ;; esac
    printf '[gd_resource type="ShaderMaterial" load_steps=2 format=3]\n\n[ext_resource type="Shader" path="res://%s" id="1"]\n\n[resource]\nshader = ExtResource("1")\n' "$f" > "view/baked/$n.tres"
done
ls view/baked/*.tres | wc -l
