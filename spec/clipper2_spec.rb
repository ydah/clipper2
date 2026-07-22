# frozen_string_literal: true

RSpec.describe Clipper2 do
  it "has a version number" do
    expect(Clipper2::VERSION).not_to be nil
  end

  it "loads the pinned Clipper2 shared library" do
    expect(Clipper2.native_version).to eq("2.0.1")
  end
end
