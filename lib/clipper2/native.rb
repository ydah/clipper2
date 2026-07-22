# frozen_string_literal: true

require "ffi"

module Clipper2
  module Native
    extend FFI::Library

    class << self
      def extension_path
        require "clipper2/clipper2_native"
        path = $LOADED_FEATURES.reverse_each.find { |feature| feature.match?(/clipper2_native\.(?:bundle|dll|so)\z/) }
        return path if path

        raise LoadError, "clipper2 native extension loaded but its path was not recorded"
      rescue LoadError => error
        raise LoadError, "clipper2 native library is unavailable; reinstall the gem or run `rake native:build` (#{error.message})"
      end
    end

    ffi_lib extension_path

    attach_function :version, :Version, [], :string
    attach_function :BooleanOp64,
                    %i[uint8 uint8 pointer pointer pointer pointer pointer bool bool],
                    :int,
                    blocking: true
    attach_function :InflatePaths64,
                    %i[pointer double uint8 uint8 double double bool],
                    :pointer,
                    blocking: true
    attach_function :RectClip64, %i[pointer pointer], :pointer, blocking: true
    attach_function :RectClipLines64, %i[pointer pointer], :pointer, blocking: true
    attach_function :MinkowskiSum64, %i[pointer pointer bool], :pointer, blocking: true
    attach_function :MinkowskiDiff64, %i[pointer pointer bool], :pointer, blocking: true
    attach_function :DisposeArray64, [:pointer], :void
  end
end
