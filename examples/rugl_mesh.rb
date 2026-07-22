# frozen_string_literal: true

require "clipper2"
require "rugl"

polygon = Clipper2::Path[[-0.8, -0.7], [0.8, -0.7], [0.35, 0.0], [0.8, 0.7], [-0.8, 0.7]]
mesh = Clipper2.triangulate(polygon)

rugl = Rugl.create(width: 800, height: 600, title: "Clipper2 packed mesh")
positions = rugl.buffer(data: mesh.vertices, type: :float)
elements = rugl.elements(data: mesh.indices.unpack("L<*"), type: :uint32, primitive: :triangles)

draw = rugl.command(
  vert: <<~GLSL,
    #version 410 core
    layout(location = 0) in vec2 position;
    void main() { gl_Position = vec4(position, 0.0, 1.0); }
  GLSL
  frag: <<~GLSL,
    #version 410 core
    out vec4 color;
    void main() { color = vec4(0.15, 0.7, 0.55, 1.0); }
  GLSL
  attributes: { position: positions },
  elements: elements
)

rugl.frame do
  rugl.clear(color: [0.03, 0.04, 0.08, 1.0])
  draw.call
end

rugl.destroy
