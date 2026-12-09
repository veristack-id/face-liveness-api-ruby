# frozen_string_literal: true

# Face liveness: is this a real, present person, or a photo, screen or mask?
# Usage: ruby examples/liveness.rb [selfie.jpg ...] [--threshold 0.7] [--json]
#        (default: every liveness-*.jpg sample)
require_relative "_common"

opts = {}
OptionParser.new do |o|
  o.on("--threshold N", Float) { |v| opts[:threshold] = v }
  o.on("--json") { opts[:json] = true }
end.parse!

LABEL = { "live" => "LIVE   ", "spoof" => "SPOOF  ", "no_face" => "NO FACE" }.freeze

run do
  vs = client
  files = ARGV.empty? ? Dir.glob(File.join(SAMPLES_DIR, "liveness-*.jpg")).sort : ARGV.map { |p| image_arg(p) }
  files.each do |file|
    res = vs.check_liveness(file, threshold: opts[:threshold])
    show "POST /face/liveness", res if opts[:json] || files.length == 1
    score = res["score"].is_a?(Numeric) ? format("%.3f", res["score"]) : "  -  "
    retake = Veristack.capture_issues(res["capture_checks"])
    hint = retake.empty? ? "" : "retake? #{retake.join(", ")}"
    puts format("%s %s  %-26s %s", LABEL.fetch(res["decision"], res["decision"]), score, File.basename(file), hint)
  end
end
