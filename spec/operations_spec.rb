# frozen_string_literal: true

RSpec.describe "Clipper2 geometry operations" do
  let(:left) { Clipper2::Path[[0, 0], [10, 0], [10, 10], [0, 10]] }
  let(:right) { Clipper2::Path[[5, 0], [15, 0], [15, 10], [5, 10]] }

  it "performs all four boolean operations with known areas" do
    expect(Clipper2.union(left, right).area.abs).to eq(150.0)
    expect(Clipper2.intersect(left, right).area.abs).to eq(50.0)
    expect(Clipper2.difference(left, right).area.abs).to eq(50.0)
    expect(Clipper2.xor(left, right).area.abs).to eq(100.0)
  end

  it "returns the known intersection vertices" do
    result = Clipper2.intersect(left, right)

    expect(result.size).to eq(1)
    expect(result.first.to_a).to contain_exactly([5.0, 0.0], [10.0, 0.0], [10.0, 10.0], [5.0, 10.0])
  end

  it "returns closed and clipped open solutions separately" do
    line = Clipper2::Path[[-5, 5], [15, 5]]
    closed, open = Clipper2.boolean(:intersection, [], left, subject_open: line)

    expect(closed).to be_empty
    expect(open.size).to eq(1)
    expect(open.first.to_a).to eq([[0.0, 5.0], [10.0, 5.0]])
  end

  it "preserves the boolean area identity for 1,000 deterministic convex pairs" do
    random = Random.new(20_260_722)

    1_000.times do
      first = random_convex_path(random)
      second = random_convex_path(random)
      union_area = Clipper2.union(first, second).area.abs
      intersection_area = Clipper2.intersect(first, second).area.abs

      # Intersections are rounded back to the 1e-4 grid, so compare within the
      # worst-case area envelope for these ten-vertex, 200-unit polygons.
      expect(union_area + intersection_area).to be_within(0.25).of(first.area.abs + second.area.abs)
    end
  end

  it "supports positive and negative offsets" do
    grown = Clipper2.inflate(left, 2, join: :miter)
    shrunk = Clipper2.inflate(left, -2, join: :miter)

    expect(grown.area.abs).to eq(196.0)
    expect(shrunk.area.abs).to eq(36.0)
  end

  it "round-trips a rounded offset within the arc tolerance envelope" do
    restored = Clipper2.inflate(Clipper2.inflate(left, 1.5), -1.5)

    expect(restored.area.abs).to be_within(0.5).of(left.area.abs)
  end

  it "clips polygons and open lines against rectangles" do
    clipped = Clipper2.rect_clip(left, [2, 3, 8, 9])
    line = Clipper2::Path[[-5, 5], [15, 5]]

    expect(clipped.area.abs).to eq(36.0)
    expect(Clipper2.rect_clip_lines(line, [0, 0, 10, 10]).first.to_a)
      .to eq([[0.0, 5.0], [10.0, 5.0]])
  end

  it "computes Minkowski sums using the exported native function" do
    pattern = Clipper2::Path[[0, 0], [1, 0], [1, 1], [0, 1]]

    expect(Clipper2.minkowski_sum(pattern, left).bounds).to eq([0.0, 0.0, 11.0, 11.0])
  end

  it "retains Minkowski input buffers while native code reads through pointer references" do
    pattern = Clipper2::Path[[0, 0], [1, 0], [1, 1], [0, 1]]
    previous_stress = GC.stress
    GC.stress = true

    expect(Clipper2.minkowski_sum(pattern, left).bounds).to eq([0.0, 0.0, 11.0, 11.0])
  ensure
    GC.stress = previous_stress
  end

  it "returns empty Paths for empty inputs" do
    expect(Clipper2.union([], [])).to be_empty
    expect(Clipper2.inflate([], 1)).to be_empty
    expect(Clipper2.rect_clip([], [0, 0, 1, 1])).to be_empty
  end

  it "rejects scale mismatches and invalid options before calling native code" do
    differently_scaled = Clipper2::Path[[0, 0], [1, 0], [0, 1], scale: 10]

    expect { Clipper2.union(left, differently_scaled) }.to raise_error(Clipper2::ScaleError)
    expect { Clipper2.intersect(left, right, fill_rule: :unknown) }.to raise_error(ArgumentError)
    expect { Clipper2.inflate(left, 1, join: :unknown) }.to raise_error(ArgumentError)
    expect { Clipper2.rect_clip(left, [0, 0, 0, 1]) }.to raise_error(ArgumentError)
  end

  it "disposes each native boolean result" do
    expect(Clipper2::Native).to receive(:DisposeArray64).twice.and_call_original

    Clipper2.union(left, right)
  end

  def random_convex_path(random)
    points = Array.new(10) { [random.rand(-100.0..100.0), random.rand(-100.0..100.0)] }
    hull = convex_hull(points)
    Clipper2::Path.new(hull, scale: 10_000)
  end

  def convex_hull(points)
    sorted = points.sort
    lower = sorted.each_with_object([]) do |point, hull|
      hull.pop while hull.length >= 2 && cross(hull[-2], hull[-1], point) <= 0
      hull << point
    end
    upper = sorted.reverse_each.with_object([]) do |point, hull|
      hull.pop while hull.length >= 2 && cross(hull[-2], hull[-1], point) <= 0
      hull << point
    end
    lower[0...-1] + upper[0...-1]
  end

  def cross(origin, first, second)
    ((first[0] - origin[0]) * (second[1] - origin[1])) -
      ((first[1] - origin[1]) * (second[0] - origin[0]))
  end
end
