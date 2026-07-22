# frozen_string_literal: true

module Clipper2
  module Earcut
    module Ring
      private

      def linked_list(start_index, end_index, clockwise)
        last = nil
        indices = (start_index...end_index).to_a
        indices.reverse! unless clockwise == (signed_area(start_index, end_index).positive?)
        indices.each do |index|
          coordinate_index = index * 2
          last = insert_node(index, @data[coordinate_index], @data[coordinate_index + 1], last)
        end

        if last && same_point?(last, last.next)
          following = last.next
          remove_node(last)
          last = following
        end
        last
      end

      def filter_points(start, finish = start)
        return start unless start

        point = start
        loop do
          again = false
          if !point.steiner && (same_point?(point, point.next) || triangle_area(point.previous, point, point.next).zero?)
            remove_node(point)
            point = finish = point.previous
            break if point.equal?(point.next)

            again = true
          else
            point = point.next
          end
          break unless again || !point.equal?(finish)
        end
        finish
      end

      def split_polygon(first, second)
        first_copy = Node.new(first.index, first.x, first.y)
        second_copy = Node.new(second.index, second.x, second.y)
        first_next = first.next
        second_previous = second.previous

        first.next = second
        second.previous = first
        first_copy.next = first_next
        first_next.previous = first_copy
        second_copy.next = first_copy
        first_copy.previous = second_copy
        second_previous.next = second_copy
        second_copy.previous = second_previous
        second_copy
      end

      def insert_node(index, x, y, last)
        point = Node.new(index, x, y)
        if last
          point.next = last.next
          point.previous = last
          last.next.previous = point
          last.next = point
        else
          point.previous = point
          point.next = point
        end
        point
      end

      def remove_node(point)
        point.next.previous = point.previous
        point.previous.next = point.next
      end

      def signed_area(start_index, end_index)
        sum = 0
        previous_index = end_index - 1
        (start_index...end_index).each do |index|
          previous = previous_index * 2
          current = index * 2
          sum += (@data[previous] - @data[current]) * (@data[current + 1] + @data[previous + 1])
          previous_index = index
        end
        sum
      end
    end
  end
end
