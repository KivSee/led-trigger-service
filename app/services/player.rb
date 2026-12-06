# frozen_string_literal: true

require 'faraday'
require 'json'

module Kivsee
  module Trigger
    module Services
      # interact with the player to play and stop audio
      class PlayerService
        def initialize(player_service_host, player_service_port)
          @clinet = Faraday.new(url: "http://#{player_service_host}:#{player_service_port}") do |faraday|
            faraday.request :url_encoded # form-encode POST params
            faraday.response :logger                  # log requests to STDOUT
            faraday.adapter  Faraday.default_adapter  # make requests with Net::HTTP
          end
        end

        # audio file extensions the player can play, in order of preference when a song has more than one
        AUDIO_EXTENSIONS = %w[.wav .mp3].freeze

        def play_song(song_name, start_offset_ms)
          res = @clinet.put('/api/current-song',
                            { "file_id": audio_file_id(song_name), "start_offset_ms": start_offset_ms }.to_json)
          [res.success?, JSON.parse(res.body)]
        rescue StandardError => e
          [false, { 'operation_desc' => e.message }]
        end

        # the player's file id for a song: "/<song_name>.wav" if the player has it, else the first other
        # extension it has. falls back to .wav (the player then reports the missing file) if the song has
        # no audio file or the file list can't be read.
        def audio_file_id(song_name)
          candidates = AUDIO_EXTENSIONS.map { |ext| "/#{song_name}#{ext}" }
          available = available_files
          candidates.find { |file_id| available.include?(file_id) } || candidates.first
        end

        def available_files
          res = @clinet.get('/api/available-files')
          res.success? ? JSON.parse(res.body) : []
        rescue StandardError
          []
        end

        def stop
          res = @clinet.put('/api/current-song',
                            {}.to_json)
          JSON.parse res.body
        rescue StandardError => e
          [false, { 'operation_desc' => e.message }]
        end
      end
    end
  end
end
