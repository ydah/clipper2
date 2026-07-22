# frozen_string_literal: true

require "clipper2"

subject = Clipper2::Path[[20, 20], [180, 20], [180, 140], [20, 140]]
clip = Clipper2::Path[[80, 0], [220, 80], [80, 160]]
result = Clipper2.difference(subject, clip)

polygon = lambda do |path, attributes|
  points = path.map { |x, y| "#{x},#{y}" }.join(" ")
  %(<polygon points="#{points}" #{attributes} />)
end

layers = []
layers << polygon.call(subject, 'fill="#4f46e5" fill-opacity="0.18" stroke="#4f46e5"')
layers << polygon.call(clip, 'fill="#e11d48" fill-opacity="0.18" stroke="#e11d48"')
result.each { |path| layers << polygon.call(path, 'fill="#059669" fill-opacity="0.55" stroke="#047857"') }

svg = <<~SVG
  <svg xmlns="http://www.w3.org/2000/svg" width="240" height="180" viewBox="0 0 240 180">
    <rect width="100%" height="100%" fill="white" />
    #{layers.join("\n  ")}
  </svg>
SVG

output = ARGV.fetch(0, "clipper2-boolean.svg")
File.write(output, svg)
puts "wrote #{output}"
