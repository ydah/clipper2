# frozen_string_literal: true

module Clipper2
  module Earcut
    module Geometry
      private

      def triangle_area(first, second, third)
        ((second.y - first.y) * (third.x - second.x)) -
          ((second.x - first.x) * (third.y - second.y))
      end

      def same_point?(first, second)
        first.x == second.x && first.y == second.y
      end

      def point_in_triangle?(ax, ay, bx, by, cx, cy, px, py)
        ((cx - px) * (ay - py) >= (ax - px) * (cy - py)) &&
          ((ax - px) * (by - py) >= (bx - px) * (ay - py)) &&
          ((bx - px) * (cy - py) >= (cx - px) * (by - py))
      end

      def valid_diagonal?(first, second)
        return false if first.next.index == second.index || first.previous.index == second.index
        return false if intersects_polygon?(first, second)

        visible = locally_inside?(first, second) && locally_inside?(second, first) && middle_inside?(first, second)
        sectors_face_same_way = !triangle_area(first.previous, first, second.previous).zero? ||
          !triangle_area(first, second.previous, second).zero?
        return true if visible && sectors_face_same_way

        same_point?(first, second) && triangle_area(first.previous, first, first.next).positive? &&
          triangle_area(second.previous, second, second.next).positive?
      end

      def intersects?(first_start, first_end, second_start, second_end)
        first_orientation = sign(triangle_area(first_start, first_end, second_start))
        second_orientation = sign(triangle_area(first_start, first_end, second_end))
        third_orientation = sign(triangle_area(second_start, second_end, first_start))
        fourth_orientation = sign(triangle_area(second_start, second_end, first_end))
        return true if first_orientation != second_orientation && third_orientation != fourth_orientation
        return true if first_orientation.zero? && on_segment?(first_start, second_start, first_end)
        return true if second_orientation.zero? && on_segment?(first_start, second_end, first_end)
        return true if third_orientation.zero? && on_segment?(second_start, first_start, second_end)

        fourth_orientation.zero? && on_segment?(second_start, first_end, second_end)
      end

      def on_segment?(start_point, point, end_point)
        point.x.between?(*[start_point.x, end_point.x].minmax) &&
          point.y.between?(*[start_point.y, end_point.y].minmax)
      end

      def sign(number)
        number <=> 0
      end

      def intersects_polygon?(first, second)
        point = first
        loop do
          unrelated_edge = point.index != first.index && point.next.index != first.index &&
            point.index != second.index && point.next.index != second.index
          return true if unrelated_edge && intersects?(point, point.next, first, second)

          point = point.next
          break if point.equal?(first)
        end
        false
      end

      def locally_inside?(first, second)
        if triangle_area(first.previous, first, first.next).negative?
          triangle_area(first, second, first.next) >= 0 && triangle_area(first, first.previous, second) >= 0
        else
          triangle_area(first, second, first.previous).negative? || triangle_area(first, first.next, second).negative?
        end
      end

      def middle_inside?(first, second)
        point = first
        inside = false
        middle_x = (first.x + second.x).fdiv(2)
        middle_y = (first.y + second.y).fdiv(2)
        loop do
          crosses = (point.y > middle_y) != (point.next.y > middle_y) && point.next.y != point.y
          edge_x = ((point.next.x - point.x) * (middle_y - point.y)).fdiv(point.next.y - point.y) + point.x if crosses
          inside = !inside if crosses && middle_x < edge_x
          point = point.next
          break if point.equal?(first)
        end
        inside
      end

      def sector_contains_sector?(outer, inner)
        triangle_area(outer.previous, outer, inner.previous).negative? &&
          triangle_area(inner.next, outer, outer.next).negative?
      end
    end
  end
end
