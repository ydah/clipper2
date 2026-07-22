# frozen_string_literal: true

module Clipper2
  module Earcut
    class Engine
      include Geometry
      include Ring

      def initialize(data, hole_indices)
        @data = data
        @hole_indices = hole_indices
        @triangles = []
      end

      def call
        outer_end = @hole_indices.empty? ? @data.length / 2 : @hole_indices.first
        outer = linked_list(0, outer_end, true)
        return @triangles unless outer && !outer.next.equal?(outer.previous)

        outer = eliminate_holes(outer) unless @hole_indices.empty?
        earcut_linked(outer)
        @triangles
      end

      private

      def earcut_linked(ear, pass = 0)
        return unless ear

        stop = ear
        until ear.previous.equal?(ear.next)
          previous = ear.previous
          following = ear.next
          if ear?(ear)
            @triangles.concat([previous.index, ear.index, following.index])
            remove_node(ear)
            ear = following.next
            stop = following.next
            next
          end

          ear = following
          next unless ear.equal?(stop)

          if pass.zero?
            earcut_linked(filter_points(ear), 1)
          elsif pass == 1
            earcut_linked(cure_local_intersections(filter_points(ear)), 2)
          else
            split_earcut(ear)
          end
          break
        end
      end

      def ear?(ear)
        first = ear.previous
        third = ear.next
        return false if triangle_area(first, ear, third) >= 0

        min_x, max_x = [first.x, ear.x, third.x].minmax
        min_y, max_y = [first.y, ear.y, third.y].minmax
        point = third.next
        until point.equal?(first)
          inside_bounds = point.x.between?(min_x, max_x) && point.y.between?(min_y, max_y)
          if inside_bounds && point_in_triangle?(first.x, first.y, ear.x, ear.y, third.x, third.y, point.x, point.y) &&
              triangle_area(point.previous, point, point.next) >= 0
            return false
          end
          point = point.next
        end
        true
      end

      def cure_local_intersections(start)
        point = start
        loop do
          first = point.previous
          fourth = point.next.next
          if !same_point?(first, fourth) && intersects?(first, point, point.next, fourth) &&
              locally_inside?(first, fourth) && locally_inside?(fourth, first)
            @triangles.concat([first.index, point.index, fourth.index])
            remove_node(point)
            remove_node(point.next)
            point = start = fourth
          end
          point = point.next
          break if point.equal?(start)
        end
        filter_points(point)
      end

      def split_earcut(start)
        first = start
        loop do
          second = first.next.next
          until second.equal?(first.previous)
            if first.index != second.index && valid_diagonal?(first, second)
              other_half = split_polygon(first, second)
              first = filter_points(first, first.next)
              other_half = filter_points(other_half, other_half.next)
              earcut_linked(first)
              earcut_linked(other_half)
              return
            end
            second = second.next
          end
          first = first.next
          break if first.equal?(start)
        end
      end

      def eliminate_holes(outer)
        holes = @hole_indices.each_with_index.map do |start_index, index|
          end_index = @hole_indices[index + 1] || @data.length / 2
          list = linked_list(start_index, end_index, false)
          list.steiner = true if list.equal?(list.next)
          leftmost(list)
        end

        holes.sort_by!(&:x)
        holes.each { |hole| outer = eliminate_hole(hole, outer) }
        outer
      end

      def eliminate_hole(hole, outer)
        bridge = hole_bridge(hole, outer)
        return outer unless bridge

        reverse_bridge = split_polygon(bridge, hole)
        filter_points(reverse_bridge, reverse_bridge.next)
        filter_points(bridge, bridge.next)
      end

      def hole_bridge(hole, outer)
        point = outer
        intersection_x = -Float::INFINITY
        bridge = nil
        loop do
          if hole.y <= point.y && hole.y >= point.next.y && point.next.y != point.y
            x = point.x + ((hole.y - point.y) * (point.next.x - point.x)).fdiv(point.next.y - point.y)
            if x <= hole.x && x > intersection_x
              intersection_x = x
              bridge = point.x < point.next.x ? point : point.next
              return bridge if x == hole.x
            end
          end
          point = point.next
          break if point.equal?(outer)
        end
        return nil unless bridge

        bridge_x = bridge.x
        bridge_y = bridge.y
        best_tangent = Float::INFINITY
        start = bridge
        point = bridge
        loop do
          if hole.x >= point.x && point.x >= bridge_x && hole.x != point.x &&
              point_in_triangle?(hole.y < bridge_y ? hole.x : intersection_x, hole.y,
                                 bridge_x, bridge_y,
                                 hole.y < bridge_y ? intersection_x : hole.x, hole.y,
                                 point.x, point.y)
            tangent = (hole.y - point.y).abs.fdiv(hole.x - point.x)
            better_tangent = tangent < best_tangent ||
              (tangent == best_tangent && (point.x > bridge.x ||
               (point.x == bridge.x && sector_contains_sector?(bridge, point))))
            if locally_inside?(point, hole) && better_tangent
              bridge = point
              best_tangent = tangent
            end
          end
          point = point.next
          break if point.equal?(start)
        end
        bridge
      end

      def leftmost(start)
        point = start
        result = start
        loop do
          result = point if point.x < result.x || (point.x == result.x && point.y < result.y)
          point = point.next
          break if point.equal?(start)
        end
        result
      end
    end
  end
end
