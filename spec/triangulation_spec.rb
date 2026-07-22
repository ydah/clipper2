# frozen_string_literal: true

RSpec.describe Clipper2::Triangulation do
  it "triangulates a square into packed u32 indices and float32 vertices" do
    square = Clipper2::Path[[0, 0], [10, 0], [10, 10], [0, 10]]
    mesh = Clipper2.triangulate(square)
    indices, vertices = mesh

    expect(indices).to be_a(String)
    expect(vertices).to be_a(String)
    expect(mesh.index_count).to eq(6)
    expect(mesh.vertex_count).to eq(4)
    expect(indices.bytesize).to eq(6 * 4)
    expect(vertices.bytesize).to eq(4 * 2 * 4)
    expect(triangle_areas(mesh)).to all(be_positive)
    expect(triangle_areas(mesh).sum).to eq(100.0)
  end

  it "triangulates concave polygons without covering the notch" do
    concave = Clipper2::Path[[0, 0], [3, 0], [3, 1], [1, 1], [1, 3], [0, 3]]
    mesh = Clipper2.triangulate(concave)

    expect(mesh.index_count).to eq(12)
    expect(triangle_areas(mesh).sum).to eq(5.0)
  end

  it "uses clockwise rings as holes" do
    outer = Clipper2::Path[[0, 0], [10, 0], [10, 10], [0, 10]]
    hole = Clipper2::Path[[2, 2], [2, 8], [8, 8], [8, 2]]
    mesh = Clipper2.triangulate(Clipper2::Paths[outer, hole])

    expect(outer.orientation).to eq(:ccw)
    expect(hole.orientation).to eq(:cw)
    expect(mesh.index_count).to eq(24)
    expect(mesh.vertex_count).to eq(8)
    expect(triangle_areas(mesh)).to all(be_positive)
    expect(triangle_areas(mesh).sum).to eq(64.0)
  end

  it "combines independent outer rings into one packed mesh" do
    first = Clipper2::Path[[0, 0], [2, 0], [2, 2], [0, 2]]
    second = Clipper2::Path[[3, 0], [5, 0], [5, 2], [3, 2]]
    mesh = Clipper2.triangulate(Clipper2::Paths[first, second])

    expect(mesh.index_count).to eq(12)
    expect(mesh.vertex_count).to eq(8)
    expect(unpack_indices(mesh).max).to be < mesh.vertex_count
    expect(triangle_areas(mesh).sum).to eq(8.0)
  end

  it "bridges multiple holes into their containing outer ring" do
    outer = Clipper2::Path[[0, 0], [20, 0], [20, 20], [0, 20]]
    first_hole = Clipper2::Path[[2, 2], [2, 6], [6, 6], [6, 2]]
    second_hole = Clipper2::Path[[12, 12], [12, 18], [18, 18], [18, 12]]
    mesh = Clipper2.triangulate(Clipper2::Paths[second_hole, outer, first_hole])

    expect(mesh.index_count).to eq(42)
    expect(triangle_areas(mesh)).to all(be_positive)
    expect(triangle_areas(mesh).sum).to eq(348.0)
  end

  it "normalizes a standalone clockwise ring as an outer polygon" do
    clockwise = Clipper2::Path[[0, 0], [0, 2], [2, 2], [2, 0]]

    expect(triangle_areas(Clipper2.triangulate(clockwise)).sum).to eq(4.0)
  end

  it "returns an empty immutable mesh for empty input" do
    mesh = Clipper2.triangulate([])

    expect(mesh).to be_empty
    expect(mesh).to be_frozen
    expect(mesh.to_a).to eq(["", ""])
  end

  it "rejects non-empty rings with fewer than three vertices" do
    expect { Clipper2.triangulate(Clipper2::Path[[0, 0], [1, 1]]) }
      .to raise_error(Clipper2::TriangulationError)
  end

  def unpack_indices(mesh)
    mesh.indices.unpack("L<*")
  end

  def unpack_vertices(mesh)
    mesh.vertices.unpack("e*")
  end

  def triangle_areas(mesh)
    vertices = unpack_vertices(mesh)
    unpack_indices(mesh).each_slice(3).map do |first, second, third|
      ax, ay = vertices[first * 2, 2]
      bx, by = vertices[second * 2, 2]
      cx, cy = vertices[third * 2, 2]
      (((bx - ax) * (cy - ay)) - ((by - ay) * (cx - ax))) / 2.0
    end
  end
end
