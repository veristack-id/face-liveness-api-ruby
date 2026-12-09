# frozen_string_literal: true

require_relative "core"

module Veristack
  # Face liveness: POST /face/liveness. A live, physically present person, or a printed
  # photo, a screen replay or a mask?
  #
  # The result carries a "decision", the "policy" that was applied (threshold and where it
  # came from) and "warnings". The threshold is optional: leave it out to use the API
  # default (0.7), or send your own once you have test data.
  class Client
    # Returns { "decision" => "live" | "spoof" | "no_face", "score", "policy", "faces_detected",
    #           "capture_checks" => {...} | nil, "warnings" }.
    def check_liveness(image, threshold: nil)
      multipart("/face/liveness", [["image", image]], { "threshold" => threshold })
    end

    # Same as check_liveness, with a base64 string (plain or data URL) sent as JSON.
    def check_liveness_base64(base64, threshold: nil)
      body = { "image" => Veristack.image_json(base64) }
      body["threshold"] = threshold unless threshold.nil?
      request(:post, "/face/liveness", json: body)
    end
  end

  # Turns a liveness result's capture_checks into readable retake reasons, so you can ask for
  # a better selfie instead of rejecting someone. Returns [] when the capture looks fine or
  # the API did not report capture checks.
  def self.capture_issues(checks)
    return [] unless checks

    issues = []
    issues << "look straight at the camera" if checks["frontal"] == false
    issues << "face partly covered" if checks["occluded"]
    issues << "eyes closed" if checks["eyes_closed"]
    issues << "mouth open" if checks["mouth_open"]
    issues << "move closer" if checks["small_face"]
    issues << "low image quality" if checks["quality"] == "Low"
    lum = checks["luminance"]
    issues << "#{lum.to_s.downcase} lighting" if lum && lum != "Normal"
    issues
  end

  # Turns a liveness result into an outcome for your own flow: [outcome, reason].
  #
  #   :accept  a live person
  #   :retake  no face, or a poor capture: ask for a new selfie
  #   :reject  a spoof on a good capture
  #
  # A poor capture is a retake, so genuine people are not turned away by a bad photo.
  def self.gate(result)
    return [:accept, "A live person."] if result["decision"] == "live"
    return [:retake, "No face found in the selfie."] if result["decision"] == "no_face"

    retake = capture_issues(result["capture_checks"])
    return [:retake, "Poor capture: #{retake.join(", ")}."] unless retake.empty?

    [:reject, "The selfie looks like a photo, screen or mask."]
  end
end
