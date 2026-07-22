# frozen_string_literal: true

module Clipper2
  class Path
    include Enumerable

    class << self
      def [](*points, scale: Clipper2.default_scale)
        points = points.first if points.length == 1 && point_collection?(points.first)
        new(points, scale: scale)
      end

      def from_coords(coords, scale:)
        new(nil, scale: scale, coords: coords)
      end

      def point?(value)
        value.respond_to?(:size) && value.respond_to?(:[]) && value.size == 2 &&
          value[0].is_a?(Numeric) && value[1].is_a?(Numeric)
      end

      def point_collection?(value)
        value.is_a?(Array) && (value.empty? || value.all? { |point| point?(point) })
      end
    end

    attr_reader :scale

    def initialize(points = nil, scale: Clipper2.default_scale, coords: nil)
      @scale = Quantizer.validate_scale(scale)
      @coords = coords ? validate_coords(coords) : quantize_points(points || [])
      @coords.freeze
      freeze
    end

    def each
      return enum_for(__method__) unless block_given?

      @coords.each_slice(2) do |x, y|
        yield [Quantizer.dequantize(x, scale), Quantizer.dequantize(y, scale)]
      end
      self
    end

    def [](index)
      x = @coords.fetch(index * 2)
      y = @coords.fetch((index * 2) + 1)
      [Quantizer.dequantize(x, scale), Quantizer.dequantize(y, scale)]
    end

    def size
      @coords.length / 2
    end
    alias length size

    def empty?
      @coords.empty?
    end

    def area
      return 0.0 if size < 3

      twice_area = 0
      each_quantized_edge do |x1, y1, x2, y2|
        twice_area += (x1 * y2) - (x2 * y1)
      end
      twice_area.fdiv(2 * scale * scale)
    end

    def orientation
      area.negative? ? :cw : :ccw
    end

    def reverse
      reversed = @coords.each_slice(2).to_a.reverse.flatten
      self.class.from_coords(reversed, scale: scale)
    end

    def bounds
      return nil if empty?

      xs = @coords.each_slice(2).map(&:first)
      ys = @coords.each_slice(2).map(&:last)
      [xs.min, ys.min, xs.max, ys.max].map { |value| Quantizer.dequantize(value, scale) }
    end

    def contains?(point)
      return false if size < 3

      px, py = Quantizer.quantize_point(point, scale)
      inside = false

      each_quantized_edge do |x1, y1, x2, y2|
        return true if point_on_segment?(px, py, x1, y1, x2, y2)
        next if (y1 > py) == (y2 > py)

        lhs = (x2 - x1) * (py - y1)
        rhs = (px - x1) * (y2 - y1)
        inside = !inside if y2 > y1 ? lhs > rhs : lhs < rhs
      end

      inside
    end

    def to_packed
      to_a.flatten.pack("e*")
    end

    def simplify(epsilon)
      PathSimplifier.call(self, epsilon)
    end

    def ==(other)
      other.is_a?(self.class) && scale == other.scale && @coords == other.quantized_coords
    end
    alias eql? ==

    def hash
      [self.class, scale, @coords].hash
    end

    def inspect
      "#<#{self.class.name} scale=#{scale.inspect} points=#{to_a.inspect}>"
    end

    protected

    def quantized_coords
      @coords
    end

    private

    def quantize_points(points)
      unless points.respond_to?(:each)
        raise ArgumentError, "points must be an enumerable of [x, y] pairs"
      end

      points.flat_map { |point| Quantizer.quantize_point(point, scale) }
    end

    def validate_coords(coords)
      values = Array(coords)
      raise ArgumentError, "quantized coordinates must contain x/y pairs" if values.length.odd?

      values.each do |value|
        unless value.is_a?(Integer) && value.between?(Quantizer::INT64_MIN, Quantizer::INT64_MAX)
          raise RangeError, "quantized coordinate must be a signed int64"
        end
      end
      values.dup
    end

    def each_quantized_edge
      previous_x = @coords[-2]
      previous_y = @coords[-1]
      @coords.each_slice(2) do |x, y|
        yield previous_x, previous_y, x, y
        previous_x = x
        previous_y = y
      end
    end

    def point_on_segment?(px, py, x1, y1, x2, y2)
      cross = ((px - x1) * (y2 - y1)) - ((py - y1) * (x2 - x1))
      return false unless cross.zero?

      px.between?(*[x1, x2].minmax) && py.between?(*[y1, y2].minmax)
    end
  end
end
