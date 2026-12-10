FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    ca-certificates \
    curl \
    git \
    libatomic1 \
    procps \
    python3 \
    ripgrep \
    xz-utils \
  && ln -sf /usr/bin/python3 /usr/local/bin/python \
  && rm -rf /var/lib/apt/lists/*

# Node with npm, for the agent to use.
ARG NODE_VERSION=26.13.1
RUN arch="$(dpkg --print-architecture)" \
  && case "$arch" in amd64) node_arch=x64 ;; arm64) node_arch=arm64 ;; *) echo "unsupported $arch" >&2; exit 1 ;; esac \
  && curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${node_arch}.tar.xz" \
     | tar -xJ -C /usr/local --strip-components=1 \
  && node --version

RUN useradd -m -u 1000 -s /bin/bash agent \
  && chmod 700 /root

RUN mkdir -p /usr/local/libexec \
  && cat <<'EOF' > /usr/local/libexec/agent-shell
#!/bin/sh
exec setpriv --reuid=1000 --regid=1000 --init-groups -- \
  env -i \
  HOME=/home/agent \
  USER=agent \
  LOGNAME=agent \
  PATH=/usr/local/bin:/usr/bin:/bin \
  LANG=C.UTF-8 \
  TERM=dumb \
  /bin/bash "$@"
EOF
RUN chmod 755 /usr/local/libexec/agent-shell

RUN mkdir -p /root/.pi/agent/extensions \
  && cat <<'EOF' > /root/.pi/agent/settings.json
{
  "shellPath": "/usr/local/libexec/agent-shell",
  "extensions": ["-builtin:codemode"]
}
EOF
RUN cat <<'EOF' > /root/.pi/agent/extensions/sandbox-guard.js
import fs from "node:fs";
import path from "node:path";

const READ_TOOLS = new Set(["read", "grep", "find", "ls"]);
const WRITE_TOOLS = new Set(["write", "edit"]);
const READ_ROOTS = ["/app", "/tmp", "/home/agent"];
const WRITE_ROOTS = ["/app", "/tmp", "/home/agent"];
const ALLOWED_WRITE_FILES = new Set(["/app/answer.txt"]);

function resolveReal(rawPath, cwd) {
  let cleaned = String(rawPath || "").trim();
  if (cleaned.startsWith("@")) cleaned = cleaned.slice(1);
  if (!cleaned) cleaned = cwd || "/app/ladybird";
  if (cleaned === "~" || cleaned.startsWith("~/")) {
    cleaned = path.join("/root", cleaned.slice(1));
  }
  const abs = path.resolve(cwd || "/app/ladybird", cleaned);
  const tail = [];
  let cur = abs;
  while (!fs.existsSync(cur)) {
    const parent = path.dirname(cur);
    if (parent === cur) break;
    tail.unshift(path.basename(cur));
    cur = parent;
  }
  let realBase = cur;
  try {
    realBase = fs.realpathSync(cur);
  } catch {
    // Keep lexical path if realpath fails
  }
  return tail.length ? path.join(realBase, ...tail) : realBase;
}

function isUnder(target, root) {
  return target === root || target.startsWith(root + "/");
}

function chownTreeUp(filePath) {
  let cur = filePath;
  while (
    cur &&
    cur !== "/" &&
    cur !== "/app" &&
    cur !== "/tmp" &&
    cur !== "/home/agent"
  ) {
    try {
      const st = fs.lstatSync(cur);
      if (st.uid === 0) fs.lchownSync(cur, 1000, 1000);
    } catch {
      break;
    }
    cur = path.dirname(cur);
  }
}

export default function (pi) {
  pi.on("tool_call", async (event, ctx) => {
    const name = event.toolName;
    if (!READ_TOOLS.has(name) && !WRITE_TOOLS.has(name)) {
      return undefined;
    }
    const rawPath = event.input && typeof event.input.path === "string" ? event.input.path : "";
    const resolved = resolveReal(rawPath, ctx?.cwd || "/app/ladybird");

    if (READ_TOOLS.has(name)) {
      if (!READ_ROOTS.some((r) => isUnder(resolved, r))) {
        return { block: true, reason: `Access outside workspace is not allowed: ${rawPath}` };
      }
      return undefined;
    }

    if (WRITE_TOOLS.has(name)) {
      const ok =
        ALLOWED_WRITE_FILES.has(resolved) ||
        WRITE_ROOTS.some((r) => isUnder(resolved, r));
      if (!ok) {
        return {
          block: true,
          reason: `Writing to "${rawPath}" is not allowed (write under /app, /tmp or /home/agent)`,
        };
      }
      return undefined;
    }
    return undefined;
  });

  pi.on("tool_result", async (event, ctx) => {
    if (!WRITE_TOOLS.has(event.toolName) || event.isError) return undefined;
    const rawPath = event.input && typeof event.input.path === "string" ? event.input.path : "";
    if (!rawPath) return undefined;
    const resolved = resolveReal(rawPath, ctx?.cwd || "/app/ladybird");
    if (ALLOWED_WRITE_FILES.has(resolved) || WRITE_ROOTS.some((r) => isUnder(resolved, r))) {
      chownTreeUp(resolved);
    }
    return undefined;
  });
}
EOF
RUN chmod 600 /root/.pi/agent/settings.json /root/.pi/agent/extensions/sandbox-guard.js

WORKDIR /app

ARG REPO_COMMIT=2a8cf49a15247e87b28ca7b1455350513549aad3

RUN mkdir -p /app/ladybird \
  && cd /app/ladybird \
  && git init -q \
  && git fetch -q --depth 10000 https://github.com/LadybirdBrowser/ladybird.git "${REPO_COMMIT}" \
  && git checkout -q FETCH_HEAD \
  && git config --system --add safe.directory /app/ladybird \
  && chown -R agent:agent /app

WORKDIR /app/ladybird
