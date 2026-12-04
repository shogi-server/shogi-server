# Shogi-server project

The Shogi-server project develops Shogi-server, a rating tool and so on.

## Shogi-server

Shogi-server implements
[the Server Protocol](https://www.computer-shogi.org/protocol/) Ver 1.2.1 defined
by [Computer Shogi Association](http://www.computer-shogi.org/index_e.html)
for computer shogi programs to play games.

### Prerequisites

Ruby 3.2 or later

Ruby 4.0.10 or later is supported. Executable scripts use the `ruby` selected by `PATH`.
Install the server dependencies with that Ruby:

```sh
$ gem install webrick getoptlong nkf observer logger ostruct pstore
```

Run `bundle install` if you use Bundler.

For Debian,

```sh
$ sudo apt install ruby
```

### Install

```sh
$ git clone https://github.com/shogi-server/shogi-server.git
```

The following files are required to run Shogi-server:

- shogi-server
- shogi_server.rb
- shogi_server/
- shogi_server/**/*.rb

### Run

Examples:

Run the server with CSA Protocol V1.2 or later

```sh
$ ./shogi-server hoge 4081
```

With CSA Protocol V1.1.2 or before

```sh
$ ./shogi-server --max-moves 0 --least-time-per-move 1 hoge 4081
```

See others written in the 'shogi-server' file.

## Docker

The Dockerfile uses Ruby 4.0.10 on Debian Trixie.
The server runs on port 4081 by default; logs go to `/logs`.

```sh
$ docker build -t shogiserver/shogiserver:latest .
$ docker run -p 4081:4081 shogiserver/shogiserver:latest
```

Run `make test-docker` to build the image, test CSA login and logout
through a Docker-published port, and verify that `mk_rate` produces ratings.

Environment variables:

| Variable          | Default  | Description                       |
|-------------------|----------|-----------------------------------|
| `EVENT`           | `local`  | Event name passed to shogi-server |
| `PORT`            | `4081`   | Port the server listens on        |
| `MAX_IDENTIFIER`  | `32`     | Maximum length of player IDs      |

## Other tools

See documents at the head of each source file.

- mk_rate
- mk_html
- showgame

On Ruby 4.0, `mk_rate` needs a compatible build of the GSL binding
(such as the Debian-patched source). The unpatched `gsl` 2.1.0.3 gem fails
to compile. Build native gems with the same Ruby used to run these tools;
a distribution's `ruby-gsl` package cannot be reused with Homebrew Ruby.

## Tests

Run the server first (`make test-run` also enables floodgate games):

```sh
$ ./shogi-server hoge 4000
# or
$ make test-run
```

Run tests:

```sh
$ cd test
$ ruby TC_ALL.rb
```

Some tests (e.g. jishogi_kachi) need `--max-moves 0`; they exceed the default 256-move limit.

```sh
$ ./shogi-server --max-moves 0 hoge 4000
# or
$ make test-run-no-max-moves
$ cd test
$ ruby TC_ALL_no_max_moves.rb
```

To run the server as a daemon:

```sh
$ make test-run-daemon
$ make stop-daemon
```
