FROM --platform=${BUILDPLATFORM} node:24@sha256:8530f76a96d88820d288761f022e318970dda93d01536919fbc16076b7983e63 AS build

WORKDIR /opt/node_app

# bun is copied at the version pinned by "packageManager" in package.json
COPY --from=oven/bun:1.4.0 /usr/local/bin/bun /usr/local/bin/bun
RUN ln -s /usr/local/bin/bun /usr/local/bin/bunx

COPY . .

# do not ignore optional dependencies:
# Error: Cannot find module @rollup/rollup-linux-x64-gnu
#
# the bun cache lives in a cache mount, so packages are copied (not hardlinked)
# into node_modules
RUN --mount=type=cache,id=bun-cache,target=/bun/cache \
    bun install --frozen-lockfile \
    --cache-dir /bun/cache --backend copyfile

ARG NODE_ENV=production

RUN npm_config_target_arch=${TARGETARCH} bun run build:app:docker

FROM nginx:stable-alpine-slim@sha256:2c605dbeab79a6b2a63340474fe58119d0ef95bdc4b1f41df0aa689659b3d13b

COPY --from=build /opt/node_app/excalidraw-app/build /usr/share/nginx/html

HEALTHCHECK CMD wget -q -O /dev/null http://localhost || exit 1
