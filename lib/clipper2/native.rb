# frozen_string_literal: true

require "ffi"

module Clipper2
  module Native
    extend FFI::Library

    class << self
      def extension_path
        candidates = [__dir__, *$LOAD_PATH.map { |path| File.join(path, "clipper2") }].flat_map do |directory|
          %w[bundle dylib so dll].map { |extension| File.join(directory, "clipper2_native.#{extension}") }
        end
        path = candidates.find { |candidate| File.file?(candidate) }
        return path if path

        raise LoadError, "clipper2 native library is unavailable; reinstall the gem or run `rake native:build`"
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
