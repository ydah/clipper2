# frozen_string_literal: true

module Clipper2
  class Error < StandardError; end

  class RangeError < Error; end
  class ScaleError < Error; end
  class CodecError < Error; end
  class TriangulationError < Error; end

  class NativeError < Error
    attr_reader :code

    def initialize(message, code: nil)
      @code = code
      super(code ? "#{message} (code: #{code})" : message)
    end
  end
end
