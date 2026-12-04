FROM ruby:4.0.10-slim-trixie AS gem-build

# Build Debian's patched GSL binding with the Ruby used in the final image.
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/debian.sources \
    && apt-get update \
    && apt-get install -y --no-install-recommends build-essential git libgsl-dev \
    && cd /tmp \
    && apt-get source ruby-gsl \
    && cd ruby-gsl-*/ \
    && git init --quiet \
    && git add lib ext COPYING README.md \
    && gem build gsl.gemspec \
    && gem install --local --no-document -j 4 gsl-*.gem

WORKDIR /shogi-server
COPY Gemfile ./
RUN bundle install && gem install --no-document rgl

FROM ruby:4.0.10-slim-trixie
LABEL maintainer="Daigo Moriwaki <101983+daigo@users.noreply.github.com>"

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        libgsl28 \
    && rm -rf /var/lib/apt/lists/*

ENV EVENT=local
ENV PORT=4081
ENV MAX_IDENTIFIER=32

WORKDIR /shogi-server

RUN mkdir /logs

COPY --from=gem-build /usr/local/bundle/ /usr/local/bundle/

COPY . ./
COPY --from=gem-build /shogi-server/Gemfile.lock ./

EXPOSE $PORT
CMD ["sh", "-c", "./shogi-server --daemon /logs --max-identifier $MAX_IDENTIFIER $EVENT $PORT & tail -F /logs/shogi-server.log"]
