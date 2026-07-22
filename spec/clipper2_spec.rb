# frozen_string_literal: true

RSpec.describe Clipper2 do
  it "has a version number" do
    expect(Clipper2::VERSION).not_to be nil
  end

  it "loads the pinned Clipper2 shared library" do
    expect(Clipper2.native_version).to eq("2.0.1")
  end

  it "validates changes to the global default scale" do
    original = described_class.default_scale

    expect { described_class.default_scale = 0 }.to raise_error(Clipper2::ScaleError)
    described_class.default_scale = 100
    expect(Clipper2::Path[[0.014, 0]].to_a).to eq([[0.01, 0.0]])
  ensure
    described_class.default_scale = original
  end
end
