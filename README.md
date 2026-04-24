# devenv — `devenv tasks run` has ~400 MB RSS overhead per invocation

Each `devenv tasks run <name>` process holds ~400 MB resident (and ~5.5 GB virtual) for the full duration of the task, even when the task body is a trivial `sleep 30`. In CI pipelines that fan out multiple tasks in parallel, this orchestration overhead dwarfs the actual work and can exhaust memory / cause swap thrashing on otherwise well-provisioned build hosts.

## Reproduction

```bash
./repro.sh
```

The script:

1. Starts `devenv tasks run demo:sleep --mode before` in the background.
2. Samples RSS/VSZ of the `devenv-wrapped` process (and its task child) every 4 s.

## Expected

The `devenv` orchestrator should use a small, roughly constant amount of memory proportional to the task metadata (single-digit MB seems reasonable for one task that just runs a shell snippet).

## Actual

```
devenv version: devenv 2.0.6+55d2bb4 (x86_64-linux)

== Memory sampling (devenv pid=626969) ==
TIME       PID      RSS_MB     VSZ_MB     STAT   CMD
10:28:25   626969   415.0      5518.6     Sl     .devenv-wrapped
10:28:25     628108 4.2        7.8        S      fv7z9vv6ihn3ssd      # sleep child
10:28:30   626969   415.0      5518.6     Sl     .devenv-wrapped
10:28:30     628108 4.2        7.8        S      fv7z9vv6ihn3ssd
...
```

- Orchestrator: **415 MB RSS, 5.5 GB VSZ**, steady throughout the task.
- Actual shell running the task body: 4.2 MB RSS.

Overhead ratio ≈ 100× the work the task is actually doing.

## Impact

Observed in real CI: a 32-core NixOS host running the usual `devenv tasks run lint:check --mode before` / `test:* --mode before` pattern across several parallel GitHub Actions jobs. With ~5–7 concurrent task invocations the combined devenv RSS reached 10–20 GB and drove swap into sustained thrashing (si/so ~4–7 MB/s, iowait ~80 %), causing visible typing lag over SSH even though CPU was mostly idle. Real-world configs tend to push each invocation to 1.5–3 GB RSS (larger `devenv.nix`, more inputs), amplifying the effect.

## Versions

- devenv: `2.0.6+55d2bb4` (also observed at `2.0.7`)
- OS: NixOS x86_64 (Linux 6.x)
- Invocation pattern: `devenv tasks run <name> --mode before`

## Related Issue

_to be filled in_
