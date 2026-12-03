# frozen_string_literal: true

require "elelem"
require "optparse"

module Elelem
  class CLI
    USAGE = "Usage: #{File.basename($PROGRAM_NAME)} [options] [prompt]\n\nOptions:".freeze

    def initialize(args, provider: "default", registry: Config.default)
      @provider = provider
      @registry = registry
      @provider_options = {}
      @parser = OptionParser.new(USAGE) { |o| describe_options(o) }
      @args = parse(args)
    end

    def run
      @action ? perform : infer
    rescue Interrupt
      exit 1
    rescue StandardError, ScriptError => e
      fail_with(e)
    end

    private

    def fail_with(error)
      Elelem.logger.warn("cli: #{error.message}\n#{error.backtrace.join("\n")}")
      abort "elelem: #{error.message}"
    end

    def parse(args)
      @parser.parse!(args)
    rescue OptionParser::ParseError => e
      abort "elelem: #{e.message} (see --help)"
    end

    def describe_options(parser)
      parser.on("-p", "--provider NAME", "Provider to use (default: #{@provider})") { |p| @provider = p }
      parser.on("--model NAME", "Model to use, passed to the provider") { |m| @provider_options[:model] = m }
      parser.on("--system-prompt TEXT", "Role text prepended to the system prompt") { |s| @system_prompt = s }
      describe_switches(parser)
    end

    def describe_switches(parser)
      @registry.switches.each { |switch, action| parser.on(*switch) { |value| @action = [action, value] } }
      parser.on("-v", "--version", "Show the version") { puts("elelem #{VERSION}") || exit }
      parser.on("-h", "--help", "Show this help") { puts(parser) || exit }
    end

    def perform = @action.then { |action, value| action.call(value, @args, **options) }

    def infer = @args.empty? && $stdin.tty? ? chat : ask

    def options = { provider: @provider, provider_options: @provider_options, system_prompt: @system_prompt }

    def chat = Elelem.start(**options)

    def ask
      prompt = prompt_for_ask
      abort @parser.to_s if prompt.empty?

      piped = !$stdout.tty?
      reply = Elelem.ask(prompt, output: progress_output(piped), **options)
      print_reply(reply, piped: piped)
    end

    def progress_output(piped)
      Progress.new if piped
    end

    def prompt_for_ask
      prompt = @args.join(" ")
      piped = stdin_piped? ? $stdin.read : ""
      piped.empty? ? prompt : "#{prompt}\n\n```\n#{piped}\n```"
    end

    def stdin_piped? = $stdin.stat.then { |stat| stat.pipe? || stat.file? }

    def print_reply(reply, piped:)
      abort "elelem: no reply" if reply.to_s.strip.empty?
      Output.new.say(reply) if piped
    end
  end
end
