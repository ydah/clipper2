# frozen_string_literal: true

require_relative "clipper2/version"
require_relative "clipper2/native"

module Clipper2
  class Error < StandardError; end

  def self.native_version
    Native.version
  end
end
