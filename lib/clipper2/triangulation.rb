# frozen_string_literal: true

module Clipper2
  class Triangulation
    attr_reader :indices, :vertices, :index_count, :vertex_count

    def initialize(indices, vertices)
      if indices.any? { |index| !index.between?(0, (2**32) - 1) }
        raise RangeError, "triangulation index exceeds the u32 range"
      end

      @indices = indices.pack("L<*").freeze
      @vertices = vertices.pack("e*").freeze
      @index_count = indices.length
      @vertex_count = vertices.length / 2
      freeze
    end

    def to_ary
      [indices, vertices]
    end
    alias to_a to_ary

    def empty?
      index_count.zero?
    end
  end

  module Triangulator
    module_function

    def call(value)
      paths = Paths.coerce(value)
      rings = paths.reject(&:empty?)
      invalid = rings.find { |path| path.size < 3 }
      raise TriangulationError, "every non-empty path must contain at least three vertices" if invalid
      return Triangulation.new([], []) if rings.empty?

      groups = group_rings(rings)
      all_indices = []
      all_vertices = []
      groups.each do |outer, holes|
        group_rings = [outer, *holes]
        vertices = group_rings.flat_map { |ring| ring.to_a.flatten }
        hole_indices = []
        vertex_cursor = outer.size
        holes.each do |hole|
          hole_indices << vertex_cursor
          vertex_cursor += hole.size
        end

        indices = Earcut.call(vertices, hole_indices)
        orient_counter_clockwise!(indices, vertices)
        vertex_offset = all_vertices.length / 2
        all_indices.concat(indices.map { |index| index + vertex_offset })
        all_vertices.concat(vertices)
      end
      Triangulation.new(all_indices, all_vertices)
    end

    def group_rings(rings)
      groups = rings.select { |ring| ring.orientation == :ccw }.map { |outer| [outer, []] }
      holes = rings.select { |ring| ring.orientation == :cw }

      holes.each do |hole|
        containing = groups.select { |outer, _| outer.contains?(hole.first) }
        if containing.empty?
          groups << [hole, []]
        else
          containing.min_by { |outer, _| outer.area.abs }.last << hole
        end
      end
      groups
    end
    private_class_method :group_rings

    def orient_counter_clockwise!(indices, vertices)
      indices.each_slice(3).with_index do |(first, second, third), triangle_index|
        cross = triangle_cross(vertices, first, second, third)
        next if cross.positive?
        raise TriangulationError, "earcut produced a degenerate triangle" if cross.zero?

        offset = triangle_index * 3
        indices[offset + 1], indices[offset + 2] = indices[offset + 2], indices[offset + 1]
      end
    end
    private_class_method :orient_counter_clockwise!

    def triangle_cross(vertices, first, second, third)
      ax, ay = vertices[first * 2, 2]
      bx, by = vertices[second * 2, 2]
      cx, cy = vertices[third * 2, 2]
      ((bx - ax) * (cy - ay)) - ((by - ay) * (cx - ax))
    end
    private_class_method :triangle_cross
  end

  class << self
    def triangulate(paths)
      Triangulator.call(paths)
    end
  end
end
