# frozen_string_literal: true

module Elelem
  class Progress < Output
    def initialize(stream: $stderr, **)
      super
    end

    def say(text, as: nil)
      super unless as == :markdown
    end
  end
end
