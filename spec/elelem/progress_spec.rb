# frozen_string_literal: true

RSpec.describe Elelem::Progress do
  let(:stream) { StringIO.new }
  let(:progress) { described_class.new(stream:) }

  it "shows what the agent does" do
    progress.doing("read", '{"path":"a.rb"}')

    expect(stream.string).to eq("+ \e[36mread\e[0m({\"path\":\"a.rb\"})\n")
  end

  it "leaves the reply to stdout" do
    progress.say("hi", as: :markdown)

    expect(stream.string).to be_empty
  end
end
