# frozen_string_literal: true

module Clipper2
  module PathSimplifier
    module_function

    def call(path, epsilon)
      threshold = Float(epsilon)
      raise ArgumentError, "epsilon must be non-negative and finite" unless threshold.finite? && threshold >= 0
      return path if path.size <= 3

      quantized_threshold = (threshold * path.scale).round
      points = path.send(:quantized_coords).each_slice(2).to_a
      remove_redundant_points(points, quantized_threshold**2)
      Path.from_coords(points.flatten, scale: path.scale)
    rescue TypeError, ArgumentError => error
      raise error if error.message.start_with?("epsilon")

      raise ArgumentError, "epsilon must be non-negative and finite"
    end

    def remove_redundant_points(points, threshold_squared)
      loop do
        removable = points.each_index.find do |index|
          previous = points[(index - 1) % points.length]
          current = points[index]
          following = points[(index + 1) % points.length]
          point_segment_distance_within?(current, previous, following, threshold_squared)
        end
        break unless removable && points.length > 3

        points.delete_at(removable)
      end
    end
    private_class_method :remove_redundant_points

    def point_segment_distance_within?(point, start_point, end_point, threshold_squared)
      segment_x = end_point[0] - start_point[0]
      segment_y = end_point[1] - start_point[1]
      point_x = point[0] - start_point[0]
      point_y = point[1] - start_point[1]
      segment_squared = (segment_x * segment_x) + (segment_y * segment_y)
      return squared_distance(point, start_point) <= threshold_squared if segment_squared.zero?

      projection = (point_x * segment_x) + (point_y * segment_y)
      return squared_distance(point, start_point) <= threshold_squared if projection <= 0
      return squared_distance(point, end_point) <= threshold_squared if projection >= segment_squared

      cross = (point_x * segment_y) - (point_y * segment_x)
      (cross * cross) <= threshold_squared * segment_squared
    end
    private_class_method :point_segment_distance_within?

    def squared_distance(first, second)
      x = first[0] - second[0]
      y = first[1] - second[1]
      (x * x) + (y * y)
    end
    private_class_method :squared_distance
  end
end
