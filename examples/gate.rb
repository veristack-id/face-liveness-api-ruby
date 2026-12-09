# frozen_string_literal: true

# A selfie gate for your onboarding flow: accept, ask for a retake, or reject.
# A poor capture (dark, eyes closed, face covered) is a retake, not a rejection, so genuine
# people are not turned away by a bad photo.
# Usage: ruby examples/gate.rb [selfie.jpg ...]   (default: every liveness-*.jpg sample)
require_relative "_common"

run do
  vs = client
  files = ARGV.empty? ? Dir.glob(File.join(SAMPLES_DIR, "liveness-*.jpg")).sort : ARGV.map { |p| image_arg(p) }
  files.each do |file|
    outcome, reason = Veristack.gate(vs.check_liveness(file))
    puts format("%-7s %-26s %s", outcome.to_s.upcase, File.basename(file), reason)
  end
end
