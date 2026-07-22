# frozen_string_literal: true

module Clipper2
  module Quantizer
    INT64_MIN = -(2**63)
    INT64_MAX = (2**63) - 1

    module_function

    def validate_scale(scale)
      value = Float(scale)
      raise ScaleError, "scale must be finite and greater than zero" unless value.finite? && value.positive?

      scale.is_a?(Integer) ? scale : value
    rescue ArgumentError, TypeError
      raise ScaleError, "scale must be a finite positive number"
    end

    def quantize(value, scale)
      numeric = Float(value)
      raise RangeError, "coordinate must be finite" unless numeric.finite?

      scaled = numeric * scale
      raise RangeError, "coordinate exceeds the int64 range at scale #{scale}" unless scaled.finite?

      quantized = scaled.round
      unless quantized.between?(INT64_MIN, INT64_MAX)
        raise RangeError, "coordinate exceeds the int64 range at scale #{scale}"
      end

      quantized
    rescue ArgumentError, TypeError
      raise RangeError, "coordinate must be a finite number"
    end

    def dequantize(value, scale)
      value.fdiv(scale)
    end

    def quantize_point(point, scale)
      unless point.respond_to?(:[]) && point.respond_to?(:size) && point.size == 2
        raise ArgumentError, "point must contain exactly two coordinates"
      end

      [quantize(point[0], scale), quantize(point[1], scale)]
    end
  end
end
