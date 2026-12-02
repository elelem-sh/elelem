# frozen_string_literal: true

require "socket"

module Elelem
  class Sock
    OWNER_ONLY = 0o177
    private_constant :OWNER_ONLY

    def initialize(path)
      @path = path
      @server = listen
      @clients = Queue.new
    end

    def gets = connected { @client.gets }
    def print(text) = connected { @client.print(text) }
    def redraw; end

    def each_client(&)
      Thread.new { loop { admit(@server.accept) } }
      loop { serve(@clients.pop, &) }
    ensure
      File.delete(@path)
    end

    private

    def listen
      UNIXSocket.new(@path).close
      raise "#{@path}: already running"
    rescue Errno::ENOENT, Errno::ECONNREFUSED
      File.delete(@path) if File.socket?(@path)
      File.umask(OWNER_ONLY).then { |umask| UNIXServer.new(@path).tap { File.umask(umask) } }
    end

    def admit(client)
      return @clients << client unless busy?

      client.puts "busy"
      client.close
    rescue SystemCallError
      nil
    end

    def busy? = !(@client.nil? || @client.closed?) || !@clients.empty?

    def serve(client)
      @client = client
      yield
    ensure
      client.close
    end

    def connected
      yield unless @client.closed?
    rescue SystemCallError, IOError
      @client.close
    end
  end

  class SockInput < Input
    def ask(prompt)
      @stream.print(prompt)
      @stream.gets&.strip.tap { |line| @stream.redraw if line == "" }
    end

    def interactive? = true
  end
end
