# frozen_string_literal: true

# Send the selfie as base64 in a JSON body instead of a file upload. Handy when the image
# already lives in memory or arrives from a browser or mobile app as a string.
# Usage: ruby examples/base64_input.rb [selfie.jpg]
require_relative "_common"

run do
  vs = client
  b64 = Veristack.file_to_base64(image_arg(ARGV[0], "liveness-live-1.jpg"))
  show "POST /face/liveness (JSON)", vs.check_liveness_base64(b64)
end
