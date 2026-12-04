#!/bin/sh
set -eu

container=$(docker run -d -p 127.0.0.1::4081 "$1")
cleanup() {
    status=$?
    if [ "$status" -ne 0 ]; then
        docker logs "$container" >&2 || true
    fi
    docker rm -f "$container" >/dev/null || true
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

docker exec "$container" ruby -e 'abort RUBY_VERSION unless RUBY_VERSION.start_with?("4.0.")'
address=$(docker port "$container" 4081/tcp)
ruby -rsocket -rtimeout - "${address##*:}" <<'RUBY'
port = Integer(ARGV.fetch(0))

Timeout.timeout(15) do
  socket = loop do
    connection = nil
    begin
      connection = TCPSocket.new('127.0.0.1', port)
      connection.puts 'LOGIN docker_smoke test'
      reply = connection.gets
    rescue Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EPIPE
      reply = nil
    end

    if reply
      abort "Unexpected login reply: #{reply.inspect}" unless reply == "LOGIN:docker_smoke OK\n"
      break connection
    end

    connection&.close
    sleep 0.1
  end

  begin
    socket.puts 'LOGOUT'
    reply = socket.gets
    abort "Unexpected logout reply: #{reply.inspect}" unless reply == "LOGOUT:completed\n"
  ensure
    socket.close
  end
end

puts 'Docker CSA login and logout passed.'
RUBY

docker exec -i "$container" ruby -ropen3 -ryaml <<'RUBY'
black = 'black+11111111111111111111111111111111'
white = 'white+22222222222222222222222222222222'

# Sixteen games put both players above mk_rate's minimum for a rated group.
results = 16.times.map do |game|
  black_mark, white_mark = game < 12 ? %w[win lose] : %w[lose win]
  ['2010-05-07 12:00:00 +0000', 'toryo', black_mark, black, white, white_mark, "game-#{game}.csa", 40].join("\t")
end.join("\n")

output, errors, status = Open3.capture3(
  './mk_rate', '--base-date', '2010-05-08 00:00:00 +0000', stdin_data: results
)
abort "mk_rate failed (#{status}): #{errors}" unless status.success?

ratings = YAML.safe_load(output, permitted_classes: [Time]).fetch('players').fetch(0)
winner = ratings.fetch(black)
loser = ratings.fetch(white)
unless winner.fetch('rate') > loser.fetch('rate') && winner.values_at('win', 'loss') == [12, 4] &&
       loser.values_at('win', 'loss') == [4, 12]
  abort "Unexpected mk_rate output: #{output}"
end

puts 'Docker mk_rate produced the expected ratings.'
RUBY
